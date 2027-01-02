#!/usr/bin/env bash
set -euo pipefail

# 通知のクリックで、sessionが動いているterminalのpaneへ戻る。
#
# Usage:
#   activate-pane.sh [SESSION_ID] [SESSION_TTY]

SESSION_ID="${1:-}"
SESSION_TTY="${2:-}"

# herdr内のsessionなら、herdr側のworkspace/tab/paneも切り替える。
# session ID → paneの対応はherdrのclaude/codex/opencode integrationがsessionの開始時に
# herdr serverへ登録しているため、通知時にキャプチャせずクリック時に逆引きする
# (通知表示中のresumeやpane移動に追従し、herdr外のsessionではヒットせずskipされる)。
HERDR_BIN=""
HERDR_PANE=""
if [[ $SESSION_ID =~ ^[[:alnum:]_-]+$ ]] && command -v jq >/dev/null 2>&1; then
    HERDR_BIN="$(command -v herdr || true)"
    if [[ -z $HERDR_BIN && -x "$HOME/.local/share/mise/shims/herdr" ]]; then
        HERDR_BIN="$HOME/.local/share/mise/shims/herdr"
    fi
    if [[ -n $HERDR_BIN ]]; then
        HERDR_PANE="$("$HERDR_BIN" agent list 2>/dev/null |
            jq -r --arg sid "$SESSION_ID" \
                'first(.result.agents[]? | select(.agent_session.value == $sid) | .pane_id) // empty' \
                2>/dev/null || true)"
        [[ $HERDR_PANE =~ ^[[:alnum:]:_-]+$ ]] || HERDR_PANE=""
    fi
fi

# Ghosttyのpaneはttyで探す。herdr内のsessionのttyはherdrのpaneのもので、
# 端末のpaneとは一致しないので、herdrのclient (ttyを持つherdrのプロセス) のttyも候補にする。
PANE_TTYS=()
if [[ $SESSION_TTY =~ ^/dev/ttys[0-9]+$ ]]; then
    PANE_TTYS+=("$SESSION_TTY")
fi
if [[ -n $HERDR_PANE ]]; then
    while read -r CLIENT_TTY; do
        PANE_TTYS+=("/dev/$CLIENT_TTY")
    done < <(ps -axo tty=,ucomm= | awk '$2 == "herdr" && $1 != "??" { print $1 }')
fi

if [[ -n ${REX_BLOCK:-} ]]; then
    # Rexのappにpaneのあるsessionとタブを表示させてから、paneへフォーカスを移す。
    # macOSのrexはappの中にあり、hookのPATHに無いことがある。
    REX_BIN="$(command -v rex || true)"
    [[ -n $REX_BIN ]] || REX_BIN="/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
    REX_PANE="$("$REX_BIN" block inspect -s "$REX_BLOCK" "$REX_BLOCK" --json 2>/dev/null || true)"
    "$REX_BIN" do session.select \
        session_id="$(jq -r '.session_id' <<<"$REX_PANE")" \
        window_id="$(jq -r '.block.window_id' <<<"$REX_PANE")" >/dev/null 2>&1 || true
    "$REX_BIN" focus -s "$REX_BLOCK" "$REX_BLOCK" >/dev/null 2>&1 || true
    open -b com.superlogical.rex >/dev/null 2>&1 || true
elif ((${#PANE_TTYS[@]} > 0)); then
    osascript "${BASH_SOURCE[0]%/*}/focus-ghostty-terminal.applescript" "${PANE_TTYS[@]}" >/dev/null 2>&1 || true
fi

[[ -n $HERDR_PANE ]] || exit 0
"$HERDR_BIN" agent focus "$HERDR_PANE" >/dev/null 2>&1 || true
