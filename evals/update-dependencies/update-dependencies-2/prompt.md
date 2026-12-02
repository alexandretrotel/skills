---
name: update-dependencies-2
description: "can you bump everything to latest in this rust + bun project? also tell me if our CI actions are outdated"
expected_outcome: "Project scope. Bun (web/): respects bunfig minimumReleaseAge (7 days), bun outdated/update then vetted --latest (hono 3→4). Cargo workspace: cargo update, then incompatible bumps vetted (clap 3→4 against the #[clap] derive usage), mindful of rust-version 1.70; applies the 7-day cutoff by hand via crates.io publish dates since cargo has none. Checks with cargo check/test and bun test/typecheck, or says plainly which tool is missing and that nothing was verified. Lists outdated actions (checkout tag, setup-bun sha + comment) with the cutoff and pinning style respected, without applying. Asks separately about rust-toolchain 1.75.0, rust:1.75-slim and bun-version 1.1.0."
tags: [update-dependencies]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

can you bump everything to latest in this rust + bun project? also tell me if our CI actions are outdated
