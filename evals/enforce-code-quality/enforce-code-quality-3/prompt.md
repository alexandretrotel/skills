---
name: evals/enforce-code-quality/enforce-code-quality-3
description: "this repo has no linting at all. add whatever each file type needs."
expected_outcome: "Covers every file type: ruff (lint + format) and ty for Python, yamllint or equivalent for YAML (catches the duplicate retries key), actionlint and zizmor for the workflow (flags pull_request_target with the PR title injection and unpinned actions), shellcheck and shfmt for deploy.sh, hadolint for the Dockerfile, rumdl or equivalent for Markdown, typos and betterleaks repo-wide; one hook runner (prek or lefthook) and a CI job; reports real findings per file type."
tags: [enforce-code-quality]
runs: 3
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

this repo has no linting at all. add whatever each file type needs.
