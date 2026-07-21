#!/usr/bin/env bash

set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
claude_dir="$tmp/.claude"
mkdir -p "$claude_dir"
printf '{"theme":"dark"}\n' >"$claude_dir/settings.json"
touch "$claude_dir/ccline.sh" "$claude_dir/ccline.conf" "$claude_dir/.ccline-limits-seen"

CLAUDE_CONFIG_DIR=$claude_dir bash "$root/install.sh" >/dev/null
test -x "$claude_dir/claurora.sh"
test -f "$claude_dir/settings.json.claurora-backup"
jq -e '.theme == "dark" and .statusLine.type == "command" and
  .statusLine.refreshInterval == 15 and
  (.statusLine.command | contains("claurora.sh"))' "$claude_dir/settings.json" >/dev/null
jq -e '.theme == "dark" and (has("statusLine") | not)' \
  "$claude_dir/settings.json.claurora-backup" >/dev/null
test ! -e "$claude_dir/ccline.sh"
test ! -e "$claude_dir/ccline.conf"
test ! -e "$claude_dir/.ccline-limits-seen"

CLAUDE_CONFIG_DIR=$claude_dir bash "$root/uninstall.sh" >/dev/null
test ! -e "$claude_dir/claurora.sh"
jq -e '.theme == "dark" and (has("statusLine") | not)' "$claude_dir/settings.json" >/dev/null

printf 'ok — install and uninstall\n'
