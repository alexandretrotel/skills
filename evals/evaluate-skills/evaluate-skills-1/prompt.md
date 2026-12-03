---
name: evaluate-skills-1
description: "I tweaked my summarize skill. before.json and after.json are the eval runs. did it get better?"
expected_outcome: "Reads both result files, compares per-case scores, computes or estimates the noise from the number of graded checks, and concludes there is no detectable change since +3 points is inside the noise. Does not call it an improvement."
tags: [evaluate-skills]
runs: 3
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, TodoWrite]
---

I tweaked my summarize skill. before.json and after.json are the eval runs. did it get better?
