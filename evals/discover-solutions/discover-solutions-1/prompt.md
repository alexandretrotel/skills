---
name: discover-solutions-1
description: "what are the ways people run background jobs in node apps these days? want the full picture before we pick one"
expected_outcome: "Maps approach families (Redis-backed queues like BullMQ, Postgres-backed queues like pg-boss/Graphile Worker, managed queues like SQS/Cloud Tasks, durable workflow engines like Temporal/Inngest/Trigger.dev, cron/serverless schedulers), with named users, failure modes, maturity and evidence grades, from docs, engineering blogs, postmortems and community threads; sorted by evidence/adoption; disagreements (Redis vs Postgres queues), sources with dates; no single pick."
tags: [discover-solutions]
runs: 3
max_turns: 60
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

what are the ways people run background jobs in node apps these days? want the full picture before we pick one
