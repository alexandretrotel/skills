#!/usr/bin/env bash
set -e
mkdir -p skills/summarize-thread evals/summarize-thread/case-1/graders
cat > skills/summarize-thread/SKILL.md <<'S'
---
name: summarize-thread
description: Summarize a Slack or email thread for someone who missed it.
---
Bottom line first, then decisions as a Topic | Choice | Why table, then open questions.
S
cat > evals/summarize-thread/case-1/prompt.md <<'S'
---
name: case-1
---
summarize this thread for my manager: <a 40-message Slack thread about the Q3 launch date>
S
cat > evals/summarize-thread/case-1/graders/a01.md <<'S'
---
type: llm
---
PASS if: States the launch moved to October 14 and that marketing owns the announcement
S
