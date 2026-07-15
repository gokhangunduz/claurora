#!/usr/bin/env bash

set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
original_path=$PATH
trap 'rm -rf "$tmp"' EXIT

make_path() {
  local bin=$1 tool path
  mkdir -p "$bin"
  for tool in bash chmod cp curl dirname grep install jq mkfifo mkdir mktemp mv rm sed sleep; do
    path=$(PATH=$original_path command -v "$tool")
    ln -s "$path" "$bin/$tool"
  done
}

assert_claude() {
  local dir=$1
  test -x "$dir/claurora.sh"
  test -f "$dir/settings.json.claurora-backup"
  jq -e '.theme == "dark" and .statusLine.type == "command" and
    .statusLine.refreshInterval == 60 and
    (.statusLine.command | contains("claurora.sh"))' "$dir/settings.json" >/dev/null
  jq -e '.theme == "dark" and (has("statusLine") | not)' \
    "$dir/settings.json.claurora-backup" >/dev/null
  test ! -e "$dir/ccline.sh"
  test ! -e "$dir/ccline.conf"
  test ! -e "$dir/.ccline-limits-seen"
}

assert_codex_rpc() {
  local log=$1
  jq -e '.method == "config/batchWrite" and
    .params.reloadUserConfig == true and
    (.params.edits | map(select(.keyPath == "tui.status_line"))[0].value ==
      ["project-name", "git-branch", "model-with-reasoning", "five-hour-limit",
       "weekly-limit", "context-used", "used-tokens", "branch-changes"]) and
    (.params.edits | map(select(.keyPath == "tui.status_line_use_colors"))[0].value == true)' \
    "$log" >/dev/null
}

assert_codex_uninstall_rpc() {
  local log=$1
  jq -e '.method == "config/batchWrite" and
    (.params.edits | map(select(.keyPath == "tui.status_line"))[0].value == null) and
    (.params.edits | map(select(.keyPath == "tui.status_line_use_colors"))[0].value == null)' \
    "$log" >/dev/null
}

# Claude only
claude_home="$tmp/claude-only/home"
claude_dir="$claude_home/.claude"
claude_bin="$tmp/claude-only/bin"
make_path "$claude_bin"
ln -s "$root/tests/fixtures/claude" "$claude_bin/claude"
mkdir -p "$claude_dir"
printf '{"theme":"dark"}\n' >"$claude_dir/settings.json"
touch "$claude_dir/ccline.sh" "$claude_dir/ccline.conf" "$claude_dir/.ccline-limits-seen"
PATH=$claude_bin HOME=$claude_home bash "$root/install.sh" >/dev/null
assert_claude "$claude_dir"
test ! -d "$claude_home/.codex"

PATH=$claude_bin HOME=$claude_home bash "$root/uninstall.sh" >/dev/null
test ! -e "$claude_dir/claurora.sh"
jq -e '.theme == "dark" and (has("statusLine") | not)' "$claude_dir/settings.json" >/dev/null

# Codex only
codex_home="$tmp/codex-only/home"
codex_dir="$codex_home/.codex"
codex_bin="$tmp/codex-only/bin"
codex_log="$tmp/codex-only/rpc.json"
make_path "$codex_bin"
ln -s "$root/tests/fixtures/codex" "$codex_bin/codex"
mkdir -p "$codex_dir"
printf 'model = "test"\n' >"$codex_dir/config.toml"
PATH=$codex_bin HOME=$codex_home CODEX_RPC_LOG=$codex_log \
  bash "$root/install.sh" >/dev/null
assert_codex_rpc "$codex_log"
test -f "$codex_dir/config.toml.claurora-backup"
test ! -d "$codex_home/.claude"
PATH=$codex_bin HOME=$codex_home CODEX_RPC_LOG=$codex_log \
  bash "$root/uninstall.sh" >/dev/null
assert_codex_uninstall_rpc "$codex_log"
test ! -e "$codex_dir/config.toml.claurora-backup"

# Claude and Codex together
both_home="$tmp/both/home"
both_claude="$both_home/.claude"
both_bin="$tmp/both/bin"
both_log="$tmp/both/rpc.json"
make_path "$both_bin"
ln -s "$root/tests/fixtures/claude" "$both_bin/claude"
ln -s "$root/tests/fixtures/codex" "$both_bin/codex"
mkdir -p "$both_claude"
printf '{"theme":"dark"}\n' >"$both_claude/settings.json"
PATH=$both_bin HOME=$both_home CODEX_RPC_LOG=$both_log \
  bash "$root/install.sh" >/dev/null
assert_claude "$both_claude"
assert_codex_rpc "$both_log"
PATH=$both_bin HOME=$both_home CODEX_RPC_LOG=$both_log \
  bash "$root/uninstall.sh" >/dev/null
assert_codex_uninstall_rpc "$both_log"
test ! -e "$both_claude/claurora.sh"
test ! -e "$both_home/.codex/config.toml.claurora-backup"

printf 'ok — adaptive install\n'
