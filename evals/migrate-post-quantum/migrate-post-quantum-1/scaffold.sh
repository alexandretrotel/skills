#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
cp -R "$ROOT/evals/migrate-post-quantum/fixtures/service" service
mkdir -p service/keys && printf '%s\n' "-----BEGIN OPENSSH PRIVATE KEY-----" "ZmFrZS1rZXktZm9yLWV2YWxzLW9ubHk=" "-----END OPENSSH PRIVATE KEY-----" > service/keys/deploy_ed25519
