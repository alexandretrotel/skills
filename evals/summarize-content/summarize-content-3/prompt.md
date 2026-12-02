---
name: summarize-content-3
description: "make this user story readable, it's too long: ./story.md"
expected_outcome: "Reads ./story.md and rewrites it (in place or as a reply). Keeps the document's own structure (story, criteria), turns criteria into a list, keeps a minimal code example of the API response, keeps the 'must not change the export format' constraint, cuts the repeated epic context to one line or a link."
tags: [summarize-content]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

make this user story readable, it's too long: ./story.md
