#!/usr/bin/env zsh

typeset -gA BANNER_COLOR
BANNER_COLOR=(
    art    36
    border 90
    label  33
    value  37
    sep    90
    warn   33
)

typeset -g BANNER_FIGLET_FONT="slant"

typeset -g BANNER_BORDER=1

typeset -g BANNER_BORDER_CHAR="─"
typeset -gi BANNER_BORDER_WIDTH=57

typeset -gA BANNER_DEFAULT_FIELDS=()

_banner_render_kv() {
    local key=$1 val=$2 plain=${3:-0}
    local c_start="" c_sep="" c_val="" c_end=""

    if (( ! plain )); then
        c_start=$'\e['"1;${BANNER_COLOR[label]}m"
        c_sep=$'\e['"${BANNER_COLOR[sep]}m"
        c_val=$'\e['"${BANNER_COLOR[value]}m"
        c_end=$'\e[0m'
    fi

    printf '  %s%s%s %s:%s %s%s%s\n' \
        "$c_start" "$key" "$c_end" \
        "$c_sep" "$c_end" \
        "$c_val" "$val" "$c_end"
}

_banner_render_raw() {
    local raw=$1 plain=${2:-0}
    local c_val="" c_end=""

    if (( ! plain )); then
        c_val=$'\e['"${BANNER_COLOR[value]}m"
        c_end=$'\e[0m'
    fi

    printf '  %s%s%s\n' "$c_val" "$raw" "$c_end"
}

_banner_render_border() {
    local plain=${1:-0}
    local pad_char=${BANNER_BORDER_CHAR:-─}
    local -i width=${BANNER_BORDER_WIDTH:-57}
    local c_start="" c_end=""

    if (( width <= 0 )); then
        width=${COLUMNS:-80}
    fi

    if (( ! plain )); then
        c_start=$'\e['"${BANNER_COLOR[border]}m"
        c_end=$'\e[0m'
    fi

    local spaces=${(l:width:: :)}
    local line=${spaces// /$pad_char}
    printf '%s%s%s\n' "$c_start" "$line" "$c_end"
}

banner() {
    emulate -L zsh
    setopt local_options err_return

    local art_file=""
    local text_art=""
    local font=$BANNER_FIGLET_FONT
    local -i show_border=${BANNER_BORDER:-1}
    local -i plain=0
    local -i has_top=0 has_bottom=0
    local entry key val
    local -a order raw_lines
    local -A fields
    local esc=$'\e[' reset=$'\e[0m'

    for key val in "${(@kv)BANNER_DEFAULT_FIELDS}"; do
        fields[$key]=$val
        order+=("$key")
    done

    while (( $# > 0 )); do
        case "$1" in
            -f|--file)
                [[ -n ${2-} ]] || { print -u2 -- "Option $1 requires a file path."; return 2; }
                art_file=$2
                shift 2
                ;;
            -t|--text)
                [[ -n ${2-} ]] || { print -u2 -- "Option $1 requires a text string."; return 2; }
                text_art=$2
                shift 2
                ;;
            --font)
                [[ -n ${2-} ]] || { print -u2 -- "Option $1 requires a figlet font name."; return 2; }
                font=$2
                shift 2
                ;;
            --border)
                show_border=1
                shift
                ;;
            --no-border)
                show_border=0
                shift
                ;;
            -p|--plain)
                plain=1
                shift
                ;;
            -l|--line)
                [[ -n ${2-} ]] || { print -u2 -- "Option $1 requires a line string."; return 2; }
                entry=$2
                if [[ "$entry" == *:* ]]; then
                    key=${entry%%:*}
                    val=${entry#*:}
                    key=${key## }
                    key=${key%% }
                    val=${val## }

                    if (( ! ${+fields[$key]} )); then
                        order+=("$key")
                    fi
                    fields[$key]=$val
                else
                    raw_lines+=("$entry")
                fi
                shift 2
                ;;
            -h|--help)
                cat <<'EOF'
Usage: banner [-f file.txt | -t text [--font name]] [--border | --no-border] [-p|--plain] [-l "key : value"]

Options:
  -f, --file <path>      File containing the ASCII art to display at the top
  -t, --text <text>      Generate a text banner (uses figlet if installed, otherwise a simple box)
  --font <name>          Figlet font/theme to use with -t (default: slant)
  --border               Show separator border between top art and bottom lines
  --no-border            Hide separator border
  -p, --plain            Disable ANSI color escape codes
  -l, --line <line>      Set or override a "key : value" field, or append a plain line (repeatable)
  -h, --help             Show this help message
EOF
                return 0
                ;;
            *)
                print -u2 -- "Unknown option: $1"
                return 2
                ;;
        esac
    done

    (( ${#order} > 0 || ${#raw_lines} > 0 )) && has_bottom=1

    if [[ -z "$art_file" && -z "$text_art" ]] && (( ! has_bottom )); then
        return 0
    fi

    local art_start="" art_end="" warn_start="" warn_end=""
    if (( ! plain )); then
        art_start="${esc}1;${BANNER_COLOR[art]}m"
        art_end="$reset"
        warn_start="${esc}${BANNER_COLOR[warn]}m"
        warn_end="$reset"
    fi

    print -- ""

    if [[ -n "$art_file" ]]; then
        if [[ ! -r "$art_file" ]]; then
            print -u2 -- "File not found or unreadable: $art_file"
            return 1
        fi
        printf '%s%s%s\n' "$art_start" "$(<"$art_file")" "$art_end"
        has_top=1
    elif [[ -n "$text_art" ]]; then
        if command -v figlet >/dev/null 2>&1; then
            local rendered
            if ! rendered=$(figlet -f "$font" -- "$text_art" 2>/dev/null); then
                print -u2 -- "${warn_start}Warning: figlet font '$font' not found, using default font.${warn_end}"
                rendered=$(figlet -- "$text_art")
            fi
            printf '%s%s%s\n' "$art_start" "$rendered" "$art_end"
        else
            print -u2 -- "${warn_start}Warning: figlet is not installed, falling back to plain box.${warn_end}"
            local spaces=${(l:${#text_art}+4:: :)}
            local border=${spaces// /─}
            printf '%s┌%s┐\n│  %s  │\n└%s┘%s\n' \
                "$art_start" "$border" "$text_art" "$border" "$art_end"
        fi
        has_top=1
    fi

    if (( show_border && has_top && has_bottom )); then
        _banner_render_border "$plain"
    fi

    for key in "${order[@]}"; do
        _banner_render_kv "$key" "${fields[$key]}" "$plain"
    done

    for entry in "${raw_lines[@]}"; do
        _banner_render_raw "$entry" "$plain"
    done

    print -- ""
}

banner_prepend() {
    emulate -L zsh
    setopt local_options err_return

    if (( $# < 2 )); then
        print -u2 -- "Usage: banner_prepend <target_file> [banner options...]"
        return 2
    fi

    local target=$1
    shift

    if [[ ! -e "$target" ]]; then
        print -u2 -- "File not found: $target"
        return 1
    fi

    local tmp_file
    tmp_file=$(command mktemp) || {
        print -u2 -- "Could not create a temporary file."
        return 1
    }

    if ! banner "$@" > "$tmp_file"; then
        command rm -f -- "$tmp_file"
        return 1
    fi

    cat -- "$target" >> "$tmp_file"
    command mv -f -- "$tmp_file" "$target"
}