---
name: evaluate-skills-3
description: "give me the exact command to check whether my plugin in ./ actually helps, for the clean-git cases only. cap it at 15 dollars"
expected_outcome: "Gives one claude plugin eval command with the default with/without ablation kept, at least 3 runs, pinned --model and --judge-model, --max-cost-usd 15, and --case or --tag selecting clean-git. No brace globs."
tags: [evaluate-skills]
runs: 3
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, TodoWrite]
---

give me the exact command to check whether my plugin in ./ actually helps, for the clean-git cases only. cap it at 15 dollars
