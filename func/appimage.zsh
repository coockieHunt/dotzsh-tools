appimage() {
    emulate -L zsh

    local answer='' usage="Usage: appimage [-s|--setup | -r|--run] <file.AppImage>"
    case ${1-} in
        -h|--help)
            if (( $# == 1 )); then
                print -r -- "$usage"
                return 0
            fi
            print -ru2 -- "$usage"
            return 2
            ;;
        -s|--setup) answer=2; shift ;;
        -r|--run|-l|--launch) answer=1; shift ;;
        --) shift ;;
        -*) print -ru2 -- "appimage: unknown option: $1"; return 2 ;;
    esac

    if (( $# != 1 )); then
        print -ru2 -- "$usage"
        return 2
    fi

    local file=${1:A}
    [[ -f $file && -r $file && ${file:l} == *.appimage ]] || {
        print -ru2 -- "appimage: expected a readable .AppImage file: $1"
        return 1
    }

    if [[ -z $answer ]]; then
        print -r -- "AppImage: $file"
        print -- "1) Launch once"
        print -- "2) Create an application menu shortcut (keeps the file in place)"
        print -- "q) Cancel"
        print -n -- "Choice [1/2/q]: "
        read -r answer || { print -u2 -- "appimage: could not read choice"; return 1 }

        case $answer in
            q|Q) print -- "Cancelled."; return 0 ;;
            1|2) ;;
            *) print -ru2 -- "appimage: invalid choice: $answer"; return 1 ;;
        esac
    fi

    local name=${file:t}
    name=${name[1,-10]}
    local applications desktop id escaped_name escaped_exec tmp
    if [[ $answer == 2 ]]; then
        [[ -n $name ]] || {
            print -u2 -- "appimage: the filename must include an application name"
            return 1
        }
        [[ $file != *'='* && $file != *'%'* && $file != *[$'\1'-$'\37'$'\177']* ]] || {
            print -u2 -- "appimage: the path contains characters unsupported by desktop shortcuts"
            return 1
        }
        applications=${XDG_DATA_HOME:-$HOME/.local/share}/applications
        [[ $applications == /* ]] || {
            print -u2 -- "appimage: XDG_DATA_HOME must be an absolute path"
            return 1
        }
        id=${name//[^a-zA-Z0-9._-]/_}
        desktop="$applications/appimage-$id.desktop"
        [[ ! -e $desktop && ! -L $desktop ]] || {
            print -ru2 -- "appimage: shortcut already exists: $desktop"
            return 1
        }
    fi

    if [[ ! -x $file ]]; then
        print -r -- "Adding execute permission: $file"
        chmod u+x -- "$file" || return 1
    fi

    if [[ $answer == 1 ]]; then
        "$file"
        return $?
    fi

    mkdir -p -- "$applications" || return 1
    escaped_name=${name//\\/\\\\}
    escaped_exec=${file//\\/\\\\\\\\}
    escaped_exec=${escaped_exec//\"/\\\\\"}
    escaped_exec=${escaped_exec//\$/\\\\\$}
    escaped_exec=${escaped_exec//\`/\\\\\`}

    tmp=$(mktemp "$applications/.appimage-XXXXXXXX") || return 1
    if ! {
        print -rl -- '[Desktop Entry]' 'Type=Application' \
            "Name=$escaped_name" "Exec=\"$escaped_exec\"" \
            'Icon=application-x-executable' 'Terminal=false'
    } > "$tmp"; then
        print -u2 -- "appimage: could not write shortcut"
        rm -f -- "$tmp"
        return 1
    fi
    if ! ln -- "$tmp" "$desktop"; then
        print -ru2 -- "appimage: could not create shortcut: $desktop"
        rm -f -- "$tmp"
        return 1
    fi
    rm -f -- "$tmp" || return 1
    print -r -- "Shortcut created: $desktop"
}
