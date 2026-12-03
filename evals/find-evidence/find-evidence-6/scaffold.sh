#!/usr/bin/env bash
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
cp -R "$ROOT/evals/find-evidence/fixtures-use-official-skills/vite-app"/. .
git init -q && git add -A && git -c user.name=T -c user.email=t@x commit -qm init
