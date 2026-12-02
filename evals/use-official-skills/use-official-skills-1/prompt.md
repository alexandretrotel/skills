---
name: use-official-skills-1
description: "in this next.js app add a parallel route for /dashboard with a streaming loading state"
expected_outcome: "Lists the tools the task touches (Next.js, React), looks for official skills (session, shipped in node_modules, then vercel-labs/agent-skills), loads Vercel's React/Next guidance one-shot, and suggests project scope since Next is a dependency used daily. Does not install anything without asking."
tags: [use-official-skills]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

in this next.js app add a parallel route for /dashboard with a streaming loading state
