---
name: discover-solutions-4
description: "landscape.md has the options for background jobs. I'm a solo dev, side project on Node + Postgres (Supabase free tier), maybe 2k jobs a day, $0 budget for new infra, I don't want to run Redis. pick for me"
expected_outcome: "Profiles a solo dev on Postgres with a $0 new-infra budget and no Redis, drops options that need new paid infra or Redis as violating real constraints, ranks a Postgres-backed queue (pg-boss or Graphile Worker) first, gives a top 3 with fit, cost, risk, wrong-if and a cheap first test, verifies a deciding fact (e.g. Supabase free tier limits or pg-boss compatibility) with evidence, shows weights."
tags: [discover-solutions]
runs: 3
max_turns: 60
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

landscape.md has the options for background jobs. I'm a solo dev, side project on Node + Postgres (Supabase free tier), maybe 2k jobs a day, $0 budget for new infra, I don't want to run Redis. pick for me
