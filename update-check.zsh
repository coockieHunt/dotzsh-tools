_dotzsh_check_update() {
    emulate -L zsh
    [[ -o interactive && -t 0 && -t 1 ]] || return

    local repo=${${(%):-%x}:A:h}
    local branch remote behind answer

    branch=$(command git -C "$repo" symbolic-ref --quiet --short HEAD) || {
        print -u2 "dotzsh: cannot check updates without a current branch."
        return 1
    }
    remote=$(command git -C "$repo" config --get "branch.$branch.remote") || {
        print -u2 "dotzsh: no upstream remote configured for $branch."
        return 1
    }

    if ! GIT_TERMINAL_PROMPT=0 command timeout 5s git -C "$repo" fetch \
        --quiet --no-tags --no-recurse-submodules -- "$remote" 2>/dev/null; then
        print -u2 "dotzsh: update check failed; run git -C '$repo' fetch to diagnose."
        return 1
    fi

    behind=$(command git -C "$repo" rev-list --count 'HEAD..@{upstream}') || {
        print -u2 "dotzsh: cannot compare the current branch with its upstream."
        return 1
    }
    (( behind > 0 )) || return

    if ! command git -C "$repo" merge-base --is-ancestor HEAD '@{upstream}'; then
        print -u2 "dotzsh: upstream has updates, but the branches have diverged; update manually."
        return 1
    fi

    read -r "answer?dotzsh: an update is available. Install it? [y/N] " || return 1
    case $answer in
        [yYoO])
            if command git -C "$repo" merge --ff-only '@{upstream}'; then
                print "dotzsh: updated. Restart the shell to load the changes."
            else
                print -u2 "dotzsh: update failed; resolve the Git error above and try again."
                return 1
            fi
            ;;
    esac
}

_dotzsh_check_update
unfunction _dotzsh_check_update
