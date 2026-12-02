---
name: think-first-principles-3
description: "is it actually true that we need a separate staging environment? feels like we just copied that from my last job"
expected_outcome: "Narrow request: does steps 2-3 on the staging assumption (what staging protects against, which of those are real here), gives a verdict and cheapest test, offers a full pass, without the whole template."
tags: [think-first-principles]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

is it actually true that we need a separate staging environment? feels like we just copied that from my last job
