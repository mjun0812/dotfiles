#!/usr/bin/env bash
set -euo pipefail

# 通知のクリックで、sessionが動いているterminalのpaneへ戻る。
#
# Usage:
#   activate-pane.sh [WEZTERM_PANE_ID] [SESSION_ID] [SESSION_TTY]

PANE_ID="${1:-}"
SESSION_ID="${2:-}"
SESSION_TTY="${3:-}"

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

# WEZTERM_PANEを持たないsessionのpaneは、ttyで探す。herdr内のsessionのttyはherdrのpaneのもので、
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
elif ((${#PANE_TTYS[@]} > 0)) &&
    osascript "${BASH_SOURCE[0]%/*}/focus-ghostty-terminal.applescript" "${PANE_TTYS[@]}" >/dev/null 2>&1; then
    :
elif [[ $PANE_ID =~ ^[0-9]+$ && $SESSION_ID =~ ^[[:alnum:]_-]+$ ]]; then
    open -g "hammerspoon://wezterm-focus?session=${SESSION_ID}&pane=${PANE_ID}" \
        >/dev/null 2>&1 || true
else
    WEZTERM_BIN="$(command -v wezterm || true)"
    if [[ -z $WEZTERM_BIN ]]; then
        for candidate in /opt/homebrew/bin/wezterm /usr/local/bin/wezterm; do
            if [[ -x $candidate ]]; then
                WEZTERM_BIN="$candidate"
                break
            fi
        done
    fi

    if [[ -n $WEZTERM_BIN && $PANE_ID =~ ^[0-9]+$ ]]; then
        "$WEZTERM_BIN" cli activate-pane --pane-id "$PANE_ID" >/dev/null 2>&1 || true
    elif [[ -n $WEZTERM_BIN ]] && ((${#PANE_TTYS[@]} > 0)); then
        # herdr内には、herdrのserverを起動したときのWEZTERM_UNIX_SOCKETが残っている。WezTermを
        # 再起動した後は繋がらないので、変数を外して今のWezTermを探させる。
        WEZTERM_TTYS="$(env -u WEZTERM_UNIX_SOCKET "$WEZTERM_BIN" cli --no-auto-start list --format json 2>/dev/null |
            jq -r '.[].tty_name' 2>/dev/null || true)"
        for PANE_TTY in "${PANE_TTYS[@]}"; do
            if grep -qxF "$PANE_TTY" <<<"$WEZTERM_TTYS"; then
                # wezterm cliはwindowを前面に出せないので、paneのttyへuser varを書き込み、
                # wezterm.luaのuser-var-changedにwindowとpaneを切り替えさせる。
                printf '\033]1337;SetUserVar=%s=%s\007' dotfiles_focus_pane "$(date +%s | base64)" \
                    >"$PANE_TTY" 2>/dev/null || true
                open -a WezTerm >/dev/null 2>&1 || true
                break
            fi
        done
    fi
fi

[[ -n $HERDR_PANE ]] || exit 0
"$HERDR_BIN" agent focus "$HERDR_PANE" >/dev/null 2>&1 || true
