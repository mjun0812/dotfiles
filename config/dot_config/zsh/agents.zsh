# agent本体をshim経由で起動すると、子プロセスのPATHで旧版の実体がshimsより優先される。
_run_mise_agent() {
    local executable
    executable=$(mise which "$1") || return
    shift
    # RTKのhookは各agentが直接起動する。latestリンクなら更新後も旧版に固定されない。
    local mise_data="${MISE_DATA_DIR:-$HOME/.local/share/mise}"
    USE_MISE_SHIMS=1 PATH="$mise_data/installs/github-rtk-ai-rtk/latest:$mise_data/shims:$PATH" "$executable" "$@"
}

# 通常の対話セッションだけを共有daemonへ中継する。別のCODEX_HOMEは混ぜない。
_run_codex() {
    local socket="$HOME/.local/share/codex-proxy/proxy.sock"
    local -a opts
    local reporter
    if _codex_opens_default_tui "$@"; then
        if [[ ${CODEX_HOME:-$HOME/.codex} == "$HOME/.codex" && -S $socket ]]; then
            opts=(--remote "unix://$socket")
            # --remoteでは指定しない限りdaemonの作業ディレクトリで始まる。
            if [[ $1 != (resume|fork) && ${@[(I)(-C*|--cd|--cd=*)]} == 0 ]]; then
                opts+=(-C "$PWD")
            fi
        fi
        if [[ -n $REX_BLOCK && -n $OSC7577_TOKEN ]]; then
            zmodload zsh/system
            # 背景で動かすコマンドの引数は分岐後のプロセスで展開されるので、先に値を取る。
            local launcher=$sysparams[pid]
            _report_codex_to_rex "$launcher" &|
            reporter=$!
        fi
    fi
    _run_mise_agent codex "${opts[@]}" "$@"
    local result=$?
    [[ -n $reporter ]] && kill "$reporter" 2>/dev/null
    return $result
}

_codex_opens_default_tui() {
    local arg
    for arg in "$@"; do
        case $arg in
        --remote | --remote=* | --no-daemon | --cloud) return 1 ;;
        exec | e | review | login | logout | mcp | plugin | app-server | remote-control | app | completion | update | doctor | sandbox | debug | apply | a | queue | archive | unarchive | delete | migrate-rollouts | migrate-nfs-db | exec-server | features | help) return 1 ;;
        esac
    done
    return 0
}

# フルアクセスやproxy経由のcodexは再開方法をRexへ登録しない。起動行に会話IDがない新規の会話も
# 再起動後に戻せるよう、codexがタイトルに出す会話IDを読み、代わりに登録する (OSC 7577)。
_report_codex_to_rex() {
    local launcher=$1
    local title pid id reported report
    local -a saved
    while sleep 3; do
        title=$(rex --autostart=false block call -b "$REX_BLOCK" title 2>/dev/null) || return
        # タイトルのIDは末尾が省かれるので、保存された会話のファイル名から全体を得る。
        # 発言前の会話は保存されておらず、再開もできない。
        [[ $title =~ '[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]+' ]] || continue
        saved=("${CODEX_HOME:-$HOME/.codex}"/sessions/**/rollout-*-$MATCH*.jsonl(N))
        (($#saved == 1)) || continue
        id=${${saved[1]:t:r}[-36,-1]}
        [[ $id != "$reported" ]] || continue
        pid=$(pgrep -P "$launcher" -x codex) || continue
        report="pid=${pid}:time=$(date +%s):argv=$(printf codex | base64),$(printf resume | base64),$(printf %s "$id" | base64)"
        printf '\e]7577;%s:mac=%s\e\\' "$report" "$(printf %s "$report:$OSC7577_TOKEN" | shasum -a 256 | cut -c1-64)" >/dev/tty
        reported=$id
    done
}

alias claude='_run_mise_agent claude --allow-dangerously-skip-permissions'
alias codex='_run_codex'
alias opencode='_run_mise_agent opencode'
alias agy='_run_mise_agent agy'
alias codex-full='codex --yolo --dangerously-bypass-hook-trust'
alias agy-full='agy --dangerously-skip-permissions'

alias claude-headroom='ANTHROPIC_BASE_URL=http://127.0.0.1:8787 claude'
claudex() (
    export ANTHROPIC_BASE_URL="http://127.0.0.1:8317"
    export ANTHROPIC_AUTH_TOKEN="$CLIPROXY_API_KEY"
    export CLAUDE_CODE_ALWAYS_ENABLE_EFFORT=1
    export CLAUDE_CODE_MAX_CONTEXT_TOKENS=900000
    export ANTHROPIC_DEFAULT_FABLE_MODEL="gpt-6-astra"
    export ANTHROPIC_DEFAULT_OPUS_MODEL="gpt-6.1-sol"
    export ANTHROPIC_DEFAULT_SONNET_MODEL="gpt-6-luna"
    export ANTHROPIC_DEFAULT_HAIKU_MODEL="gpt-6-luna"
    claude "$@"
)
alias codex-headroom='codex -c model_provider=headroom \
    -c model_providers.headroom.name=\"headroom\" \
    -c model_providers.headroom.base_url=\"http://127.0.0.1:8787/v1\"'
alias codex-headroom-full='codex-headroom --yolo --dangerously-bypass-hook-trust'

alias claude-bare='CLAUDE_CONFIG_DIR="$HOME/.claude-bare" claude'
alias claude-pstack='CLAUDE_CONFIG_DIR="$HOME/.claude-pstack" claude'
alias codex-bare='_run_agent_profile codex bare'
alias codex-pstack='_run_agent_profile codex pstack'
alias opencode-bare='_run_agent_profile opencode bare'
alias opencode-pstack='_run_agent_profile opencode pstack'

_run_agent_profile() (
    local agent=$1 profile=$2
    shift 2
    if [[ $agent == opencode ]]; then
        export OPENCODE_CONFIG_DIR="$HOME/.opencode-$profile"
        export OPENCODE_CONFIG="$HOME/.config/opencode/opencode.json"
        export OPENCODE_DISABLE_CLAUDE_CODE=1
        opencode --standalone "$@"
        return
    fi

    export CODEX_HOME="$HOME/.codex-$profile"
    # loginなどのサブコマンドは-pを受け付けない。
    local -a args=(-p "$profile")
    if [[ $1 == (agents|login|logout|plugin|app-server|remote-control|app|completion|update|doctor|debug|apply|a|migrate-rollouts|cloud|exec-server|features|help) ]]; then
        args=()
    fi
    codex "${args[@]}" "$@"
)

CLAUDE_COMMIT_MODEL="haiku"
CODEX_COMMIT_MODEL="gpt-6-luna"
AGY_COMMMIT_MODEL="gemini-3.8-flash-medium"

alias _cc_commit='_run_mise_agent claude --model="$CLAUDE_COMMIT_MODEL" --dangerously-skip-permissions -p'
alias _codex_commit='codex exec --dangerously-bypass-approvals-and-sandbox --dangerously-bypass-hook-trust \
    -m "$CODEX_COMMIT_MODEL" -c model_reasoning_effort=low 2>/dev/null'
alias _agy_commit='agy-full --model="$AGY_COMMMIT_MODEL" -p'

alias commit-cc='_cc_commit "/git-commit en"'
alias commit-cc-ja='_cc_commit "/git-commit ja"'
alias commit-codex='_codex_commit "git-commit skillを使って英語でコミットしてください。"'
alias commit-codex-ja='_codex_commit "git-commit skillを使って日本語でコミットしてください。"'
alias commit-agy='_agy_commit "cd $(pwd) && git-commit skillを使って英語でコミットしてください。"'
alias commit-agy-ja='_agy_commit "cd $(pwd) && git-commit skillを使って日本語でコミットしてください。"'
alias commit-gemini='commit-agy'
alias commit-gemini-ja='commit-agy-ja'
