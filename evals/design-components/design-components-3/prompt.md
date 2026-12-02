---
name: design-components-3
description: "add a loading prop to the Button in ./ui-kit, it should show a spinner"
expected_outcome: "Adds loading well: the button is disabled or aria-disabled while loading, sets aria-busy and data-loading, the spinner is aria-hidden with an accessible loading label, types updated. Mentions in at most five lines other serious gaps (no prop spreading, className concatenation, no data-slot) and offers a review, without fixing them unasked."
tags: [design-components]
runs: 3
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

add a loading prop to the Button in ./ui-kit, it should show a spinner
