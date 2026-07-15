#!/usr/bin/env bash

set -euo pipefail

claude_dir=${CLAUDE_CONFIG_DIR:-"$HOME/.claude"}
target="$claude_dir/claurora.sh"
settings="$claude_dir/settings.json"

command -v jq >/dev/null 2>&1 || {
  printf 'Removing Claurora requires jq.\n' >&2
  exit 1
}

if [[ ! -f $target ]] && { [[ ! -f $settings ]] ||
  ! jq -e '(.statusLine.command // "") | contains("claurora.sh")' "$settings" >/dev/null 2>&1; }; then
  printf 'No Claurora installation was found.\n'
  exit 0
fi

if [[ -f $settings ]] &&
   jq -e '(.statusLine.command // "") | contains("claurora.sh")' "$settings" >/dev/null; then
  tmp=$(mktemp "${settings}.XXXXXX")
  if jq 'del(.statusLine)' "$settings" >"$tmp"; then
    mv "$tmp" "$settings"
  else
    rm -f "$tmp"
    exit 1
  fi
fi
rm -f "$target"
printf 'Claurora removed from Claude Code. Restart Claude Code.\n'
