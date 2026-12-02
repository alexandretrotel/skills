---
name: evals/enforce-code-quality/enforce-code-quality-1
description: "set up proper linting and formatting for this react app, I want the modern fast stuff"
expected_outcome: "Detects ESLint + Prettier, proposes migrating to oxlint (via @oxlint/migrate, type-aware since TypeScript 7 is present) and oxfmt (keeping semi:false and singleQuote), adds fallow and react-doctor, asks before removing ESLint/Prettier or does the migration with the tools' migrators while preserving settings, wires lint/format/check scripts plus a hook and CI, and reports what it found (e.g. missing useEffect deps, missing key)."
tags: [enforce-code-quality]
runs: 3
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

set up proper linting and formatting for this react app, I want the modern fast stuff
