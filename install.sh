#!/usr/bin/env bash

set -euo pipefail

repo='https://raw.githubusercontent.com/gokhangunduz/claurora/main'
claude_dir=${CLAUDE_CONFIG_DIR:-"$HOME/.claude"}
settings="$claude_dir/settings.json"
target="$claude_dir/claurora.sh"

if [[ -n ${BASH_SOURCE[0]:-} && -f ${BASH_SOURCE[0]} ]]; then
  root=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
else
  root=''
fi

command -v jq >/dev/null 2>&1 || {
  printf 'Claurora requires jq (for example: brew install jq).\n' >&2
  exit 1
}

mkdir -p "$claude_dir"
if [[ -f $settings ]]; then
  jq empty "$settings" >/dev/null
  [[ -f "$settings.claurora-backup" ]] || cp -p "$settings" "$settings.claurora-backup"
else
  printf '{}\n' >"$settings"
  chmod 0600 "$settings"
fi

if [[ -n $root && -f $root/src/claurora.sh ]]; then
  install -m 0755 "$root/src/claurora.sh" "$target"
else
  command -v curl >/dev/null 2>&1 || {
    printf 'Remote installation requires curl.\n' >&2
    exit 1
  }
  curl -fsSL "$repo/src/claurora.sh" -o "$target"
  chmod 0755 "$target"
fi

tmp=$(mktemp "${settings}.XXXXXX")
if jq --arg command "bash \"$target\"" \
  '.statusLine = {type: "command", command: $command, refreshInterval: 15}' \
  "$settings" >"$tmp"; then
  mv "$tmp" "$settings"
else
  rm -f "$tmp"
  exit 1
fi

rm -f "$claude_dir/ccline.sh" "$claude_dir/ccline.conf" \
  "$claude_dir/.ccline-limits-seen"
printf 'Claurora installed for Claude Code. Restart Claude Code to activate it.\n'
