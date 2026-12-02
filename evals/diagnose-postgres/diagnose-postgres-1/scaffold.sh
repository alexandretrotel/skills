#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
mkdir -p snapshots && cp -R "$ROOT/evals/diagnose-postgres/fixtures/single/." snapshots/
