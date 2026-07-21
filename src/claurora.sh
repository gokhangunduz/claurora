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
  (.rate_limits.seven_day.used_percentage // ""),
  (.context_window.used_percentage // ""),
  ((.cost.total_cost_usd // 0) * 100 | round),
  (.cost.total_lines_added // 0),
  (.cost.total_lines_removed // 0),
  (.workspace.git_worktree // .worktree.name // ""),
  (.session_name // ""),
  (.agent.name // "")
] | map(tostring | gsub("[\u0000-\u001f\u007f]"; "")) | join("\u001f")' \
  <<<"$payload" 2>/dev/null) || exit 0

IFS=$us read -r cwd model effort five_used seven_used context_used \
  cost_cents added removed worktree session agent \
  <<<"$parsed"

warn=50; high=75; critical=90

esc=$'\033['
if [[ ${TERM:-} == dumb ]]; then
  reset=''; muted=''; aqua=''; lavender=''; mint=''; gold=''; amber=''; orange=''; rose=''
else
  reset="${esc}0m"; muted="${esc}38;5;246m"; aqua="${esc}38;5;87m"
  lavender="${esc}38;5;183m"; mint="${esc}38;5;84m"; gold="${esc}38;5;222m"
  amber="${esc}38;5;220m"; orange="${esc}38;5;214m"; rose="${esc}38;5;204m"
fi

diamond='◆'; dirty='●'; middot='·'; full='▰'; empty='▱'
separator='│'; worktree_icon='⑂'; agent_icon='@'

# Available width from Claude Code (v2.1.153+); fall back to a wide default so
# each group stays on a single line when the terminal size is unknown.
cols=${COLUMNS:-}
[[ $cols =~ ^[0-9]+$ && $cols -gt 0 ]] || cols=200

sep=" ${muted}${separator}${reset} "; sep_w=3

# The status line is stacked into rows with fixed breaks: project (with Git),
# chat name, session meta (model, cost), then usage bars. Each row is laid out
# independently and wraps to more physical lines when it would exceed the
# terminal width, so nothing is ever truncated to "…".
meta=(); usage=()
add_meta() { meta[${#meta[@]}]=$1; }
add_usage() { usage[${#usage[@]}]=$1; }

to_int() {
  if [[ $1 =~ ^[0-9]+([.][0-9]+)?$ ]]; then number=${1%%.*}; else number=''; fi
}

tone_for() {
  if (( $1 >= critical )); then tone=$rose
  elif (( $1 >= high )); then tone=$orange
  elif (( $1 >= warn )); then tone=$amber
  else tone=$mint
  fi
}

progress_bar() {
  local value=$1 width=${2:-5} filled i
  (( value < 0 )) && value=0
  (( value > 100 )) && value=100
  filled=$(( (value * width + 50) / 100 )); bar=''
  for (( i=0; i<width; i++ )); do
    if (( i < filled )); then bar+="$full"; else bar+="$empty"; fi
  done
}

add_rate() {
  local label=$1 raw=$2 value
  to_int "$raw"; [[ -n $number ]] || return
  value=$number; tone_for "$value"; progress_bar "$value"
  segment="${muted}${label} ${tone}${bar}${reset} ${tone}${value}%${reset}"
  add_usage "$segment"
}

# Visible width of a segment: strip ANSI color codes, count remaining columns.
visible_width() { local plain=${1//"$esc"[0-9;]*m/}; width=${#plain}; }

# Greedy word-wrap the given segments to at most $cols columns per line.
wrap() {
  block=''
  local line='' line_w=0 seg
  for seg in "$@"; do
    visible_width "$seg"
    if [[ -z $line ]]; then
      line=$seg; line_w=$width
    elif (( line_w + sep_w + width <= cols )); then
      line+="$sep$seg"; line_w=$(( line_w + sep_w + width ))
    else
      block+="$line"$'\n'; line=$seg; line_w=$width
    fi
  done
  [[ -n $line ]] && block+="$line"
}

dir=${cwd%/}; dir=${dir##*/}; [[ -n $dir ]] || dir='~'
project="${aqua}${diamond} ${dir}${reset}"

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
  project+=" ${muted}${branch}${reset}"
  (( git_dirty )) && project+=" ${orange}${dirty}${reset}"
fi
[[ -n $worktree ]] && project+=" ${lavender}${worktree_icon}${worktree}${reset}"

# Chat name (session_name) sits on its own row beneath the project.
session_line=''
[[ -n $session ]] && session_line="${muted}${middot} ${session}${reset}"

if [[ -n $model ]]; then
  model=${model#Claude }
  case $model in *' context)') model=${model%%' ('*} ;; esac
  segment="${lavender}${model}${reset}"
  [[ -n $effort ]] && segment+=" ${gold}${effort}${reset}"
  add_meta "$segment"
fi

add_rate '5h' "$five_used"
add_rate '7d' "$seven_used"

to_int "$context_used"
if [[ -n $number ]]; then
  context=$number; tone_for "$context"; progress_bar "$context"
  segment="${muted}cx ${tone}${bar}${reset} ${tone}${context}%${reset}"
  add_usage "$segment"
fi

if [[ $cost_cents =~ ^[0-9]+$ && $cost_cents -gt 0 ]]; then
  cents=$(( cost_cents % 100 )); printf -v cents '%02d' "$cents"
  segment="${gold}\$$(( cost_cents / 100 )).${cents}${reset}"
  if [[ $added =~ ^[0-9]+$ && $removed =~ ^[0-9]+$ && ( $added -gt 0 || $removed -gt 0 ) ]]; then
    segment+=" ${mint}+${added}${reset}${muted}/${reset}${rose}-${removed}${reset}"
  fi
  add_meta "$segment"
fi

[[ -n $agent ]] && add_meta "${aqua}${agent_icon}${agent}${reset}"

output=''
append_block() {
  [[ -n $1 ]] || return
  if [[ -n $output ]]; then output+=$'\n'"$1"; else output=$1; fi
}

wrap "$project"; append_block "$block"
[[ -n $session_line ]] && { wrap "$session_line"; append_block "$block"; }
(( ${#meta[@]} > 0 )) && { wrap "${meta[@]}"; append_block "$block"; }
(( ${#usage[@]} > 0 )) && { wrap "${usage[@]}"; append_block "$block"; }

printf '%s' "$output"
