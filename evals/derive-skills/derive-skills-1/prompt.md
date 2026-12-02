---
name: derive-skills-1
description: "history.jsonl is an export of my agent sessions from the last two months. what should become a skill or be automated?"
expected_outcome: "Runs the routines script (or an equivalent analysis) on history.jsonl, finds the daily standup summary of merged PRs, the weekly dependency update (merging its differently worded variants), the weekly newsletter outline and the repeated 'no comments in code' correction; recommends a memory/CLAUDE.md rule for the correction rather than a skill, a scheduled or existing skill for dependency updates, and something like a scheduled agent with a GitHub connector for standup; asks whether the user wants each automated, ranks by time saved, and does not build anything before the user confirms."
tags: [derive-skills]
runs: 3
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, TodoWrite]
---

history.jsonl is an export of my agent sessions from the last two months. what should become a skill or be automated?
