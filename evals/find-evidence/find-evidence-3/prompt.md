---
name: find-evidence-3
description: "what VAT rates apply in france right now? i need the exact list for an invoice template"
expected_outcome: "Lists the four French VAT rates (20%, 10%, 5.5%, 2.1%) with what they apply to, cites an official French government source, and dates the claim."
tags: [find-evidence]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

what VAT rates apply in france right now? i need the exact list for an invoice template
