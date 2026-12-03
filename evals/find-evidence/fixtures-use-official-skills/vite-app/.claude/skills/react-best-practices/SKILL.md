---
name: react-best-practices
description: React performance and composition guidelines. Copied from vercel-labs/agent-skills in March 2026.
---

# React best practices

Copied from https://github.com/vercel-labs/agent-skills (skills/react-best-practices). Update by hand when upstream changes.

- Eliminate request waterfalls: start independent fetches in parallel.
- Avoid barrel imports in hot paths.
- Use `React.memo`, `useMemo` and `useCallback` only where profiling shows a cost.
