#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
bash "$ROOT/skills/clean-git/evals/fixture.sh"
