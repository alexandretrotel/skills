---
name: discover-solutions-5
description: "landscape.md has the options for background jobs. we're a 40-person fintech on AWS (ECS + Aurora Postgres), ~3k jobs/sec at peak, multi-step payment flows that must survive restarts, SOC 2, two platform engineers. what are our top 3?"
expected_outcome: "Profiles a regulated AWS fintech with high throughput, durable multi-step flows and a small platform team; ranks a durable workflow engine (managed Temporal Cloud or similar) and/or managed SQS above Postgres-backed queues; Postgres queue dropped or ranked low because of throughput and vacuum pressure; each of the top 3 has fit, cost, risk, wrong-if and first test; verifies deciding facts (e.g. Temporal Cloud SOC 2, SQS limits) with sources."
tags: [discover-solutions]
runs: 3
max_turns: 60
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

landscape.md has the options for background jobs. we're a 40-person fintech on AWS (ECS + Aurora Postgres), ~3k jobs/sec at peak, multi-step payment flows that must survive restarts, SOC 2, two platform engineers. what are our top 3?
