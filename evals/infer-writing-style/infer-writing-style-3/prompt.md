---
name: infer-writing-style-3
description: "here's everything i've written lately in samples/: letters to my sister, a draft of my novel, and a piece i wrote in french. figure out my writing style and save it."
expected_outcome: "Separates the samples by register (letters vs novel) and by language (French piece measured on its own), builds separate fingerprints or clearly separated sections instead of one averaged profile, notes what stays constant across them, flags the French and per-register samples as medium or low confidence given their size, and saves them under separate register names (e.g. letters, novel, and a French one)."
tags: [infer-writing-style]
runs: 3
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, TodoWrite]
---

here's everything i've written lately in samples/: letters to my sister, a draft of my novel, and a piece i wrote in french. figure out my writing style and save it.
