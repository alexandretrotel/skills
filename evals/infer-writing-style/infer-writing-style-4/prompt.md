---
name: infer-writing-style-4
description: "samples/ has my posts from the last year. write a post announcing that tinyshipper now supports CSV import, in my voice, and save my style so you can do this again."
expected_outcome: "Builds a social-register fingerprint from the posts (lowercase openers, one idea per line, short lines, emoji and #buildinpublic, concrete numbers, self-deprecating humor, threads numbered 1/), flags that ~840 words is a thin sample, writes the announcement following those habits, checks it with the compare command, and saves the style under writing-styles with a social register."
tags: [infer-writing-style]
runs: 3
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, TodoWrite]
---

samples/ has my posts from the last year. write a post announcing that tinyshipper now supports CSV import, in my voice, and save my style so you can do this again.
