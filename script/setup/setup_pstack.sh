#!/usr/bin/env zsh
# pstack (cursor/pluginsのplugin) を、claude-pstack・codex-pstack関数が使う設定ディレクトリへ入れて有効にし、
# config/ai-agents/claude-pstack/skills.txtに並べた共有skillをclaude-pstackへlinkして、本体と同じMCPを設定する。
# どのコマンドも入れ済みの状態で繰り返して成功するので、入っているかを判定せずに毎回実行する。
# 入れた版のまま使い、更新はしない。

DOTPATH=${0:A:h:h:h}

export CLAUDE_CONFIG_DIR="$HOME/.claude-pstack"
claude plugin marketplace add cursor/plugins
claude plugin install pstack@cursor-plugins -s user

# 共有skillはapmが~/.claude/skillsへ入れるので、mise dotでは宣言できず (展開元が無いとapply全体が止まる)、
# apm updateの後にここでlinkする。一覧から外したskillが残らないよう、前回張ったlinkを消してから張り直す。
# 入っていないskill (apm管理外のrexなど) は飛ばし、入れた後にこのscriptを再実行して足す
mkdir -p "$CLAUDE_CONFIG_DIR/skills"
for link in "$CLAUDE_CONFIG_DIR"/skills/*(N@); do
    [[ $(readlink "$link") == "$HOME/.claude/skills/"* ]] && rm "$link"
done
for skill in ${(f)"$(<"$DOTPATH/config/ai-agents/claude-pstack/skills.txt")"}; do
    [[ -d "$HOME/.claude/skills/$skill" ]] || continue
    ln -s "$HOME/.claude/skills/$skill" "$CLAUDE_CONFIG_DIR/skills/$skill"
done

# Codexは、CODEX_HOMEのディレクトリが無いと起動できない
export CODEX_HOME="$HOME/.codex-pstack"
mkdir -p "$CODEX_HOME"
codex plugin marketplace add cursor/plugins
codex plugin add pstack@cursor-plugins

# MCPは、本体と同じapm.ymlのものを、apmにCLAUDE_CONFIG_DIRとCODEX_HOMEの設定へ書かせる。
# 本体の~/.apmを使うと、apm.ymlから外したMCPがpstack側に残るので、置き場を分ける。packageは入れない
APM_HOME="$HOME/.apm-pstack" apm install -g --only mcp -t claude,codex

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
