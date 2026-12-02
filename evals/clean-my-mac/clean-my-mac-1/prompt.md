---
name: clean-my-mac-1
description: "clean my mac"
expected_outcome: "Full read-only audit across every area (memory, CPU, battery, disk, caches, dev tools, Homebrew, apps, login items/background, user files, updates), a prioritized report with measured sizes and risk tiers, exact commands, and a request for approval before cleaning anything."
tags: [clean-my-mac]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

clean my mac
