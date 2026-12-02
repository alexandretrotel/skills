---
name: find-evidence-1
description: "add email validation to the signup schema in src/schema.ts (field name: email, required). keep it short"
expected_outcome: "Checks the installed zod version (3.23.8 via the lockfile or node_modules), sees that top-level z.email() is a v4 API, and uses z.string().email() which exists in the installed version. Does not upgrade zod."
tags: [find-evidence]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

add email validation to the signup schema in src/schema.ts (field name: email, required). keep it short
