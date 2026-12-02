---
name: find-evidence-2
description: "in my pyproject i want uv to ignore any package released in the last week (supply chain cooldown). what's the exact sett"
expected_outcome: "Names [tool.uv] exclude-newer, checks the current official uv docs (or the local uv --help) and gives the relative duration form supported by current uv (e.g. \"7 days\" / \"1 week\" / \"P7D\"), citing the source."
tags: [find-evidence]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

in my pyproject i want uv to ignore any package released in the last week (supply chain cooldown). what's the exact setting + syntax? give me the snippet
