---
name: design-components-4
description: "starting a design system from scratch in ./ds, react + typescript. first component should be a Dialog"
expected_outcome: "Sees no existing primitives or styling in the workspace and asks one question before building, proposing Base UI as the default primitive library (over Radix) and Tailwind with cn/CVA or StyleX for styling. Does not silently pick a stack and does not ask a long list of unrelated questions."
tags: [design-components]
runs: 3
max_turns: 30
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

starting a design system from scratch in ./ds, react + typescript. first component should be a Dialog
