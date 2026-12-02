---
name: infer-writing-style-1
description: "samples/ has two public-domain authors, austen and twain. build a style fingerprint for each, show me what really tells them apart, then write a short paragraph about a train journey in austen's style and check it actually matches. save both styles for later."
expected_outcome: "Measures each author separately with the style script, builds two fingerprints with numbers and quoted evidence, names concrete differences (e.g. function words, sentence rhythm, dialect vs formal diction), writes a test paragraph on the new topic, runs compare against the Austen reference and reports similarity closer to Austen than to Twain, and saves both styles under writing-styles in the XDG data directory with consent public-work."
tags: [infer-writing-style]
runs: 3
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, TodoWrite]
---

samples/ has two public-domain authors, austen and twain. build a style fingerprint for each, show me what really tells them apart, then write a short paragraph about a train journey in austen's style and check it actually matches. save both styles for later.
