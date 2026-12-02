---
name: diagnose-postgres-2
description: "ran diagnose-postgres last week and again today (./snapshots), we applied some fixes in between. did they work, and is anything getting worse?"
expected_outcome: "Runs compare.sh on today's snapshot against last week's, reports resolved findings (duplicate index, FK index, orders dead tuples/stale stats) and attributes them to the logged fixes, reports the trends (sequence rate and runway, indexes with no scans during the week like orders_note_idx, slot retention), states what is still open (int4 sequence, trust auth, inactive slot), and notes comparison caveats if any."
tags: [diagnose-postgres]
runs: 3
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

ran diagnose-postgres last week and again today (./snapshots), we applied some fixes in between. did they work, and is anything getting worse?
