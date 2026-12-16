# Terminal look: gauges for the prompt, and a DNA that turns when a terminal opens.
_adn_dir=$HOME/.config/terminal-adn
source "$_adn_dir/gadgets.bash"

_adn_size() { # the DNA and the details need 84 columns and 27 lines
  local h w; read -r h w < <(stty size 2>/dev/null); (( ${h:-0} >= 27 && ${w:-0} >= 84 ))
}
_adn_infos() {
  local r l
  for ((r = 0; r < rows; r++)); do
    l=; (( r >= 2 )) && l=${infos[r - 2]:-}; printf '\e[44G%s\n' "$l"
  done
}
# The DNA turns until a key is pressed, which then goes to the prompt as usual.
adn() {
  local f infos i=0 n rows=22 go=1 resized=0
  [[ -t 0 && -t 1 ]] && _adn_size && [[ -r $_adn_dir/adn.txt ]] || return 0
  mapfile -d $'\x1e' -t f <"$_adn_dir/adn.txt"; n=${#f[@]}
  mapfile -t infos < <(fastfetch -c "$_adn_dir/infos.jsonc" --pipe false 2>/dev/null)
  _adn_tty=$(stty -g); stty -icanon -echo min 1; trap 'go=0' INT; trap 'resized=1' WINCH
  printf '\e[?25l'; _adn_infos
  while (( go )); do
    if (( resized )); then
      resized=0; printf '\e[H\e[2J'; _adn_size || break; _adn_infos
    fi
    printf %s $'\e[?2026h\e['$rows$'A\r '"${f[i++ % n]//$'\n'/$'\n '}"$'\n\e[?2026l'
    read -rt 0.045 <> <(:)
    read -t 0 && break
  done
  trap - INT WINCH; printf '\e[?25h'
  # The keys stay hidden until the prompt is drawn, or they would show twice.
  PROMPT_COMMAND+=(_adn_fin); unset STARSHIP_START_TIME
}
_adn_fin() {
  local k; stty "$_adn_tty"; unset _adn_tty
  for k in "${!PROMPT_COMMAND[@]}"; do [[ ${PROMPT_COMMAND[k]} != _adn_fin ]] || unset "PROMPT_COMMAND[k]"; done
}

# Once per terminal: not in a shell started from it, nor in tmux or an editor.
if [[ -t 0 && -t 1 && -z ${TMUX:-}${NVIM:-}${SSH_TTY:-} && ${TERM_PROGRAM:-} != vscode && ${TERM:-} != @(linux|dumb) ]]; then
  _adn_ici=$(tty)
  if [[ ${ADN_TTY:-} != "$_adn_ici" ]]; then export ADN_TTY=$_adn_ici; adn; fi
  unset _adn_ici
fi
