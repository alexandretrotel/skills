#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
bash "$ROOT/evals/clean-git/fixture.sh"
