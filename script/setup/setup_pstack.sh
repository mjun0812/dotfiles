#!/usr/bin/env zsh
export CLAUDE_CONFIG_DIR="$HOME/.claude-pstack"
claude plugin marketplace add cursor/plugins
claude plugin install pstack@cursor-plugins -s user

export CODEX_HOME="$HOME/.codex-pstack"
codex plugin marketplace add cursor/plugins
codex plugin add pstack@cursor-plugins

# OpenCodeはClaude Code向けのpluginを入れられないので、claude-pstackに入れた本体を参照する。
# 本体のパスは版ごとに変わるため、opencode.jsonが指す固定の名前でlinkし直す (版を上げたら、このscriptを再実行する)
OPENCODE_PSTACK_DIR="$HOME/.opencode-pstack"
pstack_dir=$(claude plugin list --json | jq -r '.[] | select(.id == "pstack@cursor-plugins") | .installPath')
mkdir -p "$OPENCODE_PSTACK_DIR/agents" "$OPENCODE_PSTACK_DIR/plugins"
ln -sfn "$pstack_dir" "$OPENCODE_PSTACK_DIR/pstack"

# pstackのsubagentの定義は、そのままだとOpenCodeでは主agentになる。subagentにし、
# OpenCodeのモデルIDではないmodelと、OpenCodeに無いis_backgroundを消した写しを置く
for agent in "$pstack_dir"/agents/*.md; do
    awk 'NR == 1 { print; print "mode: subagent"; next } /^(model|is_background):/ { next } { print }' "$agent" >"$OPENCODE_PSTACK_DIR/agents/${agent:t}"
done
