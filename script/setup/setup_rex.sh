#!/usr/bin/env zsh
# Rexのserverとrexコマンドを公式のinstall scriptで入れ、agent向けのskillを置く。install.shからLinuxでだけ呼ばれる。
# macOSのappは手で入れ、更新もapp自身が行うので、ここでは扱わない。
#
# --userを付けると、sudoを使わずに~/.local/bin/rexへ入る。systemdが動いていれば、起動時にserverを立てる設定までscriptが行う。
# 繰り返し実行すると、入れたときのchannelのまま最新版へ更新する。
#
# rex skill setupは、~/.claude/skills/rexと~/.agents/skills/rexを置く。hookはdotfilesの設定に宣言済みで、内容が同じなら設定ファイルを書き換えない。
# Rexの更新でhookの書式が変わると、symlink先であるrepositoryのファイルが書き換わるので、その差分はcommitする。
#
# セッション名をagentに付けさせる指示は、promptへの注入になるので切る。この選択はhookの行ではなくskillに記録され、
# setupはskillに合わせてhookを書き直す。skillが無いmachineでも切れるように、毎回明示する。

set -euo pipefail

curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh -s -- --user
"$HOME/.local/bin/rex" skill setup --session-naming=false
