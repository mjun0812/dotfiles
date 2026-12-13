# aliasと、コマンドの代替として使う関数。zsh-deferで最初のprompt後に読み込む。

# Directory stack
alias d='dirs -v'
for i in {1..9}; do alias "$i"="cd +$i"; done
alias l='ls -1A'  # Lists in one column, hidden files.
alias ll='ls -lh' # Lists human readable sizes.
alias la='ll -A'  # Lists human readable sizes, hidden files.

# Disable correction (setopt CORRECT).
alias cd='nocorrect cd'
alias cp='nocorrect cp'
alias gcc='nocorrect gcc'
alias grep='nocorrect grep'
alias ln='nocorrect ln'
alias mkdir='nocorrect mkdir'
alias mv='nocorrect mv'
alias rm='nocorrect rm'

# Disable globbing.
alias find='noglob find'
alias history='noglob history'
alias rsync='noglob rsync'
alias scp='noglob scp'

alias sync="~/workspace/sync.sh"
alias nvs="nvidia-smi | grep -v Xorg | grep -v gnome"

# Editors
alias emacs='emacs -nw'
alias vim='nvim'

if command -v bat >/dev/null 2>&1; then
    alias cat="bat --style=plain --paging=never"
    alias less="bat --style=plain --paging=always"
fi
if command -v eza >/dev/null 2>&1; then
    alias eza='eza --group-directories-first --time-style=long-iso --group'
    alias ls='eza'
    alias lt='eza -T'
fi

# Clipboard for macOS
alias pbc='pbcopy'
alias pbp='pbpaste'

# Disk Usage
alias df='df -kh'
alias du='du -kh'

# Visual diff
diff() {
    command diff -u "$@" | delta
    return $pipestatus[1]
}

# Claude Code
CLAUDE_COMMIT_MODEL="sonnet"
# Claude Codeは起動元のPATHをsnapshotして使い回す。mise activateが入れる実体のpathはtoolの更新で
# 消えるので、versionを都度解決するshimsを先頭に置いて起動する
alias claude='PATH="$HOME/.local/share/mise/shims:$PATH" claude --allow-dangerously-skip-permissions'
alias commit-cc='command \claude \
    --model="${CLAUDE_COMMIT_MODEL}" \
    --dangerously-skip-permissions \
    -p "/git-commit en"'
alias commit-cc-ja='command \claude \
    --model="${CLAUDE_COMMIT_MODEL}" \
    --dangerously-skip-permissions \
    -p "/git-commit ja"'
claude-headroom() (
    export ANTHROPIC_BASE_URL="http://127.0.0.1:8787"
    command \claude \
        --allow-dangerously-skip-permissions "$@"
)
claudex() (
    export ANTHROPIC_BASE_URL="http://127.0.0.1:8317"
    export ANTHROPIC_AUTH_TOKEN="$CLIPROXY_API_KEY"
    export CLAUDE_CODE_ALWAYS_ENABLE_EFFORT=1
    export CLAUDE_CODE_MAX_CONTEXT_TOKENS=900000
    export ANTHROPIC_DEFAULT_FABLE_MODEL="gpt-6-astra"
    export ANTHROPIC_DEFAULT_OPUS_MODEL="gpt-6.1-sol"
    export ANTHROPIC_DEFAULT_SONNET_MODEL="gpt-6-luna"
    export ANTHROPIC_DEFAULT_HAIKU_MODEL="gpt-6-luna"
    command \claude --allow-dangerously-skip-permissions "$@"
)
# 動作を変える設定 (CLAUDE.md、rules、skill、MCP、整形などのhook) を読まない設定ディレクトリで起動する。
# 初回は`claude-bare auth login`でログインする
claude-bare() (
    export CLAUDE_CONFIG_DIR="$HOME/.claude-bare"
    command \claude --allow-dangerously-skip-permissions "$@"
)
# claude-bareの設定に、pstack (cursor/pluginsのplugin) とそのモデル設定、claude-pstack/skills.txtに並べた共有skill、本体と同じMCPだけを足した設定ディレクトリで起動する。
# 初回は`claude-pstack auth login`でログインする
claude-pstack() (
    export CLAUDE_CONFIG_DIR="$HOME/.claude-pstack"
    command \claude --allow-dangerously-skip-permissions "$@"
)

# agentsview
# serveの前に、~/.agentsview/remotes.tomlに書いたリモートのsessionを取得する
agentsview() {
    if [[ $1 == serve ]]; then
        python3 ~/.dotfiles/script/tools/pull_agentsview_remotes.py
    fi
    command agentsview "$@"
}

# ローカルのログに、AgentsViewの同期済みセッションを加えて集計する。
alias ccusage-all='python3 ~/.dotfiles/script/tools/ccusage_all.py'

# Codex
# USE_MISE_SHIMSは、Codexがsnapshotを作るshellでzshrcにmiseのshimsを使わせる
alias codex='USE_MISE_SHIMS=1 codex'
alias codex-full='USE_MISE_SHIMS=1 command \codex \
    --yolo \
    --dangerously-bypass-hook-trust'
# headroomはapp-serverを経由しないようにする
codex-headroom() {
    USE_MISE_SHIMS=1 command \codex \
        -c model_provider=headroom \
        -c 'model_providers.headroom.name="headroom"' \
        -c 'model_providers.headroom.base_url="http://127.0.0.1:8787/v1"' \
        "$@"
}
codex-headroom-full() {
    codex-headroom --yolo --dangerously-bypass-hook-trust "$@"
}
# 動作を変える設定 (AGENTS.md、skill、MCP、整形などのhook) を読まない設定ディレクトリで起動する。
# 初回は`codex-bare login`でログインし、TUIの/hooksで通知のhookを承認する
# Codexは`CODEX_HOME`に関係なく`~/.agents/skills`を読むので、そこのskillを起動のたびに無効にする。
# 無効の指定はディレクトリでは効かず、SKILL.mdのパスごとに要る
codex-bare() (
    export CODEX_HOME="$HOME/.codex-bare"
    local -a disabled=()
    local skill
    for skill in $HOME/.agents/skills/*/SKILL.md(N); do
        disabled+=("{path=\"$skill\",enabled=false}")
    done
    # statuslineのprofile項目に名前を出すため、--profileを付ける。TUIで変えた設定は、
    # config.tomlではなく~/.codex-bare/bare.config.tomlに保存され、テンプレートより優先される。
    # loginやpluginなどのサブコマンドは--profileを受け付けないので付けない
    local -a profile=(-p bare)
    if [[ $1 == (agents|login|logout|plugin|app-server|remote-control|app|completion|update|doctor|debug|apply|a|migrate-rollouts|cloud|exec-server|features|help) ]]; then
        profile=()
    fi
    USE_MISE_SHIMS=1 command \codex $profile -c "skills.config=[${(j:,:)disabled}]" "$@"
)
# codex-bareの設定に、pstackと一部の共有skill、本体と同じMCPを足した設定ディレクトリで起動する。Codex向けの公式対応は無く、subagentは使えない。
# 初回は`codex-pstack login`でログインし、TUIの/hooksで通知のhookを承認する
# `~/.agents/skills`のskillは、claude-pstack/skills.txtに並べたものを除いて無効にする。--profileはcodex-bareと同じく付ける
codex-pstack() (
    export CODEX_HOME="$HOME/.codex-pstack"
    local -a keep=(${(f)"$(<$HOME/.dotfiles/config/ai-agents/claude-pstack/skills.txt)"})
    local -a disabled=()
    local skill
    for skill in $HOME/.agents/skills/*/SKILL.md(N); do
        ((${keep[(Ie)${skill:h:t}]})) && continue
        disabled+=("{path=\"$skill\",enabled=false}")
    done
    local -a profile=(-p pstack)
    if [[ $1 == (agents|login|logout|plugin|app-server|remote-control|app|completion|update|doctor|debug|apply|a|migrate-rollouts|cloud|exec-server|features|help) ]]; then
        profile=()
    fi
    USE_MISE_SHIMS=1 command \codex $profile -c "skills.config=[${(j:,:)disabled}]" "$@"
)
CODEX_COMMIT_MODEL="gpt-6-luna"
alias commit-codex='command \codex exec \
    --dangerously-bypass-approvals-and-sandbox \
    --dangerously-bypass-hook-trust \
    -m "${CODEX_COMMIT_MODEL}" \
    -c model_reasoning_effort=low \
    "git-commit skillを使って英語でコミットしてください。" 2>/dev/null'
alias commit-codex-ja='command \codex exec \
    --dangerously-bypass-approvals-and-sandbox \
    --dangerously-bypass-hook-trust \
    -m "${CODEX_COMMIT_MODEL}" \
    -c model_reasoning_effort=low \
    "git-commit skillを使って日本語でコミットしてください。" 2>/dev/null'

# OpenCode
# 本体のglobal指示とskillを読まず、pstackとclaude-pstack/skills.txtに並べた共有skill、本体と同じMCPだけを足した設定ディレクトリで起動する。
# OPENCODE_CONFIG_DIRは共有サーバーには反映されないので、専用のサーバー (--standalone) で動かす。認証とsessionは本体と共有する。
# `~/.agents/skills`のskillは環境変数では外せないので、skills.txtに無いものを起動のたびにpoliciesで拒否する
opencode-pstack() (
    export OPENCODE_CONFIG_DIR="$HOME/.opencode-pstack"
    # apmはOpenCodeのMCPを~/.config/opencode/opencode.jsonにしか書けないので、本体のそのファイルを追加で読ませる
    export OPENCODE_CONFIG="$HOME/.config/opencode/opencode.json"
    export OPENCODE_DISABLE_CLAUDE_CODE=1
    local -a keep=(${(f)"$(<$HOME/.dotfiles/config/ai-agents/claude-pstack/skills.txt)"})
    local -a denied=()
    local skill
    for skill in $HOME/.agents/skills/*/SKILL.md(N); do
        ((${keep[(Ie)${skill:h:t}]})) && continue
        denied+=("{\"action\":\"skill.use\",\"resource\":\"${skill:h:t}\",\"effect\":\"deny\"}")
    done
    export OPENCODE_CONFIG_CONTENT="{\"policies\":[${(j:,:)denied}]}"
    command \opencode --standalone "$@"
)

# Antigravity-cli (agy)
alias agy-full='command \agy --dangerously-skip-permissions'
AGY_COMMMIT_MODEL="gemini-3.8-flash-medium"
alias commit-agy='command \agy \
    --dangerously-skip-permissions \
    --model="${AGY_COMMMIT_MODEL}" \
    -p "cd $(pwd) && git-commit skillを使って英語でコミットしてください。"'
alias commit-agy-ja='command \agy \
    --dangerously-skip-permissions \
    --model="${AGY_COMMMIT_MODEL}" \
    -p "cd $(pwd) && git-commit skillを使って日本語でコミットしてください。"'
alias commit-gemini='commit-agy'
alias commit-gemini-ja='commit-agy-ja'
