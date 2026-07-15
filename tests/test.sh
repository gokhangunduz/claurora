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
  TERM=dumb "$script"
}

full='{
  "workspace":{"current_dir":"/tmp/demo"},
  "model":{"display_name":"Claude Opus 4.8 (1M context)"},
  "effort":{"level":"high"},
  "rate_limits":{
    "five_hour":{"used_percentage":62.8,"resets_at":1},
    "seven_day":{"used_percentage":81.2,"resets_at":1}
  },
  "context_window":{"used_percentage":43.7,"total_input_tokens":437000,"context_window_size":1000000},
  "cost":{"total_cost_usd":12.345,"total_lines_added":124,"total_lines_removed":18},
  "agent":{"name":"reviewer"}
}'

actual=$(printf '%s' "$full" | render)
expected="◆ demo │ Opus 4.8 high │ 5h ▰▰▰▱▱ 62% ↻now │ 7d ▰▰▰▰▱ 81% ↻now │ cx ▰▰▱▱▱ 43% 437k/1.0M │ \$12.35 │ +124/-18 │ @reviewer"
assert_eq 'full payload' "$expected" "$actual"

actual=$(printf '%s' '{"rate_limits":{"five_hour":{"used_percentage":99},"seven_day":{"used_percentage":90}},"context_window":{"used_percentage":89}}' | render)
expected='◆ ~ │ 5h ▰▰▰▰▰ 99% │ 7d ▰▰▰▰▰ 90% │ cx ▰▰▰▰▱ 89%'
assert_eq 'bars round to the nearest cell' "$expected" "$actual"

actual=$(printf '%s' '{"rate_limits":{"five_hour":{"used_percentage":9},"seven_day":{"used_percentage":10}},"context_window":{"used_percentage":29}}' | render)
expected='◆ ~ │ 5h ▱▱▱▱▱ 9% │ 7d ▰▱▱▱▱ 10% │ cx ▰▱▱▱▱ 29%'
assert_eq 'bar lower boundaries' "$expected" "$actual"

actual=$(printf '{}' | render)
assert_eq 'missing optional fields' '◆ ~' "$actual"

actual=$(printf 'not json' | render)
assert_eq 'invalid JSON is quiet' '' "$actual"

actual=$(printf '{"workspace":{"current_dir":"/tmp/bad\\nname"}}' | render)
assert_eq 'control characters are removed' '◆ badname' "$actual"

colored=$(printf '%s' "$full" | TERM=xterm-256color "$script")
for code in 246 87 183 84 222 220 214 204; do
  [[ $colored == *$'\033[38;5;'"${code}m"* ]] || {
    printf 'FAIL aurora palette: missing ANSI color %s\n' "$code" >&2
    exit 1
  }
done
passed=$(( passed + 1 ))

printf 'ok — %d tests\n' "$passed"
