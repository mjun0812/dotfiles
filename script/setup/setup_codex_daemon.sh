#!/usr/bin/env zsh
set -euo pipefail

# setup_codex_daemon.sh <pin|run|restart>
#
# Codexの常駐app-serverを`codex app-server daemon`で管理する。
# daemonはpidfile管理のdetached processで、rebootでは復活しない。
# 起動はmiseのuser service (codex-app-server-daemon) が`run`を呼んで担う。
#
#   pin      mise管理のcodexをdaemonのpackageとして固定し、daemonを再起動する。
#            固定するとdaemon自身の自動更新が止まり、バージョンの権限はmiseだけになる。
#            codexのpostinstall (config/dot_config/mise/config.toml) とinstall.shから呼ぶ。
#   run      service本体。daemonを起動し、serviceが終了してprocessが回収されないよう待機する。
#   restart  pinしたままdaemonの起動環境を更新する。

# ~/.zshrc.localからAPIキーなどをdaemonに渡す
[[ ! -f ~/.zshrc.local ]] || source ~/.zshrc.local

# miseのpostinstallでは.zprofileが読み込み済みでもPATHにshimsがない。
# hookはdaemonのPATHを、shellのsnapshotは.zshrcのUSE_MISE_SHIMSを使う。
typeset -U path
# agents.zshと同じく、直接起動するRTKのhookだけはshimを通さない。
mise_data="${MISE_DATA_DIR:-$HOME/.local/share/mise}"
path=("$mise_data/installs/github-rtk-ai-rtk/latest" "$mise_data/shims" $path)
export USE_MISE_SHIMS=1

# shim経由でCodexを起動すると、miseが各toolの実体をshimsより前に追加し、daemonが旧版を使い続ける。
if [[ ${1:-} == pin && -n ${MISE_TOOL_INSTALL_PATH:-} ]]; then
    codex=$MISE_TOOL_INSTALL_PATH/codex
else
    codex=$(mise which codex)
fi
daemon() { "$codex" app-server daemon "$@"; }

case ${1:-} in
pin)
    daemon enable-remote-control
    daemon start
    daemon update --from-cli --yes
    ;;
run)
    daemon start
    exec tail -f /dev/null
    ;;
restart)
    daemon restart
    ;;
*)
    echo "usage: $0 <pin|run|restart>" >&2
    exit 2
    ;;
esac
