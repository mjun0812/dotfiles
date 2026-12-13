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
