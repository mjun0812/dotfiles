#!/usr/bin/env bash
set -euo pipefail

# setup_herdr.sh
#
# Claude Code / Codex / Antigravity CLIのagent-state hookとOpenCodeの連携pluginを設置し、
# dotfiles管理のherdr pluginをlinkし、GitHubで配布されているpluginを入れる。
# miseのpostinstall (config/dot_config/mise/config.toml) からherdrの
# install / upgrade時に呼ばれる。手動で再実行してもよい。
#
# hookの登録エントリはdotfiles側 (config/ai-agents/claude/settings.json,
# config/ai-agents/codex/hooks.json, config/ai-agents/gemini/hooks.json) がOS非依存の~形式で所有する。
# herdrのinstallerは自分が書くquoted絶対パス形式のエントリしか
# 自エントリと認識せず、~形式が登録済みでも絶対パス形式のエントリを
# 重複追加するため、設置後にherdrが追記したエントリをjqで除去する。

DOTPATH=$(cd "$(dirname "$0")/../.." && pwd)

# フレッシュ環境のmise install中は~/.claudeがまだ無く、
# herdr integration installが失敗する。install.shがClaude Codeの
# 設定後に本スクリプトを再実行するので、その時点ではスキップしてよい。
# ~/.codexはinstall.shがmise installより前に作る (mise dot applyが
# config.tomlを書く) が、install.shを経ずにmiseから呼ばれたときのために同じく確かめる。
if [ -d "$HOME/.claude" ]; then
    herdr integration install claude
else
    echo "skip herdr integration install claude: $HOME/.claude not found"
fi
if [ -d "$HOME/.codex" ]; then
    herdr integration install codex
else
    echo "skip herdr integration install codex: $HOME/.codex not found"
fi
if [ -d "$HOME/.gemini/config" ]; then
    herdr integration install antigravity-cli
else
    echo "skip herdr integration install antigravity-cli: $HOME/.gemini/config not found"
fi

normalize() {
    # canonicalはdotfiles側が所有する~形式のcommandの接頭辞 (引数は含まない)。
    local file="$1" canonical="$2"
    [ -f "$file" ] || return 0
    if ! command -v jq >/dev/null 2>&1; then
        # フレッシュ環境のmise install中はjqがPATHに無い場合がある。
        # その時点の実ファイルは後段のsetup_*.shでsymlinkに置き換わる
        # ため、正規化はスキップしてよい。
        return 0
    fi
    local tmp
    tmp="$(mktemp)"
    jq --arg canonical "$canonical" '
        .hooks |= with_entries(.value |= (
            map(.hooks |= map(select(
                (.command | test("herdr-agent-state\\.sh") | not)
                or (.command | startswith($canonical))
            )))
            | map(select(.hooks | length > 0))
        ))
    ' "$file" >"$tmp"
    # fileはdotfilesへのsymlinkなので、mvで置き換えず中身だけ書き戻す
    cat "$tmp" >"$file"
    rm -f "$tmp"
}

# herdr plugin linkはherdr serverが古い (protocol mismatch) と失敗して
# set -eで終了するため、integration installの後始末である正規化を先に行う。
normalize "$HOME/.claude/settings.json" 'bash ~/.claude/hooks/herdr-agent-state.sh '
normalize "$HOME/.codex/hooks.json" 'bash ~/.codex/herdr-agent-state.sh '

# Antigravity CLIのhooks.jsonはトップレベルがhook名のマップで、herdr integration installが
# .herdrを絶対パス版で丸ごと上書きするため、commandのパスをOS非依存の~形式へ戻す
if [ -f "$HOME/.gemini/config/hooks.json" ] && command -v jq >/dev/null 2>&1; then
    tmp="$(mktemp)"
    jq --arg canonical 'bash ~/.gemini/config/hooks/herdr-agent-state.sh ' '
        if (.herdr | type) == "object" then
            .herdr |= with_entries(
                if (.value | type) == "array" then
                    .value |= map(
                        if (.command // "") | test("herdr-agent-state\\.sh") then
                            .command |= sub("^bash .*herdr-agent-state\\.sh\u0027? "; $canonical)
                        else
                            .
                        end
                    )
                else
                    .
                end
            )
        else
            .
        end
    ' "$HOME/.gemini/config/hooks.json" >"$tmp"
    cat "$tmp" >"$HOME/.gemini/config/hooks.json"
    rm -f "$tmp"
fi

if [ -d "${XDG_CONFIG_HOME:-$HOME/.config}/opencode" ]; then
    herdr integration install opencode
    # herdrはOpenCode v1用のtui.jsoncも毎回書くが、v2が読むのはcli.jsonのpluginsだけなので消す。
    # 消すとherdr integration statusはneeds repairと表示するが、v2の連携は動く。
    rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/opencode/tui.jsonc"
    # opencode-pstackは専用の設定ディレクトリを読むので、本体へ入れた連携をlinkする。
    # cli.jsonへの登録は、本体と同じくdotfilesのテンプレート (opencode/cli.json) が持つ。
    # ディレクトリはmise dot applyとsetup_pstack.shが作る。無ければ飛ばす。
    if [ -d "$HOME/.opencode-pstack/plugins" ]; then
        ln -sfn "${XDG_CONFIG_HOME:-$HOME/.config}/opencode/herdr-opencode" "$HOME/.opencode-pstack/herdr-opencode"
        ln -sfn "${XDG_CONFIG_HOME:-$HOME/.config}/opencode/plugins/herdr-agent-state.js" "$HOME/.opencode-pstack/plugins/herdr-agent-state.js"
    fi
else
    echo "skip herdr integration install opencode: config directory not found"
fi

# dotfiles管理のherdr pluginをすべてlinkする (linkは冪等)。
# 実体はconfig/dot_config/herdr/plugins/にあり、編集はそのまま反映される。
for plugin in "$DOTPATH"/config/dot_config/herdr/plugins/*/; do
    herdr plugin link "${plugin%/}"
done

# GitHubで配布されているherdr pluginを入れる。導入済みのpluginへのinstallは
# 最新のrefへの入れ直しになるので、更新も兼ねる。
# Heeler: iOSアプリHeelerからherdrへつなぐためのペアリングと通知を担う。
# buildにnpmを使うが、フレッシュ環境のmise install中はまだPATHに無い場合がある。
# install.shがmise installの後に本スクリプトを再実行するので、その時点ではスキップしてよい。
if command -v npm >/dev/null 2>&1; then
    herdr plugin install ZingerLittleBee/Heeler --ref plugin --yes
else
    echo "skip herdr plugin install ZingerLittleBee/Heeler: npm not found"
fi
