---
name: clean-git
description: Audit and clean up a Git repository, both locally and on its remote. Finds stale or abandoned worktrees, local branches, remote branches, tags and stashes, and stale open pull requests. Detects branches already merged, squash-merged or rebased, branches whose upstream is gone, missing or dirty worktrees, and throwaway or local-only tags. It protects release and version tags, especially in open source libraries. It reports everything with evidence, deletes only what is clearly safe or what the user approves, asks whenever it is unsure, and never closes a pull request on its own. Use this whenever the user says "clean up git", "clean my repo", "delete old/stale/merged branches", "prune branches", "git housekeeping", "too many branches", "remove worktrees", "git worktree prune", "delete remote branches", "clean up tags", "old PRs", "stale pull requests", "triage open PRs", "tidy up the repo", or asks which branches or tags can be deleted. Use it even when they mention only one of these areas, since branches, worktrees and PRs depend on each other.
---

# Clean Git

Do what a careful maintainer does when tidying a repository: look at everything first, work out what each ref is for from evidence (merge state, open PRs, releases, age, who owns it), remove only what is clearly dead, and ask about anything else. There are two ways to get this wrong. The first, and worse, is **destroying work or breaking consumers**: deleting an unmerged branch that is the only copy of someone's commits, removing a worktree with uncommitted changes, or deleting a release tag that a package registry, Go module proxy or downstream lockfile points to. The second is **doing too little**: reporting 80 branches without saying which are safe to remove. This skill guards against both.

## Ground rules

- **Audit before acting.** Nothing is deleted until the user has seen the report, except the "safe without asking" tier below, and even that is listed in the report.
- **Local and remote are different.** Deleting a local branch that is merged or still on the remote is reversible, since the commits live elsewhere. Deleting a remote branch, deleting or moving a remote tag, or closing a PR is outward-facing: other people see it, CI and links may break, and it may not be undoable. Every remote action needs the user's explicit approval for the specific items, even ones that look obviously safe.
- **What a blanket instruction approves.** If the user explicitly asked for remote cleanup up front ("delete merged branches on origin too", "local and remote, don't ask"), that counts as the yes for the *recommended* tier: merged or squash-merged remote branches with no open PR, and throwaway tags that aren't on any release. It never covers the *needs your decision* tier (unique unmerged work, other people's branches, version tags, dirty worktrees, closing PRs). Those still get one short batched question, even when the user asked for none, because losing the only copy of someone's work costs more than one question. "Clean up git" on its own is not remote approval.
- **When in doubt, ask.** If you cannot tell whether something is still in use (unmerged with recent activity, someone else's branch, a tag that looks like a version, a PR you have no context on), put it in the "needs your decision" list with your evidence and a recommendation. Don't guess.
- **Never touch** the default branch, the current branch, branches checked out in a worktree (remove the worktree first, with approval), protected branches, long-lived branches (`release/*`, `support/*`, `x.y.x`, `gh-pages`, `develop`, `staging`, `production`…), or the head branch of an open PR. Deleting a PR's head branch closes the PR on most forges.
- **Never** force-push, rewrite history, run `git gc --prune=now` / `git reflog expire`, or `git clean -fdx` as part of this skill. They aren't cleanup of refs, and they destroy the safety net (reflog) that makes local deletions recoverable.

## 1. Audit (read-only)

First refresh the remote-tracking refs so merge state isn't judged against a stale copy of the base branch:

```bash
git fetch --all --prune --tags   # updates remote-tracking refs only; also drops refs whose remote branch is gone
```

If the current branch is clean and tracks a remote, fast-forward it too, so the local base isn't behind what the audit compares against:

```bash
git pull --ff-only
```

Never merge, rebase or reset to make it succeed. If the tree is dirty or the branch has diverged, skip it and say why.

Mention you did both. `--prune` only removes `origin/*` tracking refs for branches already deleted on the server, so it is safe. If the user is offline or asks for no network, skip it and say merge states may be outdated.

Then run the bundled audit. It only reads. The one exception: it writes a temporary, unreferenced commit object for squash detection, which `git gc` collects.

```bash
OUT=$(mktemp); bash <skill-dir>/scripts/audit.sh > "$OUT" 2>&1; echo "$OUT"; wc -l "$OUT"
```

Options: `--base <branch>` if the default isn't detected right (e.g. trunk is `develop`), `--remote <name>` for a non-`origin` remote (check `git remote -v`; with a fork, `upstream` usually holds PRs and releases), `--stale-days N` (default 90), `--offline`, or section names (`repo worktrees local remote tags stashes prs`). Read the whole output file.

The output gives, per item: age, merge state against the base (`merged`, `squash-merged`, `rebased`, `unmerged`), upstream status (`gone`), open PRs, releases, and hint flags. Treat flags as evidence, not verdicts.

**Pull requests and releases** come from `gh` when the remote is on GitHub and `gh` is logged in. Otherwise, get them another way: GitHub MCP tools (`list_pull_requests`, `list_releases`, `list_tags`), `glab mr list` / `glab release list` for GitLab, or the forge's API. Without PR data you can't know which branches back open PRs, so don't delete any remote branch until you have that data, or the user confirms there are none.

Dig deeper with your own read-only commands when something is unclear: `git log --oneline <base>..<branch>` to see what's unique, `git log -1 --format='%an %ar %s' <ref>`, `git branch -r --contains <sha>`, `git diff <base>...<branch> --stat`, `gh pr list --state all --head <branch>` to find a merged or closed PR for the branch.

## 2. Classify

Read `references/playbook.md` for how to judge each kind of ref, the squash/rebase caveats, the tag rules for libraries, and the exact commands. Sort every item into one of three tiers:

**Safe without asking.** These are recoverable and nobody else is affected. Do them after showing the report, unless the user said report-only:
- Prune worktree metadata for worktrees whose directory no longer exists (`git worktree prune`). It removes nothing that still exists on disk.
- Delete *local* branches that are fully `merged` into the up-to-date base (true ancestor), are not the current branch, are not checked out anywhere, have no open PR, and are not long-lived.
- Delete local branches whose commits all exist on the remote, i.e. the remote-tracking branch exists and the local branch is not ahead of it, when the user only asked to tidy local.

**Recommend, needs a yes.** Your evidence says it's dead, but confirm first:
- Local branches that are `squash-merged` or `rebased` (Git can't prove it the way it proves ancestry; `-D` is needed), or whose upstream is `gone` *and* that have a merged/closed PR for that branch.
- Remote branches that are merged or squash-merged with no open PR.
- Worktrees that are clean, whose branch is merged, and that are idle.
- Lightweight, throwaway-named or local-only tags not tied to a release.
- Old stashes (show what's in them with `git stash show -p stash@{n} | head`).

**Needs your decision.** Report with evidence and a suggestion, and don't act without an explicit choice per item:
- Anything `unmerged` with unique commits, especially `never-pushed` (this is the only copy) or `upstream-gone` without a merged PR (may have been deleted by mistake).
- Branches authored by other people, or remote branches you can't place.
- Worktrees with uncommitted or untracked changes, a rebase or merge in progress, or a lock.
- Any tag that looks like a version, is on the remote, or has a release.
- Every stale pull request (see step 4).

## 3. Report

Lead with the numbers and the actionable list. Use this shape, and keep each line short: name, key evidence, recommendation.

```
## Git cleanup report — <repo> (base: <branch>, remote: <remote>)
Summary: N worktrees · N local branches · N remote branches · N tags · N stashes · N open PRs (N stale)

### ✅ Will do now (safe, local, recoverable)
- prune 2 worktree entries whose folders are gone: ../wt-old, ../wt-tmp
- delete 7 local branches merged into origin/main: feat/a, fix/b, …

### 👍 Recommended, say yes/no
| Item | Evidence | Action |
| remote feat/login | squash-merged in #123, 4 months ago, no open PR | delete on origin |

### ❓ Needs your decision
| Item | Evidence | My suggestion |
| local wip/parser | 3 unpushed commits, last touched 8 months ago, only copy | keep, or push a backup first |

### 🏷 Tags
kept: v1.0.0…v2.3.1 (releases / published versions)
candidates: tmp-test (lightweight, local-only) …

### 🔀 Stale pull requests (report only)
| PR | Age / last activity | State | Context | Suggestion |
```

Then ask one batched question for all the decisions (numbered items, so the user can answer "yes 1–4, keep 5, close #88"), not one question at a time. If the repo is tidy, say so in two lines and stop.

## 4. Pull requests: report, suggest, let the user decide

A PR is stale when it has been open a long time *and* has had no activity (default: no update in 90 days, or open far longer than the repo's typical PR). For each one, gather context before suggesting anything: draft or not, conflicts, failing CI, review state, last comment and who is waiting on whom, whether the author is still active, whether the change already landed another way (`content-already-on-base` flag, a later PR that touched the same files or closed the same issue, a newer bot PR for the same dependency), and whether the linked issue is closed.

Then suggest one of the following, with a one-line reason:
- **close as superseded/already merged**: the content is on base, or a newer PR replaces it (common with Dependabot/Renovate).
- **close as abandoned**: long inactive, conflicts, author gone, and nobody is asking for it. Suggest a polite closing comment that invites reopening.
- **ping**: it's waiting on a reviewer or author and is still wanted.
- **rebase/update and push forward**: still valuable, just stuck.
- **keep**: actively discussed, blocked on purpose, or you lack context.

**Never close, comment on, merge or label a PR yourself unless the user tells you to for that specific PR.** When they do, close with a short comment explaining why (`gh pr close <n> --comment "…"`). Don't add `--delete-branch` unless they also approved deleting that branch.

## 5. Execute what was approved

Run only the approved items, in this order, since each step unblocks the next: worktrees → local branches → remote branches → tags → stashes → PR actions. Use the commands in `references/playbook.md`. Notes:
- Use `git branch -d` for merged branches. If it refuses, the branch is not merged as far as Git can tell; stop and re-check rather than switching to `-D`. Use `-D` only for items the user approved as squash/rebase-merged or explicitly discarded.
- **Before deleting anything unmerged, print its tip SHA** (`git rev-parse <ref>`) into the conversation. Anything deleted can then be restored with `git branch <name> <sha>` or `git push origin <sha>:refs/heads/<name>`. Do the same for tags (`git rev-parse <tag>`).
- Batch remote deletions into one push (`git push origin --delete a b c`) and report any that failed (protected branch, permissions).
- If a step fails, stop and report. Don't push through with force flags.

## 6. Final summary

List what was removed (with SHAs for anything unmerged), what was kept and why, what's still waiting on the user, and how to undo: local branches via `git reflog` / the SHAs above (for roughly 90 days, until gc), remote branches and tags by pushing the SHA back. Suggest lightweight prevention where it fits, e.g. GitHub's "Automatically delete head branches" setting, `git config --global fetch.prune true`, and a `git branch --merged` alias.
