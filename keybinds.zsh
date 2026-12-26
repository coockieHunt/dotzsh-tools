autoload -U edit-command-line
zle -N edit-command-line
bindkey '^E' edit-command-line

bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down
bindkey '^[[C' forward-char
bindkey '^[OC' forward-char

bindkey '^L' clear-screen