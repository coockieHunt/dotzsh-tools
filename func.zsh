source ~/.config/zsh/func/unwrap.zsh
source ~/.config/zsh/func/wrap.zsh
source ~/.config/zsh/func/functions.zsh
source ~/.config/zsh/func/clean.zsh
source ~/.config/zsh/func/baner.zsh
source ~/.config/zsh/func/shot.zsh

# Change directory using yazi and update cwd if necessary
y() {
    local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
    yazi "$@" --cwd-file="$tmp"
    if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
        builtin cd -- "$cwd"
    fi
    rm -f -- "$tmp"
}

# Open Thunar file manager in the specified directory
th() {
    thunar "${1:-.}" >/dev/null 2>&1 &!
}


# Open the specified directory in the default file manager
open() {
    xdg-open "${1:-.}" >/dev/null 2>&1 &!
}
