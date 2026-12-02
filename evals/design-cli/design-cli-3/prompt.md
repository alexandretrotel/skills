---
name: design-cli-3
description: "can you add a --json flag to `todo list` in ./todo-cli? want to pipe it into jq"
expected_outcome: "Adds --json to list (stdout only, valid JSON, no color), does it with a proper parser or minimal safe change, keeps the default output unchanged for ci/check-todos.sh, verifies with jq, then briefly lists the other clig.dev gaps it noticed without fixing them unasked."
tags: [design-cli]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

can you add a --json flag to `todo list` in ./todo-cli? want to pipe it into jq
