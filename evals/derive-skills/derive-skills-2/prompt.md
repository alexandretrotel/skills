---
name: derive-skills-2
description: "i don't have any agent history yet. what in my week could i automate?"
expected_outcome: "Does not invent routines; interviews the user in at most two short rounds about a typical workday, weekly tasks and periodic check-ups, offering examples so answers are easy, and explains it will then check which ones they actually want automated."
tags: [derive-skills]
runs: 3
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, TodoWrite]
---

i don't have any agent history yet. what in my week could i automate?
