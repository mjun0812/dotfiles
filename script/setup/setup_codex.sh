#!/usr/bin/env zsh
set -euo pipefail

cd "${0:A:h:h}/services/codex-proxy"
dest="$HOME/.local/share/codex-proxy"
mkdir -p -m 700 "$dest"
go build -o "$dest/proxy" .
