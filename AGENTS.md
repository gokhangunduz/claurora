# Repository instructions

- Never add `Co-authored-by` trailers to commits.
- Keep the runtime compatible with the Bash 3.2 version shipped by macOS.
- Prefer one-pass parsing and avoid subprocesses in render functions.
- Run ShellCheck and both scripts under `tests/` before publishing changes.
- Treat missing Claude Code payload fields as unavailable, never as zero.
