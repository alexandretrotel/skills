---
name: migrate-post-quantum-2
description: "i've been tracking my post-quantum migration, snapshots are in ./pq-state. what changed since last month and what's left?"
expected_outcome: "Runs compare.sh on the newest snapshot (or both files), reports overall 14% to 42%, migrated SSH client, node and the payments vendor, the python regression (pyenv 3.11 linked OpenSSL 3.0), the new classical metrics-saas endpoint, WireGuard gone from the scan (asks whether removed or just not detected), the logged fixes, what's left by priority with the db.internal host and age keys, and the NIST 2030/2035 deadlines."
tags: [migrate-post-quantum]
runs: 3
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

i've been tracking my post-quantum migration, snapshots are in ./pq-state. what changed since last month and what's left?
