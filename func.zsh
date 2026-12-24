source ~/.config/zsh/func/unwrap.zsh
source ~/.config/zsh/func/wrap.zsh
source ~/.config/zsh/func/functions.zsh
source ~/.config/zsh/func/clean.zsh
source ~/.config/zsh/func/baner.zsh
source ~/.config/zsh/func/shot.zsh

function y() {
    local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
    yazi "$@" --cwd-file="$tmp"
    if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
        builtin cd -- "$cwd"
    fi
    rm -f -- "$tmp"
}

th() {
    thunar "${1:-.}" >/dev/null 2>&1 &!
}