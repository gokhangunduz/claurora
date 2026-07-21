# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- Width-aware layout: the status line reads `COLUMNS` and folds each row onto
  as many lines as the terminal width needs, so it never truncates to `…`.
- Stacked rows with fixed breaks — project + Git, chat name, session meta, and
  the usage gauges — for a predictable vertical order.
- Reset countdowns on the 5-hour and 7-day rate-limit gauges.

### Changed

- Softened the palette from near-neon tones to a calmer mid-tone aurora.
- Reordered the gauge row to `cx · 5h · 7d` and placed edits before cost.
- Lowered the refresh interval from 60s to 15s so countdowns stay current.

[Unreleased]: https://github.com/gokhangunduz/claurora/commits/main
