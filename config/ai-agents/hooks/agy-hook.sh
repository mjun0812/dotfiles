#!/usr/bin/env zsh
# Antigravity (agy) のhook (camelCase JSON / strict protojson) と、dotfiles共通のhookスクリプト群を仲介するアダプタ。
#
# Usage:
#   agy-hook.sh <action>
#     action: session-start | pre-invocation | pre-tool-activity | pre-tool-run-command | pre-tool-file-guard | post-tool-report

set -u
source "${0:A:h}/hook-path.sh"

action=${1:-}
hooks_dir=${0:A:h}
input=$(cat)

deny_tool() {
    jq -n --arg reason "$1" '{decision: "deny", reason: $reason}'
    exit 0
}

if ! command -v jq >/dev/null 2>&1; then
    if [[ $action == pre-tool-* ]]; then
        print -r -- '{"decision":"allow"}'
    else
        print -r -- '{}'
    fi
    exit 0
fi

case $action in
session-start)
    jq '{session_id: (.conversationId // "")}' <<<"$input" | "$hooks_dir/capture-wezterm-pane-hook.sh" >/dev/null 2>&1 || true
    print -r -- '{}'
    ;;

pre-invocation)
    session_id=$(jq -r '.conversationId // ""' <<<"$input")
    report_file=""
    if [[ $session_id =~ '^[[:alnum:]_-]+$' ]]; then
        report_file="${TMPDIR:-/tmp}/agy-report-${session_id}"
    fi
    if [[ -n $report_file && -s $report_file ]]; then
        msg=$(<"$report_file")
        rm -f "$report_file"
        jq -n --arg msg "$msg" '{injectSteps: [{systemMessage: {systemMessage: $msg}}]}'
    else
        print -r -- '{}'
    fi
    ;;

pre-tool-activity)
    "$hooks_dir/orch-worker-activity.sh" <<<"$input" >/dev/null 2>&1 || true
    print -r -- '{"decision":"allow"}'
    ;;

pre-tool-file-guard)
    fields=("${(@0)$(jq --raw-output0 '(.toolCall.name // ""), (.toolCall.args.Path // ""), (.cwd // "")' <<<"$input")}")
    tool_name=$fields[1]
    raw_path=$fields[2]
    cwd=$fields[3]
    if [[ -z $raw_path ]]; then
        print -r -- '{"decision":"allow"}'
        exit 0
    fi
    [[ $raw_path == "~/"* ]] && raw_path="$HOME/${raw_path#\~/}"
    [[ $raw_path == /* || -z $cwd ]] || raw_path="$cwd/$raw_path"
    norm=${raw_path:a}

    if [[ $norm == "$HOME/.zshrc.local" ]]; then
        deny_tool "~/.zshrc.local にはtokenやAPIキーがあるので、読まないこと。内容が必要なら、ユーザーに必要な部分だけを尋ねること。"
    elif [[ $norm == "$HOME/.ssh" || $norm == "$HOME/.ssh/"* ]]; then
        deny_tool "~/.ssh 配下は認証鍵を含むためアクセス禁止です。"
    elif [[ $norm == "$HOME/.aws" || $norm == "$HOME/.aws/"* ]]; then
        deny_tool "~/.aws 配下は認証情報を含むためアクセス禁止です。"
    elif [[ ${norm:t} == .env ]]; then
        deny_tool ".env は秘密情報を含むためアクセス禁止です。"
    elif [[ $norm == */secrets/* || ${norm:t} == secrets ]]; then
        deny_tool "secrets 配下は秘密情報を含むためアクセス禁止です。"
    elif [[ $tool_name == (write_file|edit_file) && $norm == *.ipynb ]]; then
        deny_tool ".ipynbはraw JSONとして編集しないこと。nb-cli (nbコマンド) で編集し、nb-cliで行えない操作にだけJupytextを使うこと。"
    fi
    if [[ $tool_name == (write_file|edit_file) && $raw_path == *.md ]]; then
        jafix hook antigravity --exclude-dir .mjun <<<"$input" >/dev/null 2>&1
    fi
    print -r -- '{"decision":"allow"}'
    ;;

pre-tool-run-command)
    fields=("${(@0)$(jq --raw-output0 '(.cwd // ""), (.toolCall.args.CommandLine // "")' <<<"$input")}")
    cwd=$fields[1]
    cmd=$fields[2]
    if [[ -z $cmd ]]; then
        print -r -- '{"decision":"allow"}'
        exit 0
    fi

    # ホームやシステムのディレクトリを引数に取るrm -rf。並びはClaude Code・Codexのdenyと揃える。
    rm_rf_protected='(^|[;&|(])[[:space:]]*rm -rf[^;&|]*[[:space:]](~|\$HOME|/(Users|home|root|etc|usr|opt|boot|srv|mnt|media|Volumes|Applications|Library|System|private/etc)(/|$|[[:space:];&|)]))'
    if [[ $cmd == *zshrc.local* ]]; then
        deny_tool "~/.zshrc.local にはtokenやAPIキーがあるので、読まないこと。内容が必要なら、ユーザーに必要な部分だけを尋ねること。"
    elif grep -qE "$rm_rf_protected" <<<"${cmd//[\"\']/}"; then
        deny_tool "ホームやシステムのディレクトリへのrm -rfは禁止。一時ファイルは/tmpか/private/tmpに置くこと。それ以外の削除が必要なら、ユーザーに依頼すること。"
    elif grep -qE '(^|[;&|(])[[:space:]]*(curl|wget)[[:space:]][^;&|]*\|[[:space:]]*(sh|bash|zsh)([[:space:]]|$)' <<<"$cmd"; then
        deny_tool "curl/wget の出力を直接シェルへパイプ実行することは禁止です。"
    fi

    rewritten=0
    guard_out=$(jq -n --arg cmd "$cmd" '{tool_name: "Bash", tool_input: {command: $cmd}}' |
        "$hooks_dir/shell-path-guard-hook.sh" 2>/dev/null || true)
    if [[ -n $guard_out ]]; then
        fields=("${(@0)$(jq --raw-output0 '.hookSpecificOutput |
            (.permissionDecision // ""), (.permissionDecisionReason // "コマンドが拒否されました"), (.updatedInput.command // "")' <<<"$guard_out")}")
        [[ $fields[1] == deny ]] && deny_tool "$fields[2]"
        if [[ -n $fields[3] ]]; then
            cmd=$fields[3]
            rewritten=1
        fi
    fi

    if [[ $cmd == *gh* ]]; then
        gh_out=$(jq -n --arg cwd "$cwd" --arg cmd "$cmd" '{cwd: $cwd, tool_input: {command: $cmd}}' |
            "$hooks_dir/gh-body-hook.sh" 2>/dev/null || true)
        if [[ -n $gh_out ]]; then
            reason=$(jq -r '.hookSpecificOutput | select(.permissionDecision == "deny") | .permissionDecisionReason' <<<"$gh_out")
            [[ -z $reason ]] || deny_tool "$reason"
        fi
    fi

    if ((rewritten)); then
        jq -n --arg cmd "$cmd" '{decision: "allow", overwrite: {CommandLine: $cmd}}'
    else
        print -r -- '{"decision":"allow"}'
    fi
    ;;

post-tool-report)
    fields=("${(@0)$(jq --raw-output0 '(.error // ""), (.toolCall.args.Path // ""), (.cwd // ""), (.conversationId // "")' <<<"$input")}")
    error_msg=$fields[1]
    file_path=$fields[2]
    cwd=$fields[3]
    session_id=$fields[4]
    if [[ $file_path == *.md ]]; then
        jafix hook antigravity --exclude-dir .mjun <<<"$input" 2>/dev/null || print -r -- '{}'
        exit 0
    fi
    if [[ -z $error_msg && -n $file_path && $session_id =~ '^[[:alnum:]_-]+$' ]]; then
        report_err=$(jq -n --arg cwd "$cwd" --arg path "$file_path" '{cwd: $cwd, tool_input: {file_path: $path}}' |
            "$hooks_dir/report-hook.sh" 2>&1 >/dev/null)
        report_status=$?
        if ((report_status == 2)) && [[ -n $report_err ]]; then
            print -r -- "$report_err" >>"${TMPDIR:-/tmp}/agy-report-${session_id}"
        fi
    fi
    print -r -- '{}'
    ;;

*)
    print -r -- '{}'
    ;;
esac
exit 0
