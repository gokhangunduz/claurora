<div align="center">

# Claurora

**A luminous, width-aware status line for [Claude Code](https://claude.com/claude-code).**

[![CI](https://github.com/gokhangunduz/claurora/actions/workflows/ci.yml/badge.svg)](https://github.com/gokhangunduz/claurora/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/gokhangunduz/claurora?sort=semver&color=blueviolet)](https://github.com/gokhangunduz/claurora/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-informational.svg)](LICENSE)
![Bash 3.2+](https://img.shields.io/badge/bash-3.2%2B-4EAA25?logo=gnubash&logoColor=white)
![Dependencies: jq](https://img.shields.io/badge/deps-jq-blue.svg)

</div>

```text
◆ demo main
my-chat
Opus 4.8 high │ +124/-18 │ $12.35
cx ▰▰▱▱▱ 43% │ 5h ▰▰▰▱▱ 62% ↻2h │ 7d ▰▰▰▰▱ 81% ↻3d11h
```

Claurora favors one polished interface over a collection of duplicated renderers. It parses Claude Code's payload once, makes at most one optional Git call, and hides unavailable values instead of presenting them as zero.

The line is stacked into rows — project and Git, the chat name, session meta, then the gauges. It reads `COLUMNS` from Claude Code and folds each row onto as many lines as the width needs, so a narrow terminal in a four-up split stays readable and **never truncates to `…`**.

## Anatomy

Each row is independent, and any element hides when its data is absent.

| Row | Example | Shows |
| --- | --- | --- |
| Project | `◆ demo main ●` | Directory, Git branch, and a dot when the tree has tracked changes |
| Chat name | `my-chat` | The session's custom or AI-generated name (`session_name`) |
| Meta | `Opus 4.8 high │ +124/-18 │ $12.35` | Model and effort, lines added/removed, session cost, and any agent |
| Gauges | `cx ▰▰▱▱▱ 43% │ 5h … ↻2h │ 7d … ↻3d11h` | Context window, plus 5-hour and 7-day rate limits with reset countdowns |

Usage is communicated three ways at once — color, bar fill, and a numeric percentage — so it never depends on color alone.

## Requirements

- [Claude Code](https://claude.com/claude-code) **v2.1.153+** (for width-aware layout via `COLUMNS`)
- `bash` 3.2+ and [`jq`](https://jqlang.org/)
- `git` is optional; the project row falls back gracefully without it

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/gokhangunduz/claurora/main/install.sh | bash
```

Or from a clone:

```bash
git clone https://github.com/gokhangunduz/claurora.git
cd claurora
bash install.sh
```

Restart Claude Code after installing.

The installer copies `claurora.sh` into your Claude config directory, points `statusLine` at it with a 15-second refresh interval, and backs up your settings to `settings.json.claurora-backup` once before making any change. It respects `CLAUDE_CONFIG_DIR` if you set it.

## How it works

Claude Code pipes [status-line JSON](https://code.claude.com/docs/en/statusline) to Claurora on every event — a new message, `/compact`, a permission-mode change — and the 15-second timer keeps the reset countdowns current while the session is idle. The script never calls the network and does not consume API tokens.

## Palette

A softened, dark-terminal palette — colorful but never neon.

| Role | ANSI 256 | Hex |
| --- | ---: | --- |
| Muted labels | `246` | `#949494` |
| Project cyan | `116` | `#87d7d7` |
| Model periwinkle | `147` | `#afafff` |
| Safe green | `114` | `#87d787` |
| Cost and effort gold | `222` | `#ffd787` |
| Warning gold | `221` | `#ffd75f` |
| High orange | `215` | `#ffaf87` |
| Critical coral | `210` | `#ff8787` |

## Development

```bash
shellcheck src/claurora.sh install.sh uninstall.sh tests/*.sh
bash tests/test.sh && bash tests/install.sh
```

Both run in CI on every push. See [CONTRIBUTING.md](CONTRIBUTING.md) for the design constraints (Bash 3.2, one-pass parsing, one opinionated interface).

## Uninstall

```bash
curl -fsSL https://raw.githubusercontent.com/gokhangunduz/claurora/main/uninstall.sh | bash
```

The uninstaller removes only Claurora's status-line entry and script; your backup is left in place.

## Acknowledgements

The implementation follows the current [Claude Code status-line payload](https://code.claude.com/docs/en/statusline). Product ideas were informed by [ccline](https://github.com/akaribrahim/ccline), an MIT-licensed status line; Claurora is a separate implementation with a smaller architecture and a different visual direction.

## License

[MIT](LICENSE) © Gökhan Gündüz
