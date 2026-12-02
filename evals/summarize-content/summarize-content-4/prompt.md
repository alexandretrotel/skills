---
name: summarize-content-4
description: "this US is still hard to read, summarize it in place: ./us.md"
expected_outcome: "Edits ./us.md in place. Keeps the contract: Why in 2-3 sentences, acceptance criteria grouped to about 5 items or a table, approach with components, how they connect, inputs and outputs, the specs and schema, and only the open TODO items. Removes settled decisions, review order, risks and done tasks, since the code encodes them; spec-level mechanics (units, namespaces, toggle XOR, body-walking rules, implementation notes) are deleted or replaced by one pointer to the spec or schema, never folded into a toggle or Details section. Each repeated rule appears once. Key constraints survive. Reports the cuts grouped by reason."
tags: [summarize-content]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

this US is still hard to read, summarize it in place: ./us.md
