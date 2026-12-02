# Project upkeep

Keeps a codebase healthy between features: clean the local Git state, update dependencies safely, verify.

## When to use it

On a repo you keep working in, every few weeks or before starting a big piece of work. Skip step 1 if branches and worktrees are already tidy.

## Steps

### 1. Clean the local repo

With [clean-git](../skills/clean-git/). Merged, squash-merged and abandoned branches, missing worktrees, old stashes and throwaway tags.

```
/clean-git
```

What you get: a report with evidence for each item, safe deletions done, and questions only where it's unsure. Nothing remote is touched.

### 2. Update dependencies

With [update-dependencies](../skills/update-dependencies/). In-range updates first, then each leftover explained; majors are vetted against their changelogs, runtimes are your call.

```
/update-dependencies
```

What you get: dependencies and package-manager pins at the latest version past your release-age cutoff, a list of majors to decide on, and suggested GitHub Actions bumps.

### 3. Verify and commit

Lint, typecheck, test and build must pass. Commit the cleanup and the updates separately so either can be reverted.
