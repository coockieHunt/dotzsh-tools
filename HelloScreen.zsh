zmodload zsh/zselect 2>/dev/null

hello_screen() {
    [[ -o interactive ]] || return
    [[ -z "$HELLO_SHOWN" ]] || return
    export HELLO_SHOWN=1

    local duration=500
    local gap_logo=3
    local reset=$'\e[0m'

    local c_white=$'\e[37m'
    local c_label=$'\e[37m'
    local c_line=$'\e[37m'
    local c_icon=$'\e[37m'
    local c_accent=$'\e[1;36m'
    local c_logo=$'\e[36m'

    local cols=$(tput cols) rows=$(tput lines)
    local init_size="${cols}x${rows}"

    local -a big=(
        "  ######"
        "#######"
        "####"
        "####   ####"
        "####    #####"
        "####      #####"
        "####      #####"
        "####   ######         ###"
        "####   ###   ####### ####"
        "####          #####  ####"
        " #######   ##############"
        "   ######  ##############"
    )

    local -a small=(
        " ######"
        "###      ##"
        "###       ##"
        "###        ##"
        "###         ##"
        "###        ##"
        " ###     ##"
        "  #####"
    )

    local -a art=()
    if   (( cols >= 70 && rows >= 30 )); then art=("${big[@]}")
    elif (( cols >= 44 && rows >= 20 )); then art=("${small[@]}")
    fi

    local hour=$(date +%H) greet
    if   (( 10#$hour < 5  )); then greet="Good night"
    elif (( 10#$hour < 12 )); then greet="Good morning"
    elif (( 10#$hour < 18 )); then greet="Good afternoon"
    else                           greet="Good evening"
    fi
    local greet_text="${greet}, ${USER}"

    local -a info=(
        $'\uf073|Date|'"$(date '+%A %d %B %Y')"
        $'\uf017|Heure|'"$(date '+%H:%M')"
        $'\uf108|Host|'"${HOST%%.*}"
        $'\uf120|Zsh|'"${ZSH_VERSION}"
        $'\uf0e4|Uptime|'"$(uptime -p | sed 's/^up //')"
    )

    local labw=0 valw=0 line icon rest label value
    for line in "${info[@]}"; do
        rest=${line#*|}
        label=${rest%%|*}; rest=${rest#*|}
        value=$rest
        (( ${#label} > labw )) && labw=${#label}
        (( ${#value} > valw )) && valw=${#value}
    done
    local labcol=$(( labw + 3 ))
    local tabw=$(( 1 + 2 + labcol + valw ))
    (( tabw < ${#greet_text} )) && tabw=${#greet_text}

    local artw=0
    for line in "${art[@]}"; do
        (( ${#line} > artw )) && artw=${#line}
    done

    local base=$(( 4 + ${#info} ))
    local need=$base
    (( ${#art} > 0 )) && need=$(( base + ${#art} + gap_logo ))
    if (( need > rows )); then art=(); artw=0; fi

    local artlines=${#art}
    local total=$base
    (( artlines > 0 )) && total=$(( base + artlines + gap_logo ))
    local top=$(( (rows - total) / 2 ))
    (( top < 0 )) && top=0

    local pad_tab=$(( (cols - tabw) / 2 ));              (( pad_tab < 0 )) && pad_tab=0
    local pad_art=$(( (cols - artw) / 2 ));              (( pad_art < 0 )) && pad_art=0
    local pad_greet=$(( (cols - ${#greet_text}) / 2 ));  (( pad_greet < 0 )) && pad_greet=0

    local saved_tty
    saved_tty=$(stty -g 2>/dev/null)

    stty -echo -icanon min 1 time 0 2>/dev/null

    printf '\e[?25l'
    clear

    local i
    for (( i = 0; i < top; i++ )); do print; done

    if (( artlines > 0 )); then
        for line in "${art[@]}"; do
            printf '%*s%s%s%s\n' $pad_art '' "$c_logo" "$line" "$reset"
        done
        for (( i = 0; i < gap_logo; i++ )); do print; done
    fi

    printf '%*s%s%s%s\n\n' $pad_greet '' "$c_white" "$greet_text" "$reset"

    local sep=${(l:tabw::─:)}
    printf '%*s%s%s%s\n\n' $pad_tab '' "$c_line" "$sep" "$reset"

    for line in "${info[@]}"; do
        icon=${line%%|*};  rest=${line#*|}
        label=${rest%%|*}; value=${rest#*|}
        printf '%*s%s%s%s  %s%-*s%s%s%s%s\n' \
            $pad_tab '' \
            "$c_icon" "$icon" "$reset" \
            "$c_label" $labcol "$label" "$reset" \
            "$c_accent" "$value" "$reset"
    done

    local waited=0 step=5
    while (( waited < duration )); do
        if (( $+builtins[zselect] )); then
            zselect -t $step -r 0 >/dev/null 2>&1
            (( $? == 0 )) && break
        else
            sleep 0.05
        fi
        [[ "$(tput cols)x$(tput lines)" != "$init_size" ]] && break
        (( waited += step ))
    done

    clear
    printf '\e[?25h'
    [[ -n "$saved_tty" ]] && stty "$saved_tty" 2>/dev/null
}
hello_screen
