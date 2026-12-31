# Kitty night mode (Ctrl+B)
kitty-night-mode() {
  local night_bg='#000000'
  local -a night_colors=(
    'foreground=#c9c5bc'           "background=$night_bg"
    'cursor=#c9c5bc'               "cursor_text_color=$night_bg"
    'selection_background=#3a3a3a' 'selection_foreground=#e6e2d9'
    'url_color=#a9b4bc'
    'color0=#3a3a3a' 'color8=#6c6c6c'
    'color1=#c98b8b' 'color9=#d9a0a0'
    'color2=#a3ad9a' 'color10=#b6c0ad'
    'color3=#c2b59b' 'color11=#d3c7ad'
    'color4=#97a4ae' 'color12=#aab7c1'
    'color5=#ada0ac' 'color13=#c0b3bf'
    'color6=#97aaa7' 'color14=#aabdba'
    'color7=#c9c5bc' 'color15=#e6e2d9'
  )

  if kitten @ get-colors | grep -qi "^background[[:space:]]*$night_bg"; then
    kitten @ set-colors --all --configured ~/.config/kitty/colors.conf
    kitten @ set-background-opacity --all 0.9
  else
    kitten @ set-colors --all $night_colors
    kitten @ set-background-opacity --all 1.0
  fi
}
zle -N kitty-night-mode
bindkey '^B' kitty-night-mode
