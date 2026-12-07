wrap() {
    emulate -L zsh
    setopt local_options pipefail

    local src=$1 out=$2
    [[ -z $src || -z $out ]] && { echo "Usage: wrap <source> <archive>"; return 1 }
    [[ -e $src ]] || { echo "Not found: $src"; return 1 }

    local -i total
    if [[ -d $src ]]; then
        total=$(du -sb -- "$src" | cut -f1)
    else
        total=$(stat -c %s -- "$src")
    fi

    local -a enc
    case ${out:l} in
        *.tar.gz|*.tgz)   enc=(gzip -c) ;;
        *.tar.bz2|*.tbz2) enc=(bzip2 -c) ;;
        *.tar.xz|*.txz)   enc=(xz -c) ;;
        *.tar.zst|*.tzst) enc=(zstd -c -q) ;;
        *.tar)            enc=(cat) ;;
        *.gz)             enc=(gzip -c) ;;
        *.bz2)            enc=(bzip2 -c) ;;
        *.xz)             enc=(xz -c) ;;
        *.zst)            enc=(zstd -c -q) ;;
        *.zip)
            zip -r -q -- "$out" "$src" && { echo "Created $out"; return 0 }
            return 1 ;;
        *.7z)
            7z a -y -bso0 -bsp1 -- "$out" "$src" \
                | tr '\r' '\n' \
                | grep --line-buffered -oE '[0-9]+%' \
                | sed -u 's/%//' \
                | _unwrap_render "${out:t}" $total \
                && echo "Created $out"
            return ;;
        *)
            echo "Unsupported format: $out"
            return 1 ;;
    esac

    local -a src_cmd
    if [[ -d $src ]]; then
        src_cmd=(tar -c -- "$src")
    else
        src_cmd=(cat -- "$src")
    fi

    local rc
    if (( $+commands[pv] )); then
        { "${src_cmd[@]}" 2>/dev/null \
            | pv -n -i 0.1 -s $total 2>&3 \
            | "${enc[@]}" > "$out"; } 3>&1 1>&2 \
            | _unwrap_render "${out:t}" $total
        rc=${pipestatus[1]}
    else
        "${src_cmd[@]}" | "${enc[@]}" > "$out"
        rc=$?
    fi
    (( rc == 0 )) && echo "Created $out"
    return $rc
}

compdef _files wrap
