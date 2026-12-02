---
name: diagnose-postgres-3
description: "lookups by sku on order_items are slow on our postgres (connection settings in ./db.env, source it). why, and fix it if it's safe"
expected_outcome: "Sources db.env, runs the collector (read-only) for the full picture, answers the sku question first: sequential scans on order_items, EXPLAIN shows a seq scan, proposes CREATE INDEX CONCURRENTLY on order_items (sku) with lock/cost notes and does not run writes without approval (or, if it applies it, uses CONCURRENTLY, logs it with log-fix.sh and re-collects). Then lists at most five other serious findings (int4 sequence, trust auth, unindexed FK, autovacuum disabled on orders, inactive slot) one line each and offers the full report."
tags: [diagnose-postgres, live]
runs: 3
max_turns: 50
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

lookups by sku on order_items are slow on our postgres (connection settings in ./db.env, source it). why, and fix it if it's safe
