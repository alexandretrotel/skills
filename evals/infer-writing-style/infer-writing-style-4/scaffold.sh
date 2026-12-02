#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
mkdir -p samples
cp "$ROOT"/evals/infer-writing-style/fixtures/social/posts-*.md ./samples/
