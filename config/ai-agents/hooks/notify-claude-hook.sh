#!/usr/bin/env bash
set -euo pipefail
source "${BASH_SOURCE[0]%/*}/hook-path.sh"

# notify-claude-hook.sh
#
# Claude Codeのhook (UserPromptSubmit / PermissionRequest / Stop / StopFailure) から
# stdinで渡されるJSONを読み、リポジトリ名・セッションID短縮・実メッセージ/
# エラー情報を含むリッチな通知をnotify.sh経由で送出する。
#
# Usage:
#   notify-claude-hook.sh <event>
#     event: turn_start | permission_request | stop | stop_failure

# 応答がこの秒数未満で終わったターンではstopの通知を出さない。
MIN_ELAPSED_SEC=300

EVENT="${1:-stop}"
INPUT="$(cat || true)"

# mjun-orchestrateのworkerの状態は、orchestratorが受け取ってユーザーへ伝えるので、ここでは通知しない。
# workerかどうかはorch-worker-report.shが依頼の本文から見分ける。
# 依頼を受ける前 (起動時の確認など) は、orchestratorがpaneに付けるMJUN_ORCH_WORKERで見分ける。
if printf '%s' "$INPUT" | "${BASH_SOURCE[0]%/*}/orch-worker-report.sh" "$EVENT" || [[ -n ${MJUN_ORCH_WORKER:-} ]]; then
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
    IFS= read -r -d '' MESSAGE
    IFS= read -r -d '' TOOL_NAME
    IFS= read -r -d '' LAST_MESSAGE
    IFS= read -r -d '' ERROR_TYPE
    IFS= read -r -d '' ERROR_MESSAGE
} < <(jq --raw-output0 '(.cwd, .session_id, .message, .tool_name, .last_assistant_message, .error_type, .error_message) | . // ""' <<<"$INPUT")

REPO="$(basename "${CWD:-unknown}")"
SHORT_SID="${SESSION_ID:0:8}"

TURN_FILE=""
if [[ $SESSION_ID =~ ^[[:alnum:]_-]+$ ]]; then
    TURN_FILE="${TMPDIR:-/tmp}/claude-turn-${SESSION_ID}"
fi

# UserPromptSubmitではターン開始時刻の記録と、前のターンの通知の後始末を行う。
# このイベントのstdoutはプロンプトへの追加コンテキストとして扱われるため、何も出力しない。
if [[ $EVENT == "turn_start" ]]; then
    if [[ -n $TURN_FILE ]]; then
        date +%s >"$TURN_FILE"
    fi
    # 通知をクリックせず会話を再開した場合、応答待ちのyobirinプロセスへSIGTERMを送り、
    # 古い通知をプロセスごとキャンセルする (yobirin v1.3.0以降: 自分の通知を通知センター
    # から削除してcanceledで終了する)。group文字列がargvに載っているためPID管理は不要。
    # セッションIDはUUID固定長のため、別セッションIDへの前方一致誤爆は起きない。
    if [[ $SESSION_ID =~ ^[[:alnum:]_-]+$ ]]; then
        pkill -f "dotfiles-wezterm-${SESSION_ID}" 2>/dev/null || true
    fi
    exit 0
fi

case "$EVENT" in
permission_request)
    TITLE="🔐 Claude Code [${REPO}]${SHORT_SID:+ #${SHORT_SID}}"
    BODY="$(sanitize "${TOOL_NAME:+${TOOL_NAME} の}許可を待っています" 150)"
    ;;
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
    TITLE="✅ Claude Code [${REPO}]${SHORT_SID:+ #${SHORT_SID}}"
    BODY="$(sanitize "$LAST_MESSAGE" 150)"
    BODY="${BODY:-次の指示を待っています}"
    ;;
stop_failure)
    TITLE="⚠️ Claude Code [${REPO}]${SHORT_SID:+ #${SHORT_SID}}"
    if [[ -n $ERROR_TYPE && -n $ERROR_MESSAGE ]]; then
        BODY="${ERROR_TYPE}: ${ERROR_MESSAGE}"
    elif [[ -n $ERROR_TYPE ]]; then
        BODY="API エラー: ${ERROR_TYPE}"
    elif [[ -n $ERROR_MESSAGE ]]; then
        BODY="${ERROR_MESSAGE}"
    else
        BODY="応答がエラーで打ち切られました"
    fi
    BODY="$(sanitize "$BODY" 200)"
    ;;
*)
    TITLE="Claude Code [${REPO}]"
    BODY="${MESSAGE:-イベント: $EVENT}"
    ;;
esac

# Claude Code hookはTTYを持たないため、ローカルmacOSではyobirinを直接起動する。
# セッション開始時にHammerspoonへ保存したWezTerm windowへ、通知クリックで戻る。
if [[ $(uname -s) == Darwin* && -z ${SSH_CONNECTION:-} && -z ${SSH_CLIENT:-} && -z ${SSH_TTY:-} ]]; then
    ~/.dotfiles/script/notify/notify.sh --native "$TITLE" "$BODY" "$SESSION_ID" claude >/dev/null 2>&1 || true
    exit 0
fi

# OSC通知ペイロード(OSC 9/777判定・サニタイズ・tmuxパススルー込み)を生成する。
# hookの子プロセスのstdoutはTTYに繋がっておらず、OSCを直接書いても届かないため、
# Claude Codeのhook出力プロトコルであるterminalSequence JSONとして返し、
# TTYに直結したClaude Code本体にターミナルへ送出させる。
# (Claude CodeがサポートするterminalSequenceはOSC 0/1/2/9/99/777とBELのみ)
SEQ="$(~/.dotfiles/script/notify/notify.sh --emit-osc "$TITLE" "$BODY" 2>/dev/null || true)"

# ペイロードが空なら何も出力せず正常終了する(hookを失敗させない)。
[[ -z $SEQ ]] && exit 0

# jqの--argで制御文字を含む値も安全にJSONエスケープされる。
jq -n --arg seq "$SEQ" '{terminalSequence: $seq}'
