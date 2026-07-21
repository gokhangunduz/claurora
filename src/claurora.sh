#!/usr/bin/env bash
#
# Claurora — a compact, luminous status line for Claude Code.
#
# Reads Claude Code's status-line JSON on stdin and prints a stacked,
# width-aware status line. Requires Bash 3.2+ and jq; Git is optional.
# https://github.com/gokhangunduz/claurora
#
# Layout — each row folds onto more lines when narrower than $COLUMNS,
# so nothing is ever truncated to "…":
#
#   ◆ project branch ●          project and Git
#   session-name                chat name
#   model effort │ +a/-r │ $c   model, edits, cost, agent
#   cx … │ 5h … │ 7d …          context and rate-limit gauges

set -uo pipefail

command -v jq >/dev/null 2>&1 || exit 0

# ── Parse ────────────────────────────────────────────────────────────
# Extract every field in one jq pass, strip control characters, and join
# with a unit separator we can safely split on with `read`.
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
  ((.cost.total_cost_usd // 0) * 100 | round),
  (.cost.total_lines_added // 0),
  (.cost.total_lines_removed // 0),
  (.workspace.git_worktree // .worktree.name // ""),
  (.session_name // ""),
  (.agent.name // "")
] | map(tostring | gsub("[\u0000-\u001f\u007f]"; "")) | join("\u001f")' \
  <<<"$payload" 2>/dev/null) || exit 0

IFS=$us read -r cwd model effort five_used five_reset seven_used seven_reset context_used \
  cost_cents added removed worktree session agent \
  <<<"$parsed"

# ── Theme ────────────────────────────────────────────────────────────
# Usage tone thresholds (percent) and the softened aurora palette. Colors
# collapse to empty strings under `TERM=dumb` so tests can assert plain text.
warn=50; high=75; critical=90
now=${EPOCHSECONDS:-}
[[ $now =~ ^[0-9]+$ ]] || now=$(date +%s)

esc=$'\033['
if [[ ${TERM:-} == dumb ]]; then
  reset=''; muted=''; aqua=''; lavender=''; mint=''; gold=''; amber=''; orange=''; rose=''
else
  reset="${esc}0m"; muted="${esc}38;5;246m"; aqua="${esc}38;5;116m"
  lavender="${esc}38;5;147m"; mint="${esc}38;5;114m"; gold="${esc}38;5;222m"
  amber="${esc}38;5;221m"; orange="${esc}38;5;215m"; rose="${esc}38;5;210m"
fi

diamond='◆'; dirty='●'; cycle='↻'; full='▰'; empty='▱'
separator='│'; worktree_icon='⑂'; agent_icon='@'

# ── Layout ───────────────────────────────────────────────────────────
# Rows are built as ordered segments, then wrapped to the terminal width.
# `meta` and `usage` are the two multi-segment rows; project and chat name
# are single segments handled directly.
cols=${COLUMNS:-}
[[ $cols =~ ^[0-9]+$ && $cols -gt 0 ]] || cols=200   # wide fallback when unknown
sep=" ${muted}${separator}${reset} "; sep_w=3

meta=(); usage=()
add_meta() { meta[${#meta[@]}]=$1; }
add_usage() { usage[${#usage[@]}]=$1; }

# ── Helpers ──────────────────────────────────────────────────────────
# Truncate a numeric (possibly fractional) string to an integer, or empty.
to_int() {
  if [[ $1 =~ ^[0-9]+([.][0-9]+)?$ ]]; then number=${1%%.*}; else number=''; fi
}

# Pick a color for a usage percentage: mint → amber → orange → rose.
tone_for() {
  if (( $1 >= critical )); then tone=$rose
  elif (( $1 >= high )); then tone=$orange
  elif (( $1 >= warn )); then tone=$amber
  else tone=$mint
  fi
}

# Format the time until a Unix epoch as a short countdown (e.g. 2h5m, 3d11h).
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

# Render a fixed-width bar for a 0–100 value, e.g. ▰▰▰▱▱.
progress_bar() {
  local value=$1 width=${2:-5} filled i
  (( value < 0 )) && value=0
  (( value > 100 )) && value=100
  filled=$(( (value * width + 50) / 100 )); bar=''
  for (( i=0; i<width; i++ )); do
    if (( i < filled )); then bar+="$full"; else bar+="$empty"; fi
  done
}

# Append a "<label> <bar> <pct>% ↻reset" gauge to the usage row.
add_rate() {
  local label=$1 raw=$2 reset_at=$3 value
  to_int "$raw"; [[ -n $number ]] || return
  value=$number; tone_for "$value"; progress_bar "$value"
  segment="${muted}${label} ${tone}${bar}${reset} ${tone}${value}%${reset}"
  countdown "$reset_at"
  [[ -n $countdown_text ]] && segment+=" ${muted}${cycle}${countdown_text}${reset}"
  add_usage "$segment"
}

# Visible width of a segment: strip ANSI color codes, count remaining columns.
visible_width() { local plain=${1//"$esc"[0-9;]*m/}; width=${#plain}; }

# Greedy word-wrap the given segments into `block`, at most $cols per line.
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

# ── Build rows ───────────────────────────────────────────────────────
# Project + Git: directory name, branch, a dot for tracked changes, worktree.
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
[[ -n $session ]] && session_line="${muted}${session}${reset}"

# Meta row: model + effort, then edits and cost, then agent.
if [[ -n $model ]]; then
  model=${model#Claude }
  case $model in *' context)') model=${model%%' ('*} ;; esac
  segment="${lavender}${model}${reset}"
  [[ -n $effort ]] && segment+=" ${gold}${effort}${reset}"
  add_meta "$segment"
fi

# Usage row: context gauge first, then the 5h and 7d rate limits.
to_int "$context_used"
if [[ -n $number ]]; then
  context=$number; tone_for "$context"; progress_bar "$context"
  add_usage "${muted}cx ${tone}${bar}${reset} ${tone}${context}%${reset}"
fi
add_rate '5h' "$five_used" "$five_reset"
add_rate '7d' "$seven_used" "$seven_reset"

# Edits and cost only render when there is a session cost to report.
if [[ $cost_cents =~ ^[0-9]+$ && $cost_cents -gt 0 ]]; then
  cents=$(( cost_cents % 100 )); printf -v cents '%02d' "$cents"
  if [[ $added =~ ^[0-9]+$ && $removed =~ ^[0-9]+$ && ( $added -gt 0 || $removed -gt 0 ) ]]; then
    add_meta "${mint}+${added}${reset}${muted}/${reset}${rose}-${removed}${reset}"
  fi
  add_meta "${gold}\$$(( cost_cents / 100 )).${cents}${reset}"
fi

[[ -n $agent ]] && add_meta "${aqua}${agent_icon}${agent}${reset}"

# ── Emit ─────────────────────────────────────────────────────────────
# Stack the non-empty rows, each wrapped to width, separated by newlines.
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
