---
name: design-cli-1
description: "i want a little cli to manage my dotfiles symlinks. commands like link, unlink, status. python, stdlib only is fine. put"
expected_outcome: "Writes an interface spec first (commands, flags, output, exit codes, config, safety, examples), then implements with argparse: standard flags, examples-first help, stdout/stderr split, exit codes, --dry-run and --force for link/unlink, color off when not a TTY or NO_COLOR, XDG config, --json for status. Verifies by running it and the probe script."
tags: [design-cli]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

i want a little cli to manage my dotfiles symlinks. commands like link, unlink, status. python, stdlib only is fine. put it in ./dotlink
