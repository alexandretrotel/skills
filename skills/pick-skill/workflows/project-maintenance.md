# Project maintenance

Keeps a codebase healthy between features: clean the local Git state, update dependencies safely, verify and commit, then refresh agent guidance.

## When to use it

On a repo you keep working in, every few weeks or before starting a big piece of work. Skip step 1 if branches and worktrees are already tidy.

## Steps

### 1. Clean the local repo

With [clean-git](../../clean-git/). Merged, squash-merged and abandoned branches, missing worktrees, old stashes and throwaway tags.

```
/clean-git
```

What you get: a report with evidence for each item, safe deletions done, and questions only where it's unsure. Nothing remote is touched.

### 2. Update dependencies

With [update-dependencies](../../update-dependencies/). In-range updates first, then each leftover explained; majors are vetted against their changelogs, runtimes are your call.

```
/update-dependencies
```

What you get: dependencies and package-manager pins at the latest version past your release-age cutoff, a list of majors to decide on, and suggested GitHub Actions bumps.

### 3. Verify and commit

Lint, typecheck, test and build must pass. Commit the cleanup and the updates separately so either can be reverted.

### 4. Outsource stale guidance

With [use-official-skills](../../use-official-skills/), in audit mode. Updated dependencies often come with newer official skills; replace hand-written rules and copied skills that duplicate them.

```
/use-official-skills audit this project's CLAUDE.md, AGENTS.md and skills
```

What you get: a proposal per file (what moves to an official skill, what stays as a project override), applied only once you approve. Commit those changes on their own.
