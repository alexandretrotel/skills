#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
cp "$ROOT/evals/build-agency/fixtures/CLAUDE.md" ./CLAUDE.md
