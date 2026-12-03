#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
cp "$ROOT/evals/discover-solutions/fixtures-choose-solution/landscape.md" ./landscape.md
