---
name: evals/enforce-code-quality/enforce-code-quality-2
description: "add linting to this rust workspace, strict but not annoying"
expected_outcome: "Adds [workspace.lints] in the root Cargo.toml (clippy pedantic with priority -1 plus targeted allows, unwrap_used and similar as deny, no warn levels) with lints.workspace = true in each crate, sets CI to cargo fmt --check and cargo clippy --workspace --all-targets -- -D warnings, adds cargo-deny, cargo-shear (flags unused serde in core) and tombi for TOML, and reports the clippy findings such as the unwrap in parse."
tags: [enforce-code-quality]
runs: 3
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

add linting to this rust workspace, strict but not annoying
