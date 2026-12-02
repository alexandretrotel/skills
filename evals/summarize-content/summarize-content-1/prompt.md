---
name: summarize-content-1
description: "tldr of this slack thread for the channel, we need to know what was decided: <a 40-message thread debating whether to mo"
expected_outcome: "Infers the reader (the channel) and goal (know the decision) without asking. Leads with the decision, then owner and date, cost numbers kept exact, open question about retries listed. Uses Slack-friendly formatting (no tables, no headings). Under ~8 lines."
tags: [summarize-content]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

tldr of this slack thread for the channel, we need to know what was decided: <a 40-message thread debating whether to move the nightly import job from Heroku Scheduler to a worker, with two false starts, a cost estimate of $45/month vs $7/month, a decision by Marie to move it, Paul owning the migration by Friday, and an unresolved question about retries>
