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
  TERM=dumb COLUMNS=200 "$script"
}

full='{
  "workspace":{"current_dir":"/tmp/demo"},
  "model":{"display_name":"Claude Opus 4.8 (1M context)"},
  "effort":{"level":"high"},
  "rate_limits":{
    "five_hour":{"used_percentage":62.8},
    "seven_day":{"used_percentage":81.2}
  },
  "context_window":{"used_percentage":43.7},
  "cost":{"total_cost_usd":12.345,"total_lines_added":124,"total_lines_removed":18},
  "session_name":"my-chat",
  "agent":{"name":"reviewer"}
}'

actual=$(printf '%s' "$full" | render)
expected="◆ demo
my-chat
Opus 4.8 high │ +124/-18 │ \$12.35 │ @reviewer
cx ▰▰▱▱▱ 43% │ 5h ▰▰▰▱▱ 62% │ 7d ▰▰▰▰▱ 81%"
assert_eq 'full payload — stacked rows' "$expected" "$actual"

# Project (with branch) and chat name each get their own row; meta and bars follow.
actual=$(printf '%s' '{
  "workspace":{"current_dir":"/tmp/demo"},
  "model":{"display_name":"Claude Opus 4.8"},"effort":{"level":"high"},
  "rate_limits":{"five_hour":{"used_percentage":62},"seven_day":{"used_percentage":81}},
  "context_window":{"used_percentage":43},
  "cost":{"total_cost_usd":12.34},"session_name":"tasarim-yenilik"
}' | TERM=dumb COLUMNS=46 "$script")
expected="◆ demo
tasarim-yenilik
Opus 4.8 high │ \$12.34
cx ▰▰▱▱▱ 43% │ 5h ▰▰▰▱▱ 62% │ 7d ▰▰▰▰▱ 81%"
assert_eq 'chat name gets its own row, meta and bars follow' "$expected" "$actual"

actual=$(printf '%s' '{"rate_limits":{"five_hour":{"used_percentage":99},"seven_day":{"used_percentage":90}},"context_window":{"used_percentage":89}}' | render)
expected='◆ ~
cx ▰▰▰▰▱ 89% │ 5h ▰▰▰▰▰ 99% │ 7d ▰▰▰▰▰ 90%'
assert_eq 'bars round to the nearest cell' "$expected" "$actual"

actual=$(printf '%s' '{"rate_limits":{"five_hour":{"used_percentage":9},"seven_day":{"used_percentage":10}},"context_window":{"used_percentage":29}}' | render)
expected='◆ ~
cx ▰▱▱▱▱ 29% │ 5h ▱▱▱▱▱ 9% │ 7d ▰▱▱▱▱ 10%'
assert_eq 'bar lower boundaries' "$expected" "$actual"

# Rate-limit rows show a reset countdown when resets_at is present.
actual=$(printf '%s' '{"rate_limits":{"five_hour":{"used_percentage":62,"resets_at":1},"seven_day":{"used_percentage":81,"resets_at":1}},"context_window":{"used_percentage":43}}' | render)
expected='◆ ~
cx ▰▰▱▱▱ 43% │ 5h ▰▰▰▱▱ 62% ↻now │ 7d ▰▰▰▰▱ 81% ↻now'
assert_eq 'rate-limit rows show reset countdown' "$expected" "$actual"

# When a group still overflows a very narrow width it wraps instead of truncating.
actual=$(printf '%s' "$full" | TERM=dumb COLUMNS=30 "$script")
expected="◆ demo
my-chat
Opus 4.8 high │ +124/-18
\$12.35 │ @reviewer
cx ▰▰▱▱▱ 43% │ 5h ▰▰▰▱▱ 62%
7d ▰▰▰▰▱ 81%"
assert_eq 'very narrow width wraps within rows' "$expected" "$actual"

actual=$(printf '{}' | render)
assert_eq 'missing optional fields' '◆ ~' "$actual"

actual=$(printf 'not json' | render)
assert_eq 'invalid JSON is quiet' '' "$actual"

actual=$(printf '{"workspace":{"current_dir":"/tmp/bad\\nname"}}' | render)
assert_eq 'control characters are removed' '◆ badname' "$actual"

colored=$(printf '%s' "$full" | TERM=xterm-256color "$script")
for code in 246 116 147 114 222 221 215 210; do
  [[ $colored == *$'\033[38;5;'"${code}m"* ]] || {
    printf 'FAIL aurora palette: missing ANSI color %s\n' "$code" >&2
    exit 1
  }
done
passed=$(( passed + 1 ))

printf 'ok — %d tests\n' "$passed"
