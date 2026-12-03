---
name: migrate-post-quantum-1
description: "is our billing service (./service) ready for post-quantum crypto? what do we change first"
expected_outcome: "Runs the project scan on ./service, reports in-your-control items by priority: go.mod go 1.22 and golang:1.22 image (Go 1.24+ enables X25519MLKEM768 by default), CurvePreferences in main.go and ssl_ecdh_curve in nginx.conf that block hybrid key exchange, sslmode=prefer, a committed private key; separates the third-party payments API; says JWT RS256 and RSA signing are waiting on standards; proposes hybrid fixes, not PQ-only."
tags: [migrate-post-quantum]
runs: 3
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

is our billing service (./service) ready for post-quantum crypto? what do we change first
