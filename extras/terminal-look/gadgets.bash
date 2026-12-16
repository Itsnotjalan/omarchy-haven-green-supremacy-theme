# Gauges for the prompt, read straight from the kernel: no program is started.
_hud_bar() { # variable, percent, cells, full, empty
  local n=$(( ($2 * $3 + 50) / 100 )) i s=
  for ((i = 0; i < $3; i++)); do (( i < n )) && s+=$4 || s+=$5; done
  printf -v "$1" %s "$s"
}
_hud_wave=(0 0 0 0 0 0 0 0) _hud_total=0 _hud_idle=0
_hud() {
  local rc=$? k v _ total=0 free=0 a b c d e f g h t i pct=0 s= bars=(▁ ▂ ▃ ▄ ▅ ▆ ▇ █)
  while read -r k v _; do
    case $k in MemTotal:) total=$v ;; MemAvailable:) free=$v; break ;; esac
  done </proc/meminfo
  local mem=$(( total ? 100 * (total - free) / total : 0 ))
  read -r _ a b c d e f g h _ </proc/stat
  t=$((a + b + c + d + e + f + g + h)) i=$((d + e))
  (( _hud_total && t > _hud_total )) && pct=$(( 100 - 100 * (i - _hud_idle) / (t - _hud_total) ))
  _hud_total=$t _hud_idle=$i
  _hud_wave=("${_hud_wave[@]:1}" "$pct")
  # Steps close together at the bottom, as a desktop is mostly idle.
  for v in "${_hud_wave[@]}"; do
    i=0; for t in 4 8 14 24 38 56 78; do (( v >= t )) && (( ++i )); done
    s+=${bars[i]}
  done
  export HUD_WAVE=$s HUD_WAVE4=${s:4} HUD_CPU="$pct%" HUD_MEM="$mem%"
  _hud_bar HUD_MEMBAR $mem 8 ▰ ▱; _hud_bar HUD_MEMTXT $mem 8 '#' '-'; _hud_bar HUD_CPUBAR $pct 8 ▰ ▱
  export HUD_MEMBAR HUD_MEMTXT HUD_CPUBAR
  local bat= state= p
  for p in /sys/class/power_supply/BAT*; do
    [[ -r $p/capacity ]] && { read -r bat <"$p/capacity"; read -r state <"$p/status"; break; }
  done
  bat=${HUD_DEMO_BAT:-$bat}; unset HUD_LOW HUD_LOWTXT HUD_BAT HUD_BATBAR
  if [[ -n $bat ]]; then
    export HUD_BAT="$bat%"; _hud_bar HUD_BATBAR "$bat" 8 ▰ ▱; export HUD_BATBAR
    [[ $state == Charging ]] && HUD_BAT+=" ⚡"
    if (( bat <= 20 )) && [[ $state != Charging || -n ${HUD_DEMO_BAT:-} ]]; then export HUD_LOW="$bat%" HUD_LOWTXT="$bat%"; fi
  fi
  local q= ; unset HUD_NET
  while read -r k _ q _; do [[ $k == *: && $k != *'|'* && $q == [0-9]* ]] && { q=${q%.}; _hud_bar HUD_NET $(( q > 70 ? 100 : q * 100 / 70 )) 8 ▰ ▱; HUD_NET+=" $(( q > 70 ? 100 : q * 100 / 70 ))%"; export HUD_NET; break; }; done </proc/net/wireless
  return $rc
}
starship_precmd_user_func=_hud
