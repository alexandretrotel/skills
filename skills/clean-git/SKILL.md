---
name: clean-git
description: Clean up a Git repository locally. Finds stale or abandoned worktrees, local branches, local tags and stashes, and detects branches already merged, squash-merged or rebased, branches whose upstream is gone, missing or dirty worktrees, and throwaway local-only tags. Reports everything with evidence, deletes only what is clearly safe or what the user approves, and asks whenever it is unsure. Local only. It never deletes remote branches or tags and never touches pull requests. Use this whenever the user says "clean up git", "clean my repo", "delete old/stale/merged branches", "prune branches", "git housekeeping", "too many branches", "remove worktrees", "git worktree prune", "clean up tags", "drop old stashes", "tidy up the repo", or asks which local branches or tags can be deleted. Use it even when they mention only one of these areas, since branches and worktrees depend on each other.
---

# Clean Git

Audit everything, judge each ref from evidence, remove only what is clearly dead, ask about the rest. Worst outcome: destroying the only copy of some work. Second worst: listing 80 branches without saying which can go.

**Local only.** The remote is evidence, never a target: no `git push --delete`, no remote tags, no pull requests. If asked for remote or GitHub cleanup, say it's out of scope and list the remote branches that look dead so the user can handle them.

**Never touch** the default branch, the current branch, a branch checked out in a worktree (remove the worktree first, with approval), or long-lived branches (`release/*`, `develop`, `staging`…). **Never run** `git gc --prune=now`, `git reflog expire`, `git clean -fdx`, `git worktree remove --force`, `git stash clear`, or rewrite history: the reflog makes local deletions recoverable.

## 1. Audit (read-only)

```bash
git fetch --all --prune --no-prune-tags   # never prune tags: a fetch.pruneTags config would delete local-only tags before the audit sees them. Skip if offline, and say merge states may be stale
bash <skill-dir>/scripts/audit.sh [--base <branch>] [--remote <name>]
```

It writes one unreferenced commit object per branch for squash detection (`git gc` collects it). Flags are evidence, not verdicts. Merge states, against the remote base:

| State | Meaning |
|---|---|
| `merged` | tip is an ancestor of base; certain, `git branch -d` agrees |
| `squash-merged` | one commit on base carries the whole branch diff; strong |
| `rebased` | every commit has a patch-equivalent on base; strong |
| `unmerged` | unique work, or squashed with edits: look closer (`git log --oneline origin/main..<b>`) |

## 2. Classify

**Safe: do it after showing the report** (unless the user said report-only):
- `git worktree prune` for `missing-dir` worktrees, unless locked or apparently on an unmounted drive.
- Delete `merged` local branches that aren't current, in a worktree, or long-lived.

**Recommend: needs a yes:**
- `squash-merged` or `rebased` branches (need `-D`), `upstream-gone` ones included.
- Unmerged branches flagged `fully-on-remote`: the local copy is redundant, but the work isn't on base.
- Clean, idle worktrees whose branch is merged.
- Local-only tags with throwaway names, or local-only non-version tags.

**Needs a decision:**
- `unmerged` branches, especially `never-pushed` (the only copy) or `upstream-gone`. Offer to keep them or push a backup first.
- Worktrees that are dirty, have untracked files, an operation in progress, or a lock.
- Local-only `version-like` tags: maybe an unpushed release.
- Every stash: show its content (`git stash show -p stash@{n} | head -40`).

Tags already on the remote: keep and just count them; a local delete is undone by the next fetch.

## 3. Report

```
## Git cleanup: <repo> (base: origin/main)
N worktrees · N branches · N tags · N stashes

### ✅ Doing now (safe)
- prune 1 worktree whose folder is gone: ../wt-old
- delete 3 merged branches: feat/a, fix/b, …

### 👍 Recommended
| # | Item | Evidence | Action |

### ❓ Your call
| # | Item | Evidence | Suggestion |

Tags kept (on remote): v1.0.0, v1.1.0
```

Ask one batched question ("yes 1–4, keep 5"). A tidy repo gets a two-line report.

## 4. Execute what was approved

Order: worktrees → branches → tags → stashes (removing a worktree frees its branch).

```bash
git worktree prune -v
git worktree remove <path>      # refuses if dirty: good, never --force
git branch -d <b>...            # merged
git branch -D <b>               # approved squash/rebased/discarded only
git tag -d <t>...
git stash drop stash@{n}        # highest index first
```

Before deleting anything unmerged, a tag or a stash, print `git rev-parse <ref>` so it can be restored. If `git branch -d` refuses, re-check instead of switching to `-D`. If a step fails, stop and report.

## 5. Summary

Removed (SHAs for anything unmerged), kept and why, still waiting on the user. Undo: `git branch <name> <sha>`, `git tag <name> <sha>`, `git stash apply <sha>`, or the reflog (~90 days).

## Next

Once the branches reflect reality, `update-dependencies` is the usual next maintenance step. If you're not sure what to run, use `pick-skill`.
