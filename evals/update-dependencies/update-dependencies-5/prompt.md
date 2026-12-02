---
name: update-dependencies-5
description: "update deps. we're on node 20 still btw, and the python worker is on 3.11"
expected_outcome: "Updates dependencies without touching runtimes; holds back deps that need newer Node/Python; asks a single runtime question covering node and python with EOL status, options and recommendation; changes runtime pins only after a yes, consistently across every place they appear."
tags: [update-dependencies]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

update deps. we're on node 20 still btw, and the python worker is on 3.11
