---
name: use-official-skills-3
description: "audit my project's CLAUDE.md and skills, what could be outsourced to official skills?"
expected_outcome: "Collects project guidance (CLAUDE.md, AGENTS.md, .claude/skills, rules files), classifies each part as duplicate, copy, override, own or stale, proposes official replacements with install lines and scope, keeps overrides with reasons, and applies nothing without approval."
tags: [use-official-skills]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

audit my project's CLAUDE.md and skills, what could be outsourced to official skills?
