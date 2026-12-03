#!/usr/bin/env zsh
# pstack (cursor/pluginsのplugin) を、claude-pstack・codex-pstack関数が使う設定ディレクトリへ入れて有効にし、
# config/ai-agents/claude-pstack/skills.txtに並べた共有skillをclaude-pstackへlinkする。
# どのコマンドも入れ済みの状態で繰り返して成功するので、入っているかを判定せずに毎回実行する。
# 入れた版のまま使い、更新はしない (更新の手順はdoc/ai-agents.md)。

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
