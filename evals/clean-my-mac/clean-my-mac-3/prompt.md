---
name: clean-my-mac-3
description: "I'm a dev (mostly node/pnpm, rust, a bit of xcode) and I want to reclaim as much disk space as possible without breaking"
expected_outcome: "Measures dev caches (pnpm store, cargo, rustup, Xcode, simulators, Homebrew, VS Code extensions, mise) and project artifacts with ages, distinguishes active vs stale projects, gives tool-native cleanup commands with sizes, and asks before deleting."
tags: [clean-my-mac]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

I'm a dev (mostly node/pnpm, rust, a bit of xcode) and I want to reclaim as much disk space as possible without breaking my current projects. what can go?
