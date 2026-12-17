#!/usr/bin/env zsh
set -euo pipefail

# skills syncはAPMで管理している他のツールのskillも展開するため、組み込みのmiseだけを選ぶ。
cd "${0:A:h:h:h}"
skill=$(mise skills ls --json | jq -er '.[] | select(.tool == "mise" and .name == "mise") | .path')
ln -sfn "$skill" .agents/skills/mise
