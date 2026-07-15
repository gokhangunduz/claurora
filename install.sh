#!/usr/bin/env bash

set -euo pipefail

repo='https://raw.githubusercontent.com/gokhangunduz/claurora/main'
claude_dir=${CLAUDE_CONFIG_DIR:-"$HOME/.claude"}
codex_dir=${CODEX_HOME:-"$HOME/.codex"}
installed=''
suffix=''

if [[ -n ${BASH_SOURCE[0]:-} && -f ${BASH_SOURCE[0]} ]]; then
  root=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
else
  root=''
fi

install_claude() {
  local settings target source_file tmp
  command -v jq >/dev/null 2>&1 || {
    printf 'Claude installation requires jq (for example: brew install jq).\n' >&2
    return 1
  }

  settings="$claude_dir/settings.json"
  target="$claude_dir/claurora.sh"
  source_file="$root/src/claurora.sh"
  mkdir -p "$claude_dir"

  if [[ -f $settings ]]; then
    jq empty "$settings" >/dev/null
    [[ -f "$settings.claurora-backup" ]] || cp -p "$settings" "$settings.claurora-backup"
  else
    printf '{}\n' >"$settings"
    chmod 0600 "$settings"
  fi

  if [[ -n $root && -f $source_file ]]; then
    install -m 0755 "$source_file" "$target"
  else
    command -v curl >/dev/null 2>&1 || {
      printf 'Remote Claude installation requires curl.\n' >&2
      return 1
    }
    curl -fsSL "$repo/src/claurora.sh" -o "$target"
    chmod 0755 "$target"
  fi

  tmp=$(mktemp "${settings}.XXXXXX")
  if jq --arg command "bash \"$target\"" \
    '.statusLine = {type: "command", command: $command, refreshInterval: 60}' \
    "$settings" >"$tmp"; then
    mv "$tmp" "$settings"
  else
    rm -f "$tmp"
    return 1
  fi

  rm -f "$claude_dir/ccline.sh" "$claude_dir/ccline.conf" \
    "$claude_dir/.ccline-limits-seen"
  installed='Claude Code'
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

install_codex() {
  local backup rpc_dir rpc_in rpc_err
  mkdir -p "$codex_dir"
  backup="$codex_dir/config.toml.claurora-backup"
  if [[ ! -f $backup ]]; then
    if [[ -f "$codex_dir/config.toml" ]]; then
      cp -p "$codex_dir/config.toml" "$backup"
    else
      (umask 077 && printf '' >"$backup")
    fi
  fi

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
    '{"id":1,"method":"initialize","params":{"clientInfo":{"name":"claurora","title":"Claurora installer","version":"1"}}}' >&3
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
    '{"id":2,"method":"config/batchWrite","params":{"edits":[{"keyPath":"tui.status_line","value":["project-name","git-branch","model-with-reasoning","five-hour-limit","weekly-limit","context-used","used-tokens","branch-changes"],"mergeStrategy":"upsert"},{"keyPath":"tui.status_line_use_colors","value":true,"mergeStrategy":"upsert"}],"reloadUserConfig":true}}' >&3

  if ! wait_for_rpc 2 || ! grep -q '"id":2.*"status":"ok"' "$rpc_out"; then
    printf 'Codex rejected the native status-line configuration.\n' >&2
    [[ -s $rpc_err ]] && sed -n '1,8p' "$rpc_err" >&2
    exec 3>&-
    kill "$rpc_pid" 2>/dev/null || true
    wait "$rpc_pid" 2>/dev/null || true
    rm -rf "$rpc_dir"
    return 1
  fi

  exec 3>&-
  wait "$rpc_pid" 2>/dev/null || true
  rm -rf "$rpc_dir"
  [[ -n $installed ]] && installed="$installed + "
  installed="${installed}Codex CLI"
}

has_claude=false
has_codex=false
command -v claude >/dev/null 2>&1 && has_claude=true
command -v codex >/dev/null 2>&1 && has_codex=true

if [[ $has_claude == false && $has_codex == false ]]; then
  printf 'Neither Claude Code nor Codex CLI was found in PATH.\n' >&2
  exit 1
fi

[[ $has_claude == false ]] || install_claude
[[ $has_codex == false ]] || install_codex

if [[ $installed == *+* ]]; then
  suffix='s'
fi
printf 'Claurora installed for %s. Restart the installed app%s to activate it.\n' \
  "$installed" "$suffix"
