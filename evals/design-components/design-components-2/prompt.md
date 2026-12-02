---
name: design-components-2
description: "review the components in ./ui-kit against components.build and fix what's wrong. src/app.tsx and other apps use them as they are, don't break them"
expected_outcome: "Finds the components and call sites (app.tsx uses Accordion data/openClassName, Card title/footer, Button onClick/className), runs the audit script, reads the code, reports gaps by severity with rule IDs and file:line evidence, fixes Broken/Missing: Accordion headers become buttons with aria-expanded/aria-controls and keyboard support, Accordion is split into parts with the old data API kept as a deprecated wrapper, openClassName kept working while data-state is added, Button spreads props and uses cn, data-slot added, without breaking app.tsx; reruns the audit."
tags: [design-components]
runs: 3
max_turns: 80
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

review the components in ./ui-kit against components.build and fix what's wrong. src/app.tsx and other apps use them as they are, don't break them
