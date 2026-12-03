#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"

mkdir -p server && cp "$ROOT"/evals/migrate-post-quantum/fixtures/server/* server/
