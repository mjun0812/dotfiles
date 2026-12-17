#!/usr/bin/env bash
set -euo pipefail
source "${BASH_SOURCE[0]%/*}/hook-path.sh"

# notify-codex-hook.sh
#
# Codexのhook (UserPromptSubmit / Stop / PermissionRequest) から
# stdinで渡されるJSONを読み、リポジトリ名・セッションID短縮・実メッセージを含む
# 通知をnotify.sh経由で送出する。
#
# CodexにはClaude CodeのterminalSequenceに相当するhook出力プロトコルが無いため、
# notify.shの自動判定 (ローカルはネイティブ通知、SSHは/dev/ttyへのOSC) に委ねる。
#
# hook定義を変更するとCodexの信頼ハッシュが無効になり再承認が必要になるため、
# 通知の条件や文言はすべてこのスクリプト側に置き、hooks.jsonにはパスだけを書く。
#
# Usage:
#   notify-codex-hook.sh <event>
#     event: turn_start | stop | permission

# 応答がこの秒数未満で終わったターンではstopの通知を出さない。
MIN_ELAPSED_SEC=300

EVENT="${1:-stop}"
INPUT="$(cat || true)"

# mjun-orchestrateのworkerの状態は、orchestratorが受け取ってユーザーへ伝えるので、ここでは通知しない。
# workerかどうかはorch-worker-report.shが依頼の本文から見分ける。
# Codexは共有のdaemonでhookを動かすので、orchestratorがpaneに付けるMJUN_ORCH_WORKERはここに届かない。
if printf '%s' "$INPUT" | "${BASH_SOURCE[0]%/*}/orch-worker-report.sh" "$EVENT"; then
    exit 0
fi

# 通知本文に載せるため、改行の除去・連続空白の圧縮・長さ制限を行う。
# head -cがマルチバイト文字の途中で切った場合の壊れたバイト列はiconv -cで落とす。
sanitize() {
    printf '%s' "$1" | tr '\n' ' ' | LC_ALL=C sed 's/  */ /g; s/^ *//; s/ *$//' | head -c "$2" | iconv -f UTF-8 -t UTF-8 -c 2>/dev/null || true
}

# NUL区切りで、空の項目や本文中の改行も保持する。
{
    IFS= read -r -d '' CWD
    IFS= read -r -d '' SESSION_ID
    IFS= read -r -d '' LAST_MESSAGE
    IFS= read -r -d '' TOOL_NAME
    IFS= read -r -d '' TOOL_COMMAND
    IFS= read -r -d '' TOOL_DESCRIPTION
} < <(jq --raw-output0 '(.cwd, .session_id, .last_assistant_message, .tool_name, .tool_input.command, .tool_input.description) | . // ""' <<<"$INPUT")

REPO="$(basename "${CWD:-unknown}")"
SHORT_SID="${SESSION_ID:0:8}"

TURN_FILE=""
if [[ $SESSION_ID =~ ^[[:alnum:]_-]+$ ]]; then
    TURN_FILE="${TMPDIR:-/tmp}/codex-turn-${SESSION_ID}"
fi

# UserPromptSubmitではターン開始時刻の記録だけを行う。
# このイベントのstdoutは追加コンテキストとして扱われるため、何も出力しない。
if [[ $EVENT == "turn_start" ]]; then
    if [[ -n $TURN_FILE ]]; then
        date +%s >"$TURN_FILE"
    fi
    exit 0
fi

case "$EVENT" in
stop)
    # 短時間で終わったターンは通知しない。開始時刻はturn_startが記録する。
    # 記録が無い場合 (セッション再開直後など) は通知する。
    if [[ -n $TURN_FILE && -f $TURN_FILE ]]; then
        STARTED_AT="$(cat "$TURN_FILE")"
        rm -f "$TURN_FILE"
        if [[ $STARTED_AT =~ ^[0-9]+$ ]] && (($(date +%s) - STARTED_AT < MIN_ELAPSED_SEC)); then
            exit 0
        fi
    fi
    TITLE="✅ Codex [${REPO}]${SHORT_SID:+ #${SHORT_SID}}"
    BODY="$(sanitize "$LAST_MESSAGE" 150)"
    BODY="${BODY:-次の指示を待っています}"
    ;;
permission)
    TITLE="🔐 Codex [${REPO}]${SHORT_SID:+ #${SHORT_SID}}"
    if [[ -n $TOOL_DESCRIPTION ]]; then
        BODY="$TOOL_DESCRIPTION"
    elif [[ -n $TOOL_NAME && -n $TOOL_COMMAND ]]; then
        BODY="${TOOL_NAME}: ${TOOL_COMMAND}"
    else
        BODY="${TOOL_NAME:-ツール実行}の許可を待っています"
    fi
    BODY="$(sanitize "$BODY" 150)"
    ;;
*)
    TITLE="Codex [${REPO}]"
    BODY="イベント: $EVENT"
    ;;
esac

# notify.shは、REX_BLOCKがあるとRexのpaneのsessionとみなし、通知を出すのをRexが前面にあるときに限る。
# Codexは共有のdaemonでhookを動かすので、ここに届くREX_BLOCKはdaemonを起動した端末のもので、
# sessionの端末とは関係が無い。sessionの端末で動くTUIのプロセスを、sessionと同じcwdを持つことで探し、
# そのREX_BLOCKを渡す。同じcwdのTUIがRexの外にもあれば、どちらのsessionか決められないので常に通知する。
TUI_REX_BLOCK=""
REX_BLOCK_RE=' REX_BLOCK=([^ ]+) '
while read -r TUI_PID; do
    [[ $(lsof -a -d cwd -p "$TUI_PID" -Fn 2>/dev/null | sed -n 's/^n//p') == "$CWD" ]] || continue
    if [[ ! " $(ps eww -o command= -p "$TUI_PID" 2>/dev/null) " =~ $REX_BLOCK_RE ]]; then
        TUI_REX_BLOCK=""
        break
    fi
    TUI_REX_BLOCK="${BASH_REMATCH[1]}"
done < <(ps -axo pid=,tty=,ucomm= | awk '$2 != "??" && $3 == "codex" { print $1 }')

REX_BLOCK="$TUI_REX_BLOCK" ~/.dotfiles/script/notify/notify.sh "$TITLE" "$BODY" "$SESSION_ID" codex >/dev/null 2>&1 || true
