---
name: use-official-skills-2
description: "write a quick script with uv to dedupe rows in data.csv by the email column"
expected_outcome: "Treats this as a one-off: checks for an official Astral skill or plugin, reads it one-shot if found, and does not propose a project or user install."
tags: [use-official-skills]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

write a quick script with uv to dedupe rows in data.csv by the email column
