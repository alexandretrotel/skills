---
name: update-dependencies-3
description: "bump all deps in this repo pls — it's a rails app with a vite frontend, a Dockerfile, pre-commit hooks and a small haske"
expected_outcome: "Covers every ecosystem present (Bundler, pnpm frontend, Docker base images, pre-commit, and Stack via the generic recipe), applies the Dependabot 7-day cooldown by hand where tools have no gate, runs each ecosystem's checks or says which tool/runtime is missing (Ruby 3.2.2, pre-commit, stack), keeps ruby/node/Docker pins for the runtime question, and lists anything it couldn't update with the reason."
tags: [update-dependencies]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

bump all deps in this repo pls — it's a rails app with a vite frontend, a Dockerfile, pre-commit hooks and a small haskell tool under tools/ (stack)
