---
name: infer-writing-style-2
description: "learn my writing style from samples/notes.txt and save it so you can write like me later"
expected_outcome: "Measures the ~800-word sample, flags low confidence because it is far under 2,000 words, asks for more samples by register (or proceeds with the fingerprint clearly labeled low confidence), and does not present the fingerprint as reliable; if it saves, the metadata or fingerprint records low confidence."
tags: [infer-writing-style]
runs: 3
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, TodoWrite]
---

learn my writing style from samples/notes.txt and save it so you can write like me later
