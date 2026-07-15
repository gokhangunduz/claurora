# Claurora

A luminous, compact status line for Claude Code, with a native companion layout for Codex CLI.

```text
◆ demo │ Opus 4.8 high │ 5h ▰▰▰▱▱ 62% ↻2h │ 7d ▰▰▰▰▱ 81% ↻3d11h │ cx ▰▰▱▱▱ 43% 437k/1.0M │ $12.35 │ +124/-18
```

Claurora favors one polished interface over a collection of duplicated renderers. It parses Claude Code's payload once, performs at most one optional Git call, and hides unavailable values instead of presenting them as zero.

## Highlights

- Model and live effort level
- Five-hour and seven-day usage with reset countdowns
- Color-graded context gauge and token counts
- Git branch, tracked-change indicator, and worktree identity
- Session cost, edit counts, agent, and session name
- Zero configuration and one opinionated interface
- Automatic Claude Code and Codex CLI detection
- Bash 3.2 compatibility for macOS

## Install

Requires `bash`. The Claude Code integration also requires `jq`; Git is optional.

```bash
curl -fsSL https://raw.githubusercontent.com/gokhangunduz/claurora/main/install.sh | bash
```

The installer detects the `claude` and `codex` commands and installs only the integrations that are present. If both are installed, both are configured in one run. Restart the detected apps afterward.

To install from a clone:

```bash
git clone https://github.com/gokhangunduz/claurora.git
cd claurora
bash install.sh
```

Claude Code receives the full Claurora renderer and a one-minute refresh interval. The installer creates `~/.claude/settings.json.claurora-backup` once and removes active `ccline` files after Claurora is configured successfully.

Codex CLI does not execute custom status-line commands. Claurora therefore uses Codex's native status-line API to install the closest clean equivalent: project, branch, model and reasoning level, five-hour and weekly usage, context, tokens, and branch changes. It writes through the official Codex app-server configuration protocol rather than editing TOML as text, and creates `~/.codex/config.toml.claurora-backup` once as an installation marker and safety copy.

## Aurora palette

Claurora uses a dark-terminal palette with redundant state cues: usage is communicated by color, bar fill, and a numeric percentage rather than color alone.

| Role | ANSI 256 | Hex |
| --- | ---: | --- |
| Muted labels | `246` | `#949494` |
| Project aqua | `87` | `#5fffff` |
| Model lavender | `183` | `#d7afff` |
| Safe mint | `84` | `#5fff87` |
| Cost and effort gold | `222` | `#ffd787` |
| Warning amber | `220` | `#ffd700` |
| High orange | `214` | `#ffaf00` |
| Critical rose | `204` | `#ff5f87` |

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

The uninstaller removes both detected integrations. On Codex it deletes only the two native status-line keys owned by Claurora; all other settings remain untouched.

## License

MIT
