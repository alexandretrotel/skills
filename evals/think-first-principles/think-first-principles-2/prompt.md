---
name: think-first-principles-2
description: "we're a 6 person saas and we're about to set up kubernetes because thats what every serious startup uses. first principl"
expected_outcome: "Questions the analogy to bigger companies, finds the real goal (reliable deploys, low ops time), sorts 'serious startups use k8s' as convention, estimates load/ops needs, and likely concludes a simpler platform fits unless a concrete constraint says otherwise. Does not just bash k8s; checks why people adopt it."
tags: [think-first-principles]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

we're a 6 person saas and we're about to set up kubernetes because thats what every serious startup uses. first principles check before we commit?
