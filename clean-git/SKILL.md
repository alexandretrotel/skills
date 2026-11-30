---
name: clean-git
description: Clean up a Git repository locally. Finds stale or abandoned worktrees, local branches, local tags and stashes, and detects branches already merged, squash-merged or rebased, branches whose upstream is gone, missing or dirty worktrees, and throwaway local-only tags. Reports everything with evidence, deletes only what is clearly safe or what the user approves, and asks whenever it is unsure. Local only. It never deletes remote branches or tags and never touches pull requests. Use this whenever the user says "clean up git", "clean my repo", "delete old/stale/merged branches", "prune branches", "git housekeeping", "too many branches", "remove worktrees", "git worktree prune", "clean up tags", "drop old stashes", "tidy up the repo", or asks which local branches or tags can be deleted. Use it even when they mention only one of these areas, since branches and worktrees depend on each other.
---

# Clean Git

Tidy the local repository the way a careful maintainer would: look at everything first, judge each ref from evidence, remove only what is clearly dead, and ask about the rest. The worst outcome is destroying work, such as deleting an unmerged branch that holds the only copy of some commits or removing a worktree with uncommitted changes. The second worst is doing too little: listing 80 branches without saying which can go.

## Scope

This skill cleans **local** state only: worktrees, local branches, local tags, stashes, and stale remote-tracking refs (via `git fetch --prune`). It reads the remote as evidence but never changes it: no `git push --delete`, no deleting remote tags, no closing or commenting on pull requests, no forge settings. If the user asks for remote or GitHub cleanup, say it's out of scope for this skill and list the remote branches that look dead so they can handle them.

## Ground rules

- **Audit before acting.** Nothing is deleted before the user sees the report, except the safe tier below, which is still listed.
- **When in doubt, ask.** If you can't tell whether something is still in use, put it under "needs your decision" with evidence and a suggestion.
- **Never touch** the default branch, the current branch, a branch checked out in another worktree (remove the worktree first, with approval), or long-lived branches (`release/*`, `support/*`, `x.y.x`, `develop`, `staging`, `production`…).
- **Never** run `git gc --prune=now`, `git reflog expire`, `git clean -fdx`, `git worktree remove --force`, or `git stash clear`, and never rewrite history. The reflog is what makes local deletions recoverable.

## 1. Audit (read-only)

Refresh remote-tracking refs so merge state is judged against the current base:

```bash
git fetch --all --prune
```

`--prune` only drops `origin/*` refs for branches already deleted on the server. If the user is offline or asks for no network, skip it and say merge states may be stale.

Then run the bundled audit. It only reads (it writes one unreferenced commit object for squash detection, which `git gc` collects):

```bash
OUT=$(mktemp); bash <skill-dir>/scripts/audit.sh > "$OUT" 2>&1; echo "$OUT"; wc -l "$OUT"
```

Options: `--base <branch>` if the trunk isn't detected right (e.g. `develop` in git-flow repos), `--remote <name>` for a non-`origin` remote, `--stale-days N` (default 90), `--offline`, or section names (`repo worktrees local tags stashes`). Read the whole output. Flags are evidence, not verdicts.

Merge states, compared against the remote's base (`origin/main`):

| State | Meaning | Confidence |
|---|---|---|
| `merged` | tip is an ancestor of base | certain; `git branch -d` agrees |
| `squash-merged` | one commit on base carries the whole branch diff | strong |
| `rebased` | every commit has a patch-equivalent on base | strong |
| `unmerged` | some commits have no equivalent on base | unique work, or squashed with edits; look closer |

When something is unclear, dig with read-only commands: `git log --oneline origin/main..<branch>`, `git log -1 --format='%an %ar %s' <ref>`, `git branch -r --contains <sha>`, `git -C <worktree> status --short`, `git stash show -p stash@{n} | head -40`.

## 2. Classify

**Safe without asking.** Recoverable, nothing lost. Do these after showing the report unless the user said report-only:
- `git worktree prune` for worktrees whose directory is gone (`missing-dir`/`prunable`), unless the path looks like an unmounted external or network drive, or the worktree is locked.
- Delete local branches that are `merged`, not current, not in a worktree, not long-lived.
- Delete local branches flagged `fully-on-remote` (every commit is on the remote-tracking branch), since the local copy is redundant.

**Recommend, needs a yes.**
- Local branches that are `squash-merged` or `rebased` (needs `-D`).
- Local branches with `upstream-gone` whose merge state is merged, squash-merged or rebased.
- Clean, idle worktrees whose branch is merged (common with agent-created worktrees under `.claude/worktrees`, `.worktrees`, `/tmp`).
- Local-only tags with throwaway names (`tmp`, `test`, `wip`, `backup-*`, `before-rebase`), or local-only non-version tags.

**Needs your decision.**
- Anything `unmerged` with unique commits, especially `never-pushed` (the only copy) or `upstream-gone` (the remote copy may have been deleted by mistake). Offer to keep it, or to push a backup first if they want it gone locally.
- Worktrees with uncommitted or untracked changes, an in-progress rebase/merge/cherry-pick/bisect, or a lock.
- Version-like tags that exist only locally (`v1.2.3`, `pkg@1.2.3`, `release-…`): they may be an unpushed release.
- Every stash. Old stashes are often forgotten work; show what's in each.

Tags that exist on the remote: leave them alone and just count them as kept. Deleting them locally does nothing useful, since the next fetch brings them back.

## 3. Report

Lead with the numbers and the actionable list. Keep each line short: name, key evidence, action.

```
## Git cleanup report: <repo> (base: <branch>)
Summary: N worktrees · N local branches · N tags · N stashes

### ✅ Will do now (safe, recoverable)
- prune 2 worktree entries whose folders are gone: ../wt-old, ../wt-tmp
- delete 7 local branches merged into origin/main: feat/a, fix/b, …

### 👍 Recommended, say yes/no
| # | Item | Evidence | Action |

### ❓ Needs your decision
| # | Item | Evidence | Suggestion |

### 🏷 Tags
kept: v1.0.0…v2.3.1 (on remote)
candidates: tmp-test (lightweight, local-only)
```

Then ask one batched question with numbered items, so the user can answer "yes 1–4, keep 5". If the repo is already tidy, say so in two lines and stop.

## 4. Execute what was approved

Order: worktrees → branches → tags → stashes, since removing a worktree unblocks deleting its branch.

```bash
git worktree prune -v
git worktree remove <path>            # refuses if dirty: good, don't add --force
git branch -d <b1> <b2> …             # merged only
git branch -D <b>                     # approved squash/rebase-merged or discarded only
git tag -d <t1> <t2>
git stash drop stash@{n}              # highest index first, indices shift
```

- If `git branch -d` refuses, Git doesn't consider it merged: stop and re-check rather than switching to `-D`.
- **Before deleting anything unmerged, print its tip SHA** (`git rev-parse <ref>`) so it can be restored. Same for tags and stashes.
- If a step fails, stop and report. Don't reach for force flags.

## 5. Final summary

List what was removed (with SHAs for anything unmerged), what was kept and why, and what's still waiting on the user. Undo: `git branch <name> <sha>`, `git tag <name> <sha>`, `git stash apply <sha>`, or find the SHA in `git reflog` (kept about 90 days). A removed worktree comes back with `git worktree add <path> <branch>`. Suggest `git config --global fetch.prune true` if stale tracking refs piled up.
