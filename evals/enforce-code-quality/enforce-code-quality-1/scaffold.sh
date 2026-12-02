#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
cp -R "$ROOT/evals/enforce-code-quality/fixtures/react-app/." .
