#!/usr/bin/env bash

# Claurora — a compact, luminous status line for Claude Code.
# Bash 3.2+ and jq. Git is optional.

set -uo pipefail

command -v jq >/dev/null 2>&1 || exit 0

payload=$(cat)
us=$'\x1f'
parsed=$(jq -r '[
  (.workspace.current_dir // .cwd // ""),
  (.model.display_name // ""),
  (.effort.level // ""),
  (.rate_limits.five_hour.used_percentage // ""),
  (.rate_limits.five_hour.resets_at // ""),
  (.rate_limits.seven_day.used_percentage // ""),
  (.rate_limits.seven_day.resets_at // ""),
  (.context_window.used_percentage // ""),
  (.context_window.total_input_tokens // ""),
  (.context_window.context_window_size // ""),
  ((.cost.total_cost_usd // 0) * 100 | round),
  (.cost.total_lines_added // 0),
  (.cost.total_lines_removed // 0),
  (.workspace.git_worktree // .worktree.name // ""),
  (.session_name // ""),
  (.agent.name // "")
] | map(tostring | gsub("[\u0000-\u001f\u007f]"; "")) | join("\u001f")' \
  <<<"$payload" 2>/dev/null) || exit 0

IFS=$us read -r cwd model effort five_used five_reset seven_used seven_reset \
  context_used context_tokens context_max cost_cents added removed worktree session agent \
  <<<"$parsed"

warn=${CLAURORA_WARN:-50}
high=${CLAURORA_HIGH:-75}
critical=${CLAURORA_CRITICAL:-90}
density=${CLAURORA_DENSITY:-full}
now=${CLAURORA_NOW:-${EPOCHSECONDS:-}}
[[ $now =~ ^[0-9]+$ ]] || now=$(date +%s)

valid_percent() { [[ $1 =~ ^[0-9]+$ ]] && (( $1 >= 0 && $1 <= 100 )); }
valid_percent "$warn" || warn=50
valid_percent "$high" || high=75
valid_percent "$critical" || critical=90
(( warn <= high && high <= critical )) || { warn=50; high=75; critical=90; }

if [[ -n ${NO_COLOR:-} || ${TERM:-} == dumb ]]; then
  reset=''; dim=''; cyan=''; violet=''; green=''; yellow=''; orange=''; red=''
else
  esc=$'\033['
  reset="${esc}0m"; dim="${esc}38;5;244m"; cyan="${esc}38;5;81m"
  violet="${esc}38;5;141m"; green="${esc}38;5;114m"; yellow="${esc}38;5;221m"
  orange="${esc}38;5;208m"; red="${esc}38;5;203m"
fi

if [[ ${CLAURORA_ASCII:-0} == 1 ]]; then
  diamond='*'; dirty='+'; bolt='*'; cycle='~'; full='#'; empty='-'; left='['; right=']'
  separator='|'; worktree_icon='wt:'; agent_icon='@'
else
  diamond='◆'; dirty='●'; bolt='⚡'; cycle='↻'; full='▰'; empty='▱'; left=''; right=''
  separator='│'; worktree_icon='⑂'; agent_icon='@'
fi

out=''
add_segment() {
  if [[ -z $out ]]; then out=$1; else out+="  ${dim}${separator}${reset}  $1"; fi
}

to_int() {
  if [[ $1 =~ ^[0-9]+([.][0-9]+)?$ ]]; then number=${1%%.*}; else number=''; fi
}

tone_for() {
  if (( $1 >= critical )); then tone=$red
  elif (( $1 >= high )); then tone=$orange
  elif (( $1 >= warn )); then tone=$yellow
  else tone=$green
  fi
}

format_tokens() {
  if (( $1 >= 1000000 )); then formatted="$(( $1 / 1000000 )).$(( ($1 % 1000000) / 100000 ))M"
  elif (( $1 >= 1000 )); then formatted="$(( ($1 + 500) / 1000 ))k"
  else formatted=$1
  fi
}

countdown() {
  countdown_text=''
  to_int "$1"; [[ -n $number ]] || return
  local remaining=$(( number - now )) minutes hours days
  if (( remaining <= 0 )); then countdown_text='now'; return; fi
  minutes=$(( remaining / 60 )); hours=$(( minutes / 60 )); days=$(( hours / 24 ))
  hours=$(( hours % 24 )); minutes=$(( minutes % 60 ))
  if (( days > 0 )); then countdown_text="${days}d${hours}h"
  elif (( hours > 0 )); then countdown_text="${hours}h${minutes}m"
  else countdown_text="${minutes}m"
  fi
}

progress_bar() {
  local value=$1 width=${2:-5} filled i
  filled=$(( value * width / 100 )); bar=''
  for (( i=0; i<width; i++ )); do
    if (( i < filled )); then bar+="$full"; else bar+="$empty"; fi
  done
}

add_rate() {
  local label=$1 raw=$2 reset_at=$3 value
  to_int "$raw"; [[ -n $number ]] || return
  value=$number; tone_for "$value"; progress_bar "$value"
  segment="${dim}${label} ${left}${tone}${bar}${dim}${right}${reset} ${tone}${value}%${reset}"
  if [[ $density != compact ]]; then
    countdown "$reset_at"
    [[ -n $countdown_text ]] && segment+=" ${dim}${cycle}${countdown_text}${reset}"
  fi
  add_segment "$segment"
}

dir=${cwd%/}; dir=${dir##*/}; [[ -n $dir ]] || dir='~'
project="${cyan}${diamond} ${dir}${reset}"

branch=''; git_dirty=0; oid=''
if [[ -n $cwd ]] && command -v git >/dev/null 2>&1; then
  while IFS= read -r line; do
    case $line in
      '# branch.head '*) branch=${line#'# branch.head '} ;;
      '# branch.oid '*) oid=${line#'# branch.oid '} ;;
      '# '*) ;;
      ?*) git_dirty=1 ;;
    esac
  done < <(git -C "$cwd" status --porcelain=v2 --branch --untracked-files=no 2>/dev/null)
fi
if [[ $branch == '(detached)' ]]; then branch=${oid:0:7}; fi
if [[ -n $branch ]]; then
  project+=" ${dim}${branch}${reset}"
  (( git_dirty )) && project+=" ${orange}${dirty}${reset}"
fi
[[ -n $worktree ]] && project+=" ${violet}${worktree_icon}${worktree}${reset}"
add_segment "$project"

if [[ -n $model ]]; then
  segment="${violet}${model}${reset}"
  [[ -n $effort ]] && segment+=" ${yellow}${bolt}${effort}${reset}"
  add_segment "$segment"
fi

add_rate '5h' "$five_used" "$five_reset"
add_rate '7d' "$seven_used" "$seven_reset"

to_int "$context_used"
if [[ -n $number ]]; then
  context=$number; tone_for "$context"; progress_bar "$context"
  segment="${dim}cx ${left}${tone}${bar}${dim}${right}${reset} ${tone}${context}%${reset}"
  if [[ $density != compact && $context_tokens =~ ^[0-9]+$ && $context_max =~ ^[0-9]+$ && $context_max -gt 0 ]]; then
    format_tokens "$context_tokens"; current=$formatted
    format_tokens "$context_max"; segment+=" ${dim}${current}/${formatted}${reset}"
  fi
  add_segment "$segment"
fi

if [[ $density != compact && $cost_cents =~ ^[0-9]+$ && $cost_cents -gt 0 ]]; then
  cents=$(( cost_cents % 100 )); printf -v cents '%02d' "$cents"
  segment="${yellow}\$$(( cost_cents / 100 )).${cents}${reset}"
  if [[ $added =~ ^[0-9]+$ && $removed =~ ^[0-9]+$ && ( $added -gt 0 || $removed -gt 0 ) ]]; then
    segment+=" ${dim}edits${reset} ${green}+${added}${reset}${dim}/${reset}${red}-${removed}${reset}"
  fi
  add_segment "$segment"
fi

[[ -n $agent ]] && add_segment "${cyan}${agent_icon}${agent}${reset}"
[[ -n $session && $density != compact ]] && add_segment "${dim}${session}${reset}"

printf '%s' "$out"
