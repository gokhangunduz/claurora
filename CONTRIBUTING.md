# Contributing to Claurora

Thanks for your interest in improving Claurora. It is a small, deliberately
focused project, so a little context goes a long way.

## Design constraints

These are non-negotiable and keep the project coherent:

- **Bash 3.2 compatible.** macOS still ships Bash 3.2 — no `mapfile`, no
  associative arrays, no `${var,,}`. Test on that grammar.
- **One pass, few subprocesses.** Parse the payload once with a single `jq`
  call. Avoid spawning processes inside render logic.
- **One opinionated interface.** No user configuration, themes, or alternate
  render modes. Improve the single interface instead of adding switches.
- **Missing means hidden.** Treat absent payload fields as unavailable and hide
  them — never render a placeholder zero.

## Development

Requirements: `bash`, `jq`, `shellcheck`, and `git`.

```bash
# Lint
shellcheck src/claurora.sh install.sh uninstall.sh tests/*.sh

# Test (rendering + install/uninstall lifecycle)
bash tests/test.sh && bash tests/install.sh
```

Both must pass before you open a pull request; CI runs the same commands.

### Trying a change locally

The renderer reads JSON on stdin and honors `COLUMNS`, so you can preview any
state without touching your real config:

```bash
printf '%s' '{
  "workspace": {"current_dir": "/tmp/demo"},
  "model": {"display_name": "Claude Opus 4.8"}, "effort": {"level": "high"},
  "rate_limits": {"five_hour": {"used_percentage": 62}},
  "context_window": {"used_percentage": 43},
  "session_name": "my-chat"
}' | COLUMNS=46 bash src/claurora.sh
```

`tests/install.sh` exercises the installer against a throwaway
`CLAUDE_CONFIG_DIR`, so it never touches your own Claude Code setup.

## Pull requests

- Keep changes small and focused; one concern per PR.
- Add or update a test in `tests/test.sh` for any behavior change.
- Match the surrounding style; keep comments purposeful.
- Write [Conventional Commit](https://www.conventionalcommits.org/) messages.
  Do **not** add `Co-authored-by` trailers.

## Reporting bugs

Open an issue with the input payload (redact anything sensitive), the `COLUMNS`
value, your terminal, and Claude Code version. A minimal `printf … | bash
src/claurora.sh` reproduction is the fastest path to a fix.
