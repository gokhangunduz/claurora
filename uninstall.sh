#!/usr/bin/env bash

set -euo pipefail

claude_dir=${CLAUDE_CONFIG_DIR:-"$HOME/.claude"}
codex_dir=${CODEX_HOME:-"$HOME/.codex"}
target="$claude_dir/claurora.sh"
settings="$claude_dir/settings.json"
codex_backup="$codex_dir/config.toml.claurora-backup"
removed=''
suffix=''

remove_claude() {
  local tmp
  command -v jq >/dev/null 2>&1 || {
    printf 'Removing Claude integration requires jq.\n' >&2
    return 1
  }
  if [[ -f $settings ]] && \
     jq -e '(.statusLine.command // "") | contains("claurora.sh")' "$settings" >/dev/null; then
    tmp=$(mktemp "${settings}.XXXXXX")
    if jq 'del(.statusLine)' "$settings" >"$tmp"; then
      mv "$tmp" "$settings"
    else
      rm -f "$tmp"
      return 1
    fi
  fi
  rm -f "$target"
  removed='Claude Code'
}

wait_for_rpc() {
  local id=$1 attempts=0
  while (( attempts < 100 )); do
    grep -q "\"id\":$id" "$rpc_out" 2>/dev/null && return 0
    kill -0 "$rpc_pid" 2>/dev/null || return 1
    sleep 0.05
    attempts=$((attempts + 1))
  done
  return 1
}

remove_codex() {
  local rpc_dir rpc_in rpc_err
  command -v codex >/dev/null 2>&1 || {
    printf 'Codex CLI is not in PATH; its native status line was not removed.\n' >&2
    return 1
  }

  rpc_dir=$(mktemp -d "${TMPDIR:-/tmp}/claurora.XXXXXX")
  rpc_in="$rpc_dir/input"
  rpc_out="$rpc_dir/output"
  rpc_err="$rpc_dir/error"
  mkfifo "$rpc_in"
  CODEX_HOME="$codex_dir" codex app-server --stdio \
    <"$rpc_in" >"$rpc_out" 2>"$rpc_err" &
  rpc_pid=$!
  exec 3>"$rpc_in"

  printf '%s\n' \
    '{"id":1,"method":"initialize","params":{"clientInfo":{"name":"claurora","title":"Claurora uninstaller","version":"1"}}}' >&3
  if ! wait_for_rpc 1 || ! grep -q '"id":1.*"result"' "$rpc_out"; then
    printf 'Codex app-server initialization failed. Update Codex CLI and retry.\n' >&2
    [[ -s $rpc_err ]] && sed -n '1,8p' "$rpc_err" >&2
    exec 3>&-
    kill "$rpc_pid" 2>/dev/null || true
    wait "$rpc_pid" 2>/dev/null || true
    rm -rf "$rpc_dir"
    return 1
  fi

  printf '%s\n' '{"method":"initialized","params":{}}' >&3
  printf '%s\n' \
    '{"id":2,"method":"config/batchWrite","params":{"edits":[{"keyPath":"tui.status_line","value":null,"mergeStrategy":"replace"},{"keyPath":"tui.status_line_use_colors","value":null,"mergeStrategy":"replace"}],"reloadUserConfig":true}}' >&3

  if ! wait_for_rpc 2 || ! grep -q '"id":2.*"status":"ok"' "$rpc_out"; then
    printf 'Codex rejected the status-line removal.\n' >&2
    [[ -s $rpc_err ]] && sed -n '1,8p' "$rpc_err" >&2
    exec 3>&-
    kill "$rpc_pid" 2>/dev/null || true
    wait "$rpc_pid" 2>/dev/null || true
    rm -rf "$rpc_dir"
    return 1
  fi

  exec 3>&-
  wait "$rpc_pid" 2>/dev/null || true
  rm -rf "$rpc_dir" "$codex_backup"
  [[ -n $removed ]] && removed="$removed + "
  removed="${removed}Codex CLI"
}

has_claude=false
[[ -f $target ]] && has_claude=true
if [[ $has_claude == false && -f $settings ]] && command -v jq >/dev/null 2>&1; then
  jq -e '(.statusLine.command // "") | contains("claurora.sh")' "$settings" >/dev/null 2>&1 && \
    has_claude=true
fi

[[ $has_claude == false ]] || remove_claude
[[ ! -f $codex_backup ]] || remove_codex

if [[ -z $removed ]]; then
  printf 'No Claurora installation was found.\n'
else
  if [[ $removed == *+* ]]; then
    suffix='s'
  fi
  printf 'Claurora removed from %s. Restart the affected app%s.\n' \
    "$removed" "$suffix"
fi
