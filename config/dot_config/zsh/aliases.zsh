for cmd in cd cp gcc grep ln mkdir mv rm; do alias "$cmd=nocorrect $cmd"; done
for cmd in find history rsync scp; do alias "$cmd=noglob $cmd"; done
for cmd in {1..9}; do alias "$cmd=cd +$cmd"; done
unset cmd

alias d='dirs -v'
alias l='ls -1A'
alias ll='ls -lh'
alias la='ll -A'
alias df='df -kh'
alias du='du -kh'
alias pbc='pbcopy'
alias pbp='pbpaste'
alias emacs='emacs -nw'
alias vim='nvim'
alias sync='~/workspace/sync.sh'
alias nvs='nvidia-smi | grep -v Xorg | grep -v gnome'

if command -v bat >/dev/null 2>&1; then
    alias cat="bat --style=plain --paging=never"
    alias less="bat --style=plain --paging=always"
fi
if command -v eza >/dev/null 2>&1; then
    alias eza='eza --group-directories-first --time-style=long-iso --group'
    alias ls='eza'
    alias lt='eza -T'
fi

diff() {
    command diff -u "$@" | delta
    return $pipestatus[1]
}

agentsview() {
    [[ $1 == serve ]] && python3 ~/.dotfiles/script/tools/pull_agentsview_remotes.py
    command agentsview "$@"
}
alias ccusage-all='python3 ~/.dotfiles/script/tools/ccusage_all.py'
