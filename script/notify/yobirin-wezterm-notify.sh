#!/usr/bin/env bash
set -euo pipefail

TITLE="${1:-Claude Code}"
MESSAGE="${2:-Notification}"
PANE_ID="${3:-}"
SESSION_ID="${4:-}"
PROFILE="${5:-}"
SESSION_TTY="${6:-}"

[[ $PROFILE =~ ^[a-z0-9]*$ ]] || PROFILE=""

# hook経由はPATHが薄いことがあるため、bundle symlinkとmise shimsへ明示的にfallbackする。
YOBIRIN_BIN="$(command -v yobirin || true)"
if [[ -z $YOBIRIN_BIN ]]; then
    for candidate in "$HOME/.local/bin/yobirin" "$HOME/.local/share/mise/shims/yobirin"; do
        if [[ -x $candidate ]]; then
            YOBIRIN_BIN="$candidate"
            break
        fi
    done
fi

[[ -n $YOBIRIN_BIN ]] || exit 0

# 指定プロファイルの派生バンドルが未インストールなら、デフォルトの名義へフォールバックする
# (yobirin list --jsonでインストール済みプロファイルを確認できる)。
if [[ -n $PROFILE ]] && command -v jq >/dev/null 2>&1; then
    if ! "$YOBIRIN_BIN" list --json 2>/dev/null |
        jq -e --arg p "$PROFILE" '.bundles[] | select(.profile == $p)' >/dev/null 2>&1; then
        PROFILE=""
    fi
fi

GROUP_ID="${SESSION_ID:-${PANE_ID:+pane-${PANE_ID}}}"

# yobirinは--timeout省略時に無期限待機するため、hookからは必ず明示指定する。
# $( ) はyobirinの遅延exit (結果出力後約1秒の再起動防御) までwaitpidで待ってしまい、
# 通知クリックからpane活性化までその分遅れる。process substitution + readなら
# 結果の1行目が届いた瞬間に先へ進める (yobirinは結果を即時flushする)。
# --print result (yobirin v1.2.0以降) で結果種別の生値だけを受け取り、jqでの解析を省く。
# --exit-codeを使わないのも同じ理由: 終了コードはプロセス終了 (遅延exit後) まで
# 確定しないため、即時readの最適化が失われる。
read -r RESULT_TYPE < <(
    "$YOBIRIN_BIN" \
        ${PROFILE:+--profile "$PROFILE"} \
        --title "$TITLE" \
        --message "$MESSAGE" \
        ${GROUP_ID:+--group "dotfiles-wezterm-${GROUP_ID}"} \
        --timeout 600 \
        --print result \
        2>/dev/null
) || true

if [[ $RESULT_TYPE == clicked || $RESULT_TYPE == action ]]; then
    "$HOME/.dotfiles/script/notify/activate-pane.sh" "$PANE_ID" "$SESSION_ID" "$SESSION_TTY"
fi
