source <(fzf --zsh)

ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=8"
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh

[ -f "$HOME/.ghcup/env" ] && . "$HOME/.ghcup/env" 