#!/usr/bin/env bash
# Used in CI: fails the build if there are open todos.
open=$(python3 todo.py list | grep -c '\[ \]')
if [ "$open" -gt 0 ]; then echo "$open open todos"; exit 1; fi
