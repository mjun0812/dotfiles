#!/usr/bin/env zsh
# Antigravity (agy) のhook (camelCase JSON / strict protojson) と、dotfiles共通のhookスクリプト群を仲介するアダプタ。
#
# Usage:
#   agy-hook.sh <action>
#     action: session-start | pre-invocation | pre-tool-activity | pre-tool-run-command | pre-tool-file-guard | post-tool-report

set -u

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
    jq '{session_id: (.conversationId // ""), tool_name: (.toolCall.name // ""), tool_input: (.toolCall.args // {})}' <<<"$input" |
        "$hooks_dir/orch-worker-activity.sh" >/dev/null 2>&1 || true
    print -r -- '{"decision":"allow"}'
    ;;

pre-tool-file-guard)
    tool_name=$(jq -r '.toolCall.name // ""' <<<"$input")
    raw_path=$(jq -r '.toolCall.args.Path // ""' <<<"$input")
    cwd=$(jq -r '.cwd // ""' <<<"$input")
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
    print -r -- '{"decision":"allow"}'
    ;;

pre-tool-run-command)
    cwd=$(jq -r '.cwd // ""' <<<"$input")
    # 末尾の改行がコマンド置換で落ちないように末尾へ "." を足して削る。
    cmd=$(jq -r '(.toolCall.args.CommandLine // "") + "."' <<<"$input")
    cmd=${cmd%.}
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
        if [[ $(jq -r '.hookSpecificOutput.permissionDecision // ""' <<<"$guard_out" 2>/dev/null) == deny ]]; then
            deny_tool "$(jq -r '.hookSpecificOutput.permissionDecisionReason // "コマンドが拒否されました"' <<<"$guard_out")"
        fi
        updated=$(jq -r 'if .hookSpecificOutput.updatedInput.command then .hookSpecificOutput.updatedInput.command + "." else "" end' <<<"$guard_out" 2>/dev/null || true)
        if [[ -n $updated ]]; then
            cmd=${updated%.}
            rewritten=1
        fi
    fi

    gh_out=$(jq -n --arg cwd "$cwd" --arg cmd "$cmd" '{cwd: $cwd, tool_input: {command: $cmd}}' |
        "$hooks_dir/gh-body-hook.sh" 2>/dev/null || true)
    if [[ -n $gh_out && $(jq -r '.hookSpecificOutput.permissionDecision // ""' <<<"$gh_out" 2>/dev/null) == deny ]]; then
        deny_tool "$(jq -r '.hookSpecificOutput.permissionDecisionReason // "コマンドが拒否されました"' <<<"$gh_out")"
    fi

    if ((rewritten)); then
        jq -n --arg cmd "$cmd" '{decision: "allow", overwrite: {CommandLine: $cmd}}'
    else
        print -r -- '{"decision":"allow"}'
    fi
    ;;

post-tool-report)
    error_msg=$(jq -r '.error // ""' <<<"$input")
    file_path=$(jq -r '.toolCall.args.Path // ""' <<<"$input")
    cwd=$(jq -r '.cwd // ""' <<<"$input")
    session_id=$(jq -r '.conversationId // ""' <<<"$input")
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
