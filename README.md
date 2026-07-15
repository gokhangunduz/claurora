# Claurora

A luminous, compact status line for Claude Code.

```text
◆ demo  │  Opus 4.1 ⚡high  │  5h ▰▰▰▱▱ 62% ↻2h  │  7d ▰▰▰▰▱ 81% ↻3d11h  │  cx ▰▰▱▱▱ 43% 437k/1.0M  │  $12.35
```

Claurora favors one polished interface over a collection of duplicated renderers. It parses Claude Code's payload once, performs at most one optional Git call, and hides unavailable values instead of presenting them as zero.

## Highlights

- Model and live effort level
- Five-hour and seven-day usage with reset countdowns
- Color-graded context gauge and token counts
- Git branch, tracked-change indicator, and worktree identity
- Session cost, edit counts, agent, and session name
- Compact, ASCII, and `NO_COLOR` modes
- Bash 3.2 compatibility for macOS

## Install

Requires `bash` and `jq`; Git is optional.

```bash
curl -fsSL https://raw.githubusercontent.com/gokhangunduz/claurora/main/install.sh | bash
```

Restart Claude Code after installation.

To install from a clone:

```bash
git clone https://github.com/gokhangunduz/claurora.git
cd claurora
bash install.sh
```

The installer creates `~/.claude/settings.json.claurora-backup` once and configures a ten-second refresh interval.

## Configuration

Set variables before launching Claude Code:

| Variable | Values | Default |
| --- | --- | --- |
| `CLAURORA_DENSITY` | `full`, `compact` | `full` |
| `CLAURORA_ASCII` | `0`, `1` | `0` |
| `CLAURORA_WARN` | `0`–`100` | `50` |
| `CLAURORA_HIGH` | `0`–`100` | `75` |
| `CLAURORA_CRITICAL` | `0`–`100` | `90` |
| `NO_COLOR` | any non-empty value | unset |

## Develop

```bash
shellcheck src/claurora.sh install.sh uninstall.sh tests/*.sh
bash tests/test.sh && bash tests/install.sh
```

The implementation follows the current [Claude Code status-line payload](https://code.claude.com/docs/en/statusline). Product ideas were informed by [ccline](https://github.com/akaribrahim/ccline), an MIT-licensed Claude Code status line; Claurora is a new implementation with a smaller architecture and different visual direction.

## Uninstall

```bash
curl -fsSL https://raw.githubusercontent.com/gokhangunduz/claurora/main/uninstall.sh | bash
```

## License

MIT
