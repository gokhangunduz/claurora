# Claurora

A luminous, compact status line for Claude Code.

```text
◆ demo main
my-chat
Opus 4.8 high │ +124/-18 │ $12.35
cx ▰▰▱▱▱ 43% │ 5h ▰▰▰▱▱ 62% ↻2h │ 7d ▰▰▰▰▱ 81% ↻3d11h
```

Claurora favors one polished interface over a collection of duplicated renderers. It parses Claude Code's payload once, performs at most one optional Git call, and hides unavailable values instead of presenting them as zero.

The status line is stacked into rows — project and Git, then the chat name, then session meta (model, edits, cost), then the context and rate-limit gauges. It reads `COLUMNS` from Claude Code and folds each row onto as many lines as the width needs, so a narrow terminal in a four-up split stays readable and never truncates to `…`.

## Highlights

- Model and live effort level
- Five-hour and seven-day usage with reset countdowns
- Color-graded context gauge
- Git branch, tracked-change indicator, and worktree identity
- Session cost, edit counts, agent, and session name
- Width-aware layout that folds instead of truncating
- Zero configuration and one opinionated interface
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

Claurora uses a 15-second refresh interval so the reset countdowns stay current. The installer creates `~/.claude/settings.json.claurora-backup` once and removes active `ccline` files after Claurora is configured successfully.

## Aurora palette

Claurora uses a softened, dark-terminal palette — colorful but never neon — with redundant state cues: usage is communicated by color, bar fill, and a numeric percentage rather than color alone.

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

The uninstaller removes only Claurora's Claude Code status-line entry and script.

## License

MIT
