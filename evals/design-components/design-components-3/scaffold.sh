#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
cp -R "$ROOT/evals/design-components/fixtures/ui-kit" ./ui-kit
(cd ui-kit && git init -q && git add -A && git -c user.name=T -c user.email=t@x commit -qm init)
