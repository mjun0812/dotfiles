#!/usr/bin/env zsh
# Claude Codeのsettings.jsonのdenyに当たる制限を、CodexでかけるPreToolUse hook (apply_patch|Bash)。
#   - ~/.zshrc.localの名前を含むshellコマンドを拒否する。tokenやAPIキーを置くので、中身を会話へ出さない。
#     Claude CodeではdenyのRead(~/.zshrc.local) とBash(*zshrc.local*) が同じ制限をかけている。
#     apply_patchはpatch本文がこの名前を含む文書の編集まで止めてしまうので対象にしない
#   - ホームやシステムのディレクトリを引数に取るrm -rfを拒否する。/tmpと/private/tmpは対象にしない。
#     Claude CodeではdenyのBash(rm -rf* /Users/*) などが同じ制限をかけている。
#     Claude Code本体が止めるディレクトリそのものの削除 (rm -rf /Usersなど) も、Codexではここで止める
#   - .ipynbを書き換えるpatchを拒否する。Claude CodeではdenyのEdit(//**/*.ipynb)、NotebookEditが同じ制限をかけている
#   - shellのheredocで実行するapply_patchコマンドを拒否し、apply_patchツールを使わせる。
#     編集対象に応じたルールを渡すcodex-rules-hook.shはapply_patchにだけ登録しているため
#   - Bash コマンドには、Claude Codeと共通のzsh向け検査と修正をかける。
# shell経由のpatchはBashとして届き、tool_input.commandにpatch本文を含むコマンドが入る。

set -u
source "${0:A:h}/hook-path.sh"

command -v jq >/dev/null 2>&1 || exit 0

input=$(cat)
fields=("${(@0)$(jq --raw-output0 '(.tool_name // ""), (.tool_input.command // "")' <<<"$input")}")
tool_name=$fields[1]
cmd=$fields[2]

# 引数の先頭がホームかシステムのディレクトリであるrm -rf。ディレクトリの並びはClaude Codeのdenyと揃える。
unquoted="${cmd//[\"\']/}"
rm_rf_protected='(^|[;&|(])[[:space:]]*rm -rf[^;&|]*[[:space:]](~|\$HOME|/(Users|home|root|etc|usr|opt|boot|srv|mnt|media|Volumes|Applications|Library|System|private/etc)(/|$|[[:space:];&|)]))'

reason=""
if [[ $tool_name == Bash && $cmd == *zshrc.local* ]]; then
    reason="~/.zshrc.local にはtokenやAPIキーがあるので、読まないこと。内容が必要なら、ユーザーに必要な部分だけを尋ねること。"
elif [[ $tool_name == Bash && $unquoted == *'rm -rf'* ]] && grep -qE "$rm_rf_protected" <<<"$unquoted"; then
    reason="ホームやシステムのディレクトリへのrm -rfは禁止。一時ファイルは/tmpか/private/tmpに置くこと。それ以外の削除が必要なら、ユーザーに依頼すること。"
elif [[ ${1:-} == --protect-only ]]; then
    exit 0
elif [[ $cmd == *.ipynb* ]] && grep -qE '^\*\*\* (Add File|Update File|Move to): .*\.ipynb$' <<<"$cmd"; then
    reason=".ipynbはraw JSONとして編集しないこと。nb-cli (nbコマンド) で編集し、nb-cliで行えない操作にだけJupytextを使うこと。"
elif [[ $tool_name == Bash && $cmd == *apply* ]] && grep -qE '(^|[;&|])[[:space:]]*(apply_patch|applypatch)([[:space:]]|$)' <<<"$cmd"; then
    reason="編集対象に応じたルールを受け取るため、apply_patchツールを直接使うこと。"
fi
if [[ -z $reason ]]; then
    if [[ $tool_name == Bash ]]; then
        source "${0:A:h}/shell-path-guard-hook.sh" codex
    fi
    exit 0
fi

jq -n --arg reason "$reason" '{
    hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: "deny",
        permissionDecisionReason: $reason
    }
}'
exit 0
