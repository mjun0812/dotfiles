#!/usr/bin/env zsh
set -euo pipefail

# 通知する端末にだけ、DMの宛先のSlackメンバーIDを置く。
user_file="$HOME/.config/rex/slack-user-id"
[[ -s $user_file ]] || exit 0
read -r user <"$user_file"
[[ ! -f ~/.zshrc.local ]] || source ~/.zshrc.local
: "${SLACK_BOT_TOKEN:?}"

rex="$HOME/.local/bin/rex"
[[ $OSTYPE == darwin* ]] && rex="/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"

exec "$rex" --autostart=false do "$HOME/.config/rex/slack.lua" --all user="$user"
