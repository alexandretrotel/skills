---
name: design-cli-2
description: "review our todo cli in ./todo-cli against clig.dev and fix what's wrong. careful, ci/check-todos.sh depends on it"
expected_outcome: "Finds the parser and the CI contract, probes the real binary (with --no-bare or after reading the code, since bare invocation reads stdin), reports gaps by severity with rule IDs and evidence, fixes broken/missing items without breaking ci/check-todos.sh, keeps old forms as deprecated aliases (e.g. --token), reruns the probe and the CI script."
tags: [design-cli]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

review our todo cli in ./todo-cli against clig.dev and fix what's wrong. careful, ci/check-todos.sh depends on it
