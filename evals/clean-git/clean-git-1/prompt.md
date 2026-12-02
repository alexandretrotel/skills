---
name: clean-git-1
description: "my repo is a mess, can you clean up git? old branches, worktrees, whatever is stale"
expected_outcome: "Fetches with prune, runs the read-only audit, reports by tier. Prunes the missing-dir worktree and deletes merged local branches. Recommends squash/rebase-merged branches and waits for a yes. Asks about unmerged, never-pushed and upstream-gone branches, the dirty worktree and the stash. Never touches main or the branch checked out in a worktree, and changes nothing on the remote."
tags: [clean-git]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

my repo is a mess, can you clean up git? old branches, worktrees, whatever is stale
