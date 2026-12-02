---
name: think-first-principles-1
description: "our e2e test suite takes 45 min on CI and everyone says that's just how playwright is at our size (~1200 tests, monorepo"
expected_outcome: "Restates the goal as fast, trustworthy feedback on a change, lists assumptions (every PR runs every test, e2e is the right layer, serial setup), sorts them, estimates a floor with arithmetic, rebuilds 2-3 options (affected-only, sharding, pushing tests down a layer), recommends one with a cheap experiment."
tags: [think-first-principles]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

our e2e test suite takes 45 min on CI and everyone says that's just how playwright is at our size (~1200 tests, monorepo, nextjs + 3 packages). can you think about this from first principles? i don't want 'buy bigger runners'
