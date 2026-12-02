#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
python3 -I "$ROOT/evals/infer-writing-style/fixtures/paul-graham/fetch.py" ./samples
