#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
cp -R "$ROOT/evals/migrate-post-quantum/fixtures/state" pq-state
