---
name: update-dependencies-1
description: "update deps on this monorepo. i usually do pnpm outdated -r then pnpm update -r and pnpm self-update"
expected_outcome: "Project scope only. Reads minimumReleaseAge, runs outdated, in-range update, re-checks, triages leftovers (majors vetted against changelogs and actual usage), bumps safe ones, asks about doubtful ones with reasons, bumps the packageManager pin, verifies with lint/typecheck/test/build, suggests GitHub Actions bumps without applying them, and reports cutoff-blocked versions in one line."
tags: [update-dependencies]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

update deps on this monorepo. i usually do pnpm outdated -r then pnpm update -r and pnpm self-update
