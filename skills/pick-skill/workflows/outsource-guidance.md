# Outsource my guidance

Replaces guidance you wrote or copied with skills their owners maintain, so your files keep only your own decisions and the rest stays current on its own.

## When to use it

When a CLAUDE.md, AGENTS.md or rules file has grown, when you copied skills from vendor repos, or after adopting a new framework or service. Run it per project, and once for your user config.

## Steps

### 1. Audit

With [use-official-skills](../../use-official-skills/), in audit mode.

```
/use-official-skills audit this project's agent guidance
```

What you get: each piece of guidance classified as duplicate, copy, override, own or stale, with the official source and install line for everything that can move out.

### 2. Approve and apply

Pick what to apply. Duplicates are removed in favor of the official skill, copies become subscriptions (plugin, `skills sync`, package-shipped skills), overrides stay as one line with their reason.

### 3. Trim what's left

Re-read the remaining CLAUDE.md or AGENTS.md: it should hold only decisions that are yours. Commit project changes so the team gets the same skills.
