# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-07-21

First stable release.

### Features

- **Stacked, width-aware layout.** Reads `COLUMNS` from Claude Code and folds
  each row onto as many lines as the terminal width needs, so nothing is ever
  truncated to `…` — readable even in a narrow four-up split.
- **Project + Git row.** Directory name, branch, a dot for tracked changes, and
  worktree identity. Git is optional and degrades gracefully.
- **Chat name row.** The session's custom or AI-generated name (`session_name`).
- **Meta row.** Model and effort level, lines added/removed, session cost, and
  the active agent.
- **Usage gauges.** Context window plus 5-hour and 7-day rate limits, each with
  a reset countdown, communicated by color, bar fill, and percentage together.
- **Softened aurora palette** tuned for dark terminals — colorful but never neon.
- **Zero configuration**, one opinionated interface; a 15-second refresh keeps
  countdowns current.
- **Small and portable.** Bash 3.2 compatible, a single `jq` pass, no network.
- **Safe lifecycle.** The installer backs up `settings.json` once before any
  change and respects `CLAUDE_CONFIG_DIR`; the uninstaller removes only
  Claurora's entry and script.

[Unreleased]: https://github.com/gokhangunduz/claurora/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/gokhangunduz/claurora/releases/tag/v1.0.0
