#!/usr/bin/env bash

set -euo pipefail

claude_dir=${CLAUDE_CONFIG_DIR:-"$HOME/.claude"}
target="$claude_dir/claurora.sh"
settings="$claude_dir/settings.json"

if [[ -f $settings ]] && command -v jq >/dev/null 2>&1 && \
   jq -e '(.statusLine.command // "") | contains("claurora.sh")' "$settings" >/dev/null; then
  tmp=$(mktemp "${settings}.XXXXXX")
  trap 'rm -f "$tmp"' EXIT
  jq 'del(.statusLine)' "$settings" >"$tmp"
  mv "$tmp" "$settings"
  trap - EXIT
fi

rm -f "$target"
printf 'Claurora removed. Restart Claude Code to refresh the UI.\n'
