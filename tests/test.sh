#!/usr/bin/env bash

set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
script="$root/src/claurora.sh"
passed=0

assert_eq() {
  local name=$1 expected=$2 actual=$3
  if [[ $actual != "$expected" ]]; then
    printf 'FAIL %s\nexpected: %s\nactual:   %s\n' "$name" "$expected" "$actual" >&2
    exit 1
  fi
  passed=$(( passed + 1 ))
}

render() {
  NO_COLOR=1 CLAURORA_ASCII=1 CLAURORA_NOW=1000 "$script"
}

full='{
  "workspace":{"current_dir":"/tmp/demo"},
  "model":{"display_name":"Opus 4.1"},
  "effort":{"level":"high"},
  "rate_limits":{
    "five_hour":{"used_percentage":62.8,"resets_at":8200},
    "seven_day":{"used_percentage":81.2,"resets_at":301000}
  },
  "context_window":{"used_percentage":43.7,"total_input_tokens":437000,"context_window_size":1000000},
  "cost":{"total_cost_usd":12.345,"total_lines_added":124,"total_lines_removed":18},
  "agent":{"name":"reviewer"}
}'

actual=$(printf '%s' "$full" | render)
expected="* demo  |  Opus 4.1 *high  |  5h [###--] 62% ~2h0m  |  7d [####-] 81% ~3d11h  |  cx [##---] 43% 437k/1.0M  |  \$12.35 edits +124/-18  |  @reviewer"
assert_eq 'full payload' "$expected" "$actual"

actual=$(printf '{}' | render)
assert_eq 'missing optional fields' '* ~' "$actual"

actual=$(printf 'not json' | render)
assert_eq 'invalid JSON is quiet' '' "$actual"

actual=$(printf '{"workspace":{"current_dir":"/tmp/bad\\nname"}}' | render)
assert_eq 'control characters are removed' '* badname' "$actual"

actual=$(printf '%s' "$full" | NO_COLOR=1 CLAURORA_ASCII=1 CLAURORA_NOW=1000 CLAURORA_DENSITY=compact "$script")
expected='* demo  |  Opus 4.1 *high  |  5h [###--] 62%  |  7d [####-] 81%  |  cx [##---] 43%  |  @reviewer'
assert_eq 'compact density' "$expected" "$actual"

printf 'ok — %d tests\n' "$passed"
