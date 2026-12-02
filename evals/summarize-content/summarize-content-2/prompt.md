---
name: summarize-content-2
description: "summarize this article for me, I'll decide if we adopt it: <a 2,000-word blog post introducing a new caching layer, with"
expected_outcome: "Bottom line first framed for an adopt/don't-adopt decision, benchmark numbers exact including the write regression, multi-region limitation kept, migration steps as a numbered list or one line, company history dropped."
tags: [summarize-content]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

summarize this article for me, I'll decide if we adopt it: <a 2,000-word blog post introducing a new caching layer, with benchmarks (p95 latency 180ms -> 40ms on reads, writes 5% slower), a migration guide in 6 steps, a limitation that it doesn't support multi-region, and three paragraphs of company history>
