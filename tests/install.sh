#!/usr/bin/env bash

set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

printf '{"theme":"dark"}\n' >"$tmp/settings.json"
CLAUDE_CONFIG_DIR=$tmp bash "$root/install.sh" >/dev/null

test -x "$tmp/claurora.sh"
test -f "$tmp/settings.json.claurora-backup"
jq -e '.theme == "dark" and .statusLine.type == "command" and
  .statusLine.refreshInterval == 60 and
  (.statusLine.command | contains("claurora.sh"))' "$tmp/settings.json" >/dev/null
jq -e '.theme == "dark" and (has("statusLine") | not)' \
  "$tmp/settings.json.claurora-backup" >/dev/null

CLAUDE_CONFIG_DIR=$tmp bash "$root/uninstall.sh" >/dev/null
test ! -e "$tmp/claurora.sh"
jq -e '.theme == "dark" and (has("statusLine") | not)' "$tmp/settings.json" >/dev/null

printf 'ok — install and uninstall\n'
