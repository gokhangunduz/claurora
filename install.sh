#!/usr/bin/env bash

set -euo pipefail

repo='https://raw.githubusercontent.com/gokhangunduz/claurora/main'
if root=$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd); then :; else root=$PWD; fi
claude_dir=${CLAUDE_CONFIG_DIR:-"$HOME/.claude"}
target="$claude_dir/claurora.sh"
settings="$claude_dir/settings.json"
source_file="$root/src/claurora.sh"

command -v jq >/dev/null 2>&1 || {
  printf 'Claurora requires jq. Install it first (for example: brew install jq).\n' >&2
  exit 1
}

mkdir -p "$claude_dir"
if [[ -f $source_file ]]; then
  install -m 0755 "$source_file" "$target"
else
  command -v curl >/dev/null 2>&1 || { printf 'Claurora requires curl for remote install.\n' >&2; exit 1; }
  curl -fsSL "$repo/src/claurora.sh" -o "$target"
  chmod 0755 "$target"
fi

if [[ -f $settings ]]; then
  [[ -f "$settings.claurora-backup" ]] || cp "$settings" "$settings.claurora-backup"
else
  printf '{}\n' >"$settings"
  chmod 0600 "$settings"
fi

tmp=$(mktemp "${settings}.XXXXXX")
trap 'rm -f "$tmp"' EXIT
jq --arg command "bash \"$target\"" \
  '.statusLine = {type: "command", command: $command, refreshInterval: 10}' \
  "$settings" >"$tmp"
mv "$tmp" "$settings"
trap - EXIT

printf 'Claurora installed at %s\nRestart Claude Code to activate it.\n' "$target"
