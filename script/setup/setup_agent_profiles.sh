#!/usr/bin/env zsh
set -euo pipefail

# Claudeは~/.agents/skillsを自動探索しない。表示用modは残し、共有skillのリンクだけを更新する。
for profile in bare pstack; do
    export CLAUDE_CONFIG_DIR="$HOME/.claude-$profile"
    export CODEX_HOME="$HOME/.codex-$profile"
    mkdir -p "$CLAUDE_CONFIG_DIR/skills" "$CODEX_HOME"
    for link in "$CLAUDE_CONFIG_DIR"/skills/*(N@); do
        case $(readlink "$link") in
        "$HOME/.claude/skills/"* | "$HOME/.agents/skills/"*) unlink "$link" ;;
        esac
    done
    for skill in "$HOME"/.agents/skills/*/SKILL.md(N); do
        ln -s "${skill:h}" "$CLAUDE_CONFIG_DIR/skills/${skill:h:t}"
    done
    APM_HOME="$HOME/.apm-$profile" apm install -g --only mcp -t claude,codex
done
