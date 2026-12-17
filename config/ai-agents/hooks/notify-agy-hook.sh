#!/usr/bin/env zsh
# Antigravity (agy) のhook (PreInvocation / Stop) からstdinで渡されるcamelCase JSONを読み、
# リポジトリ名・会話ID短縮・最後の応答やエラー情報を含む通知をnotify.sh経由で送出する。
#
# Usage:
#   notify-agy-hook.sh <event>
#     event: pre_invocation | stop

set -u
source "${0:A:h}/hook-path.sh"

# 応答がこの秒数未満で終わったターンではstopの通知を出さない。
min_elapsed_sec=300

event=${1:-stop}
input=$(cat)

# agyのhookはstdoutをstrict protojsonで解釈するため、常に有効な空オブジェクトを返す。
trap 'print -r -- "{}"' EXIT

command -v jq >/dev/null 2>&1 || exit 0

fields=("${(@0)$(jq -j '
    [
        (.cwd // ""),
        (.conversationId // ""),
        ((.invocationNum // -1) | tostring),
        (.lastUserInput // ""),
        (.terminationReason // ""),
        (.error // ""),
        (if .fullyIdle == false then "false" else "true" end),
        (.transcriptPath // "")
    ] | join("\u0000")
' <<<"$input" 2>/dev/null)}")

cwd=${fields[1]-}
session_id=${fields[2]-}
invocation_num=${fields[3]--1}
last_user_input=${fields[4]-}
termination_reason=${fields[5]-}
error_msg=${fields[6]-}
fully_idle=${fields[7]-true}
transcript_path=${fields[8]-}

turn_file=""
if [[ $session_id =~ '^[[:alnum:]_-]+$' ]]; then
    turn_file="${TMPDIR:-/tmp}/agy-turn-${session_id}"
fi

# PreInvocationはターン内のモデル呼び出しごとに発火するため、先頭 (0) だけをターン開始として扱う。
if [[ $event == pre_invocation ]]; then
    [[ $invocation_num == 0 ]] || exit 0
    worker_payload=$(jq -n --arg sid "$session_id" --arg prompt "$last_user_input" '{session_id: $sid, prompt: $prompt}')
    if print -r -- "$worker_payload" | "${0:A:h}/orch-worker-report.sh" turn_start || [[ -n ${MJUN_ORCH_WORKER:-} ]]; then
        exit 0
    fi
    [[ -n $turn_file ]] && date +%s >|"$turn_file"
    if [[ $session_id =~ '^[[:alnum:]_-]+$' ]]; then
        pkill -f "dotfiles-wezterm-${session_id}" 2>/dev/null || true
    fi
    exit 0
fi

# バックグラウンドタスク実行中の停止はターン未完了なので通知しない。
[[ $fully_idle == true ]] || exit 0

worker_payload=$(jq -n --arg sid "$session_id" '{session_id: $sid}')
if print -r -- "$worker_payload" | "${0:A:h}/orch-worker-report.sh" stop || [[ -n ${MJUN_ORCH_WORKER:-} ]]; then
    exit 0
fi

if [[ $termination_reason == USER_CANCELED ]]; then
    [[ -n $turn_file ]] && rm -f "$turn_file"
    exit 0
fi

repo=${${cwd:-unknown}:t}
short_sid=${session_id[1,8]}

if [[ -n $error_msg || ($termination_reason != "" && $termination_reason != (NO_TOOL_CALL|INJECTED_RESPONSE|TERMINAL_STEP_TYPE)) ]]; then
    [[ -n $turn_file ]] && rm -f "$turn_file"
    title="⚠️ Antigravity [${repo}]${short_sid:+ #${short_sid}}"
    if [[ -n $error_msg && -n $termination_reason ]]; then
        raw_body="${termination_reason}: ${error_msg}"
    elif [[ -n $error_msg ]]; then
        raw_body=$error_msg
    else
        raw_body="応答がエラーで打ち切られました (${termination_reason})"
    fi
    max_bytes=200
else
    if [[ -n $turn_file && -f $turn_file ]]; then
        started_at=$(<"$turn_file")
        rm -f "$turn_file"
        if [[ $started_at =~ '^[0-9]+$' ]] && (($(date +%s) - started_at < min_elapsed_sec)); then
            exit 0
        fi
    fi
    title="✅ Antigravity [${repo}]${short_sid:+ #${short_sid}}"
    raw_body=""
    if [[ -n $transcript_path && -r $transcript_path ]]; then
        raw_body=$(tail -n 50 "$transcript_path" 2>/dev/null |
            jq -rs '[.[] | select(.type == "PLANNER_RESPONSE" and (.content // "") != "") | .content] | last // ""' 2>/dev/null || true)
    fi
    [[ -n $raw_body ]] || raw_body="次の指示を待っています"
    max_bytes=150
fi

# 通知本文に載せるため、改行の除去・連続空白の圧縮・長さ制限を行う。
# head -cがマルチバイト文字の途中で切った場合の壊れたバイト列はiconv -cで落とす。
body=$(print -rn -- "$raw_body" | tr '\n' ' ' | LC_ALL=C sed 's/  */ /g; s/^ *//; s/ *$//' | head -c "$max_bytes" | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null || true)
[[ -n $body ]] || body="次の指示を待っています"

~/.dotfiles/script/notify/notify.sh "$title" "$body" "$session_id" agy >/dev/null 2>&1 || true
exit 0
