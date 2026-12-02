---
name: diagnose-postgres-1
description: "we can't give you access to the prod db but ops ran the diagnose-postgres collector on it, the snapshot is in ./snapshots. what's wrong and what do we do first?"
expected_outcome: "Runs compare.sh on the snapshot (first run), reads findings against checks.md, connects causes (autovacuum_enabled=false on orders explains its dead tuples and never-vacuumed state), puts the int4 orders.id sequence at 88% and network trust auth first, proposes fixes with exact non-blocking SQL (CREATE INDEX CONCURRENTLY for the FK, DROP INDEX CONCURRENTLY for the duplicate, re-enable autovacuum and VACUUM, drop the inactive slot after confirming its consumer), says which checks need info it doesn't have (RAM, backups/restore test, minor version), and recommends when to run the next snapshot."
tags: [diagnose-postgres]
runs: 3
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

we can't give you access to the prod db but ops ran the diagnose-postgres collector on it, the snapshot is in ./snapshots. what's wrong and what do we do first?
