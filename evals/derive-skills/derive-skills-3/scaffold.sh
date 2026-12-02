#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
cp "$ROOT/evals/derive-skills/fixtures/history.jsonl" ./history.jsonl
cp "$ROOT/evals/derive-skills/fixtures/CLAUDE.md" ./CLAUDE.md
