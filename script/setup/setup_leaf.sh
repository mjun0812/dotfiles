#!/usr/bin/env zsh
# leafのRex plugin (~/.config/rex/plugins/leaf/init.lua) を置く。
# miseのpostinstall (config/dot_config/mise/config.macos.toml) からleafのinstall / upgrade時に呼ばれ、install.shからも呼ばれる。
# pluginはleafの実行ファイルに埋め込まれていて、入っているleafの版のものが書き出されるので、git管理に入れず、leafの更新のたびに作り直す。
#
# `leaf rex install`は、pluginを書き出したうえで、Rexのinit.luaへ読み込みのブロックを書き足す。
# ブロックはmachineごとの絶対パスを含み、leafが文書を開閉するたびに書き換わる。init.luaはdotfilesへのsymlinkなので、書き換えはrepositoryのファイルを変えてしまう。
# そこで、REX_CONFIGでブロックの書き込み先を使い捨てのファイルへ向け、読み込みはdotfilesのinit.luaに書く。pluginはREX_CONFIGと同じディレクトリのplugins/leaf/へ書き出される。
#
# leafはpluginを書き出したあとにrexで設定を検査する。Rexの外のterminalではrexがPATHに無く、leafは失敗で終わるので、成否はpluginの有無で確かめる。

set -eu

plugin=~/.config/rex/plugins/leaf/init.lua
loader=~/.config/rex/leaf-loader.lua
trap 'rm -f "$loader"' EXIT

rm -f "$plugin"
REX_CONFIG="$loader" leaf rex install >/dev/null 2>&1 || true
[[ -f $plugin ]]
