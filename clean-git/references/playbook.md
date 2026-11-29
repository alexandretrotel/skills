# Clean Git playbook

How to judge each kind of ref, and the exact commands. Read the section you need.

- [Merge detection](#merge-detection)
- [Worktrees](#worktrees)
- [Local branches](#local-branches)
- [Remote branches](#remote-branches)
- [Tags](#tags)
- [Stashes](#stashes)
- [Pull requests](#pull-requests)
- [Undo](#undo)

## Merge detection

Always compare against the **remote's** base (`origin/main`) after a fetch. A local `main` that is behind makes merged branches look unmerged.

| State | Meaning | How sure |
|---|---|---|
| `merged` | branch tip is an ancestor of base (merge commit or fast-forward) | certain; `git branch -d` agrees |
| `squash-merged` | one commit on base has the same patch as the whole branch diff | strong; confirm with a merged PR for that head branch if one exists |
| `rebased` | every commit has a patch-equivalent commit on base (`git cherry`) | strong |
| `unmerged` | some commits have no equivalent on base | the branch has unique work, or it was squash-merged *with edits* or after conflicts; look for a merged PR before deciding |

Squash detection fails when base changed the same lines afterwards, or when the PR was edited during squash. So an `unmerged` branch with a **merged PR** for that head (`gh pr list --state merged --head <branch>`) is very likely dead. Show `git log --oneline origin/main..<branch>` so the user can see what would be lost.

Base varies: git-flow repos merge features into `develop`. Release branches merge into `main`. Check where PRs usually target (`baseRefName` in the PR list) and pass `--base`.

## Worktrees

```bash
git worktree list --porcelain
git worktree prune --dry-run -v          # shows entries whose directory is gone
git worktree prune -v                    # safe: only removes metadata for missing dirs
git worktree remove <path>               # refuses if dirty or untracked files exist: good
git worktree unlock <path>               # only with approval; a lock is usually deliberate
```

- `missing-dir` / `prunable`: the folder is gone (deleted by hand, removable drive, temp dir). Pruning only drops metadata. Safe. If the path is on an external or network drive that may just be unmounted, ask instead (and note that `locked` worktrees are never pruned).
- Dirty or untracked: never use `--force`. Show `git -C <path> status --short` and ask whether to commit, stash or discard.
- In-progress rebase/merge/cherry-pick/bisect: someone stopped mid-operation. Ask.
- The branch of a removed worktree is still a branch; judge it separately under local branches.
- Agent/tool-created worktrees (e.g. under `.claude/worktrees`, `.worktrees`, `/tmp`) pile up. Same rules apply: clean + merged means recommend removal.

## Local branches

```bash
git branch --merged origin/main                       # cross-check with the audit
git branch -vv | grep ': gone]'                       # upstream deleted on the server
git log --oneline origin/main..<branch>               # what's unique
git branch -d <b1> <b2> …                             # merged only; refuses otherwise
git branch -D <b>                                     # approved squash/rebase-merged or discarded only
```

Decision guide:
- merged + no open PR + not current/worktree/long-lived → safe.
- squash-merged/rebased → recommend; `-D` after yes.
- upstream gone + merged PR exists → recommend.
- upstream gone + no PR info + unmerged → ask. The remote branch may have been deleted by mistake, and this may be the last copy.
- never-pushed + unmerged → ask; this is the only copy. Offer to push a backup (`git push origin <b>:refs/heads/backup/<b>`) or create an archive tag, if the user wants to keep it without the clutter.
- `no-upstream-but-on-remote` + not ahead of `origin/<b>` (`git rev-list --count origin/<b>..<b>` is 0) → local copy is redundant; deleting it locally loses nothing.

## Remote branches

```bash
git ls-remote --heads origin                           # what really exists on the server
git push origin --delete <b1> <b2> …                   # after explicit approval only
gh api repos/{owner}/{repo}/branches?protected=true    # protected branches (GitHub)
```

- Never delete: base, protected, long-lived/release/maintenance branches, `gh-pages` or other deploy branches, the head of an open PR (deleting it closes the PR), or branches other workflows reference (`grep -r <branch> .github/`).
- Other people's branches: flag the author (from the audit) and recommend asking them, unless merged.
- On a fork (`origin` is yours, `upstream` is the project), only clean branches on your fork. Never push deletions to `upstream`.
- Bot branches (`dependabot/…`, `renovate/…`) whose PR is closed or merged are safe to recommend. Bots usually clean up their own branches.
- If the repo doesn't auto-delete head branches after merge, suggest enabling it: GitHub → Settings → General → "Automatically delete head branches", or `gh repo edit --delete-branch-on-merge`.

## Tags

Tags are often *public API*: package registries, Go module proxy (`proxy.golang.org` caches tags forever, so deleting and re-pushing a tag causes checksum mismatches), Cargo/npm/PyPI provenance, GitHub Releases, Homebrew formulas, changelogs, `git describe`-based versioning (setuptools-scm, `git describe` in builds), and downstream lockfiles or `go.sum` files all point at them. Deleting or moving a published version tag can break other people's builds.

**Keep without asking for deletion** (don't even list them as candidates, just count them as kept):
- Any tag that has a release (draft releases: ask) or matches a published package version (`npm view <pkg> versions`, crates.io, PyPI, `go list -m -versions <module>`).
- Version-like tags (`v1.2.3`, `1.2.3`, `pkg@1.2.3`, `pkg-v1.2.3`, `release-…`) on the remote of a public or open source repo (license file, package manifest, public visibility or many forks/stars), even without a GitHub release. Pre-releases (`-rc.1`, `-beta`) too, since they may be published.
- Tags referenced by CI, docs, `CHANGELOG`, or install instructions (`grep -rn '<tag>' .`).

**Candidates** (recommend with evidence, ask before deleting):
- Lightweight tags with throwaway names (`tmp`, `test`, `wip`, `backup-*`, `before-rebase`) that are local-only or clearly personal.
- Local-only tags that aren't version-like (often leftovers from experiments). Deleting them locally is low risk, but still list them.
- Version tags on the remote of a **private, internal, non-library** repo with no release and no deploy reference. Ask anyway.
- Tags that don't follow the repo's convention *and* aren't on any release (e.g. a stray `v1.2.3-test`). Ask.

Never move (re-point) a remote tag. If a tag is wrong, suggest a new patch version instead.

```bash
git tag -d <t1> <t2>                                   # local
git push origin --delete refs/tags/<t>                 # remote, after explicit approval
git fetch --prune --prune-tags origin                  # drop local tags not on the remote: deletes local-only tags, so ask first
```

Remote-only tags (on the server, not fetched locally) are listed by the audit. They usually just need `git fetch --tags`, not deletion.

## Stashes

```bash
git stash list --date=relative
git stash show -p stash@{n} | head -40
git stash drop stash@{n}                               # after approval; drop from the highest index down, indices shift
```

Old stashes are often forgotten work. Show the summary and ask. Never `git stash clear` without an explicit "drop all".

## Pull requests

```bash
gh pr list --state open --json number,title,author,createdAt,updatedAt,isDraft,mergeable,reviewDecision,headRefName,url
gh pr view <n> --json commits,comments,reviews,statusCheckRollup,closingIssuesReferences
gh pr list --state merged --head <branch>              # did this branch land through another PR?
gh pr close <n> --comment "…"                          # only when the user said so for this PR
```

GitLab: `glab mr list`, `glab mr view <n>`, `glab mr close <n>`. With no CLI, use the forge's MCP tools or REST API.

Context to gather for each stale PR, so the suggestion is grounded:
- Last activity and *whose* turn it is (author waiting on review vs. reviewer waiting on changes).
- Conflicts and CI status, and how far behind base it is (`git rev-list --count <head>..origin/main`).
- Superseded: a newer PR from the same bot for the same dependency, a merged PR that changed the same files, the linked issue already closed, or `content-already-on-base`.
- Author status: still contributing (`gh api users/<login>/events`, or recent commits in the repo)?
- Labels like `blocked`, `on hold`, `do not merge`, `needs-design` mean "deliberately parked": suggest keep.

A suggested closing comment, adapted to the context:
> Closing this since it's been inactive for a while and has drifted from `main`. Thanks for the work! Feel free to reopen or open a fresh PR if you'd like to pick it back up.

## Undo

| Deleted | Restore |
|---|---|
| local branch | `git branch <name> <sha>` (SHA from the run log or `git reflog`) |
| remote branch | `git push origin <sha>:refs/heads/<name>`; GitHub also offers "Restore branch" on the closed PR |
| local tag | `git tag <name> <sha>` (annotated tag object SHA restores the annotation: `git update-ref refs/tags/<name> <tag-object-sha>`) |
| remote tag | push it back the same way, but consumers that cached the old one may already be affected |
| worktree | `git worktree add <path> <branch>`. Uncommitted changes in a removed worktree are gone, which is why dirty worktrees are never removed without approval |
| stash | `git fsck --unreachable | grep commit`, then `git stash apply <sha>` (until gc) |
| closed PR | reopen it (`gh pr reopen <n>`); needs the head branch to still exist |
