#!/usr/bin/env zsh
set -euo pipefail

# miseのuser serviceが起動するプロキシを選ぶ。Codex更新時の再ビルドは不要。
cd "${0:A:h:h}/services/codex-proxy"
dest="$HOME/.local/share/codex-proxy"
mkdir -p -m 700 "$dest"

case ${1:-go} in
go)
    go build -o "$dest/proxy-go" .
    ln -sfn proxy-go "$dest/proxy"
    ;;
python)
    uv venv --python 3.14 --allow-existing "$dest/venv"
    uv pip install --python "$dest/venv/bin/python" 'websockets==17.4'
    {
        echo "#!$dest/venv/bin/python"
        cat proxy.py
    } >"$dest/proxy-python"
    chmod +x "$dest/proxy-python"
    ln -sfn proxy-python "$dest/proxy"
    ;;
*)
    echo "usage: $0 [go|python]" >&2
    exit 2
    ;;
esac
