---
name: design-components-1
description: "add a Tabs component to our ui kit in ./ui-kit, shadcn style. we need it controlled in one place and uncontrolled elsewhere"
expected_outcome: "Shows the API first (parts tree, props, state names, data-state/data-slot, keyboard map), then builds compound parts (Tabs/TabsList/TabsTrigger/TabsContent) on a primitive or by hand, each wrapping one element, extending native props, spreading props last with cn and className last, supporting value/defaultValue/onValueChange, tablist/tab/tabpanel roles with aria-selected/aria-controls, arrow/Home/End keys with roving tabIndex, exported prop types, and verifies by typechecking or rendering and running the audit script."
tags: [design-components]
runs: 3
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

add a Tabs component to our ui kit in ./ui-kit, shadcn style. we need it controlled in one place and uncontrolled elsewhere
