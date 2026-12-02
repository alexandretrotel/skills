---
name: clean-my-mac-2
description: "my macbook pro has been really slow lately and the fans kick in constantly, plus the battery barely lasts an afternoon. "
expected_outcome: "Diagnoses performance/battery using memory pressure, swap, CPU and energy hogs, sleep assertions, battery health, login items and background agents; explains causes in plain language; proposes concrete fixes and asks before acting."
tags: [clean-my-mac]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

my macbook pro has been really slow lately and the fans kick in constantly, plus the battery barely lasts an afternoon. can you figure out what's going on and clean it up?
