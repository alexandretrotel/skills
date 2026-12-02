---
name: derive-skills-3
description: "look at history.jsonl and tell me what you'd automate for me"
expected_outcome: "Reads CLAUDE.md, finds the recurring tasks, and keeps the Friday newsletter manual because the user enjoys writing it (offering at most help with the outline or gathering inputs), while prioritizing dependency updates and standup prep, which the user dislikes."
tags: [derive-skills]
runs: 3
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, TodoWrite]
---

look at history.jsonl and tell me what you'd automate for me
