#!/usr/bin/env zsh
set -euo pipefail

# Rexのセッション名とタブの名前を付け直すscriptを、miseのuser serviceとして常駐させる。
# Rexにはscriptを常駐させる仕組みが無い

# macOSのrexはappの中にあり、PATHに無い
rex="$HOME/.local/bin/rex"
[[ $OSTYPE == darwin* ]] && rex="/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"

# serverが居ないときに、rexコマンドに別のserverを起動させない。
# macOSのserverはappが管理し、Linuxのserverは接続を受けたsystemdが起動する
export REX_AUTOSTART=0
exec "$rex" do "$HOME/.config/rex/session-names.lua" --all
