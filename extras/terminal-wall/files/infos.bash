# The details tile: the turning DNA of the terminal, started again if a key stops it.
source ~/.config/terminal-adn/terminal.bash 2>/dev/null
PROMPT_COMMAND=()
_adn_size() { (( $(tput lines) >= 23 && $(tput cols) >= 84 )); } # no prompt below it here
while :; do
  printf '\e[H\e[2J'
  if declare -F adn >/dev/null && _adn_size; then adn; _adn_fin 2>/dev/null; read -rsn1 -t 1
  else fastfetch -c ~/.config/terminal-adn/infos.jsonc; printf '\e[?25l'; sleep 600; fi
done
