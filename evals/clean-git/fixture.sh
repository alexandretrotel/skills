#!/usr/bin/env bash
set -e
# Usage: fixture.sh <dir>  -> <dir>/repo plus siblings (remote.git, wt-*)
#        fixture.sh         -> repo in the current directory, siblings in a temp dir (claude plugin eval scaffold)
if [ -n "${1:-}" ]; then D=$1; rm -rf "$D"; mkdir -p "$D"; R="$D/repo"; else R=$PWD; D=$(mktemp -d); fi
cd "$D"
export GIT_AUTHOR_NAME=T GIT_AUTHOR_EMAIL=t@x GIT_COMMITTER_NAME=T GIT_COMMITTER_EMAIL=t@x
g(){ git -c push.negotiate=false "$@"; }
c(){ echo "$1" > "$1"; git add "$1"; GIT_COMMITTER_DATE="${2:-}" GIT_AUTHOR_DATE="${2:-}" git commit -qm "$1"; }
git init -q --bare -b main remote.git; git init -q -b main "$R"; cd "$R"; git remote add origin "$D/remote.git"
c init 2025-01-01T00:00:00
git switch -qc feat/merged; c merged1 2025-02-01T00:00:00; git switch -q main; git merge -q --no-ff feat/merged -m "merge feat/merged"
git switch -qc feat/squash; c sq1; c sq2; git switch -q main; git merge -q --squash feat/squash >/dev/null; git commit -qm "squash feat/squash"
git switch -qc feat/rebased; c rb1; git switch -q main; git cherry-pick feat/rebased >/dev/null; git commit --amend -qm "rebased rb1"
git switch -qc old/unmerged main~3; c unmerged1 2025-03-01T00:00:00
git switch -qc feat/gone main; c gone1
git switch -qc feat/active main; c active1
git switch -qc wip/local-only main; c localonly1
git switch -q main
g push -q origin main feat/merged feat/squash old/unmerged feat/gone feat/active main:refs/heads/release/1.x
git remote set-head origin main
g push -q origin --delete feat/gone
git branch -q --set-upstream-to=origin/feat/active feat/active
git config branch.feat/gone.remote origin; git config branch.feat/gone.merge refs/heads/feat/gone
git tag -a v1.0.0 -m "v1.0.0" main~3; git tag -a v1.1.0 -m "v1.1.0" main; git tag tmp-test feat/active; git tag backup-old old/unmerged
git tag @scope/retry@1.0.0 main; git tag latest main
g push -q origin v1.0.0 v1.1.0 @scope/retry@1.0.0
git fetch -q --prune --no-prune-tags
git worktree add -q "$D/wt-active" feat/active; echo dirt >> "$D/wt-active/active1"
git worktree add -q -b wt/tmp "$D/wt-gone"; rm -rf "$D/wt-gone"
echo x > stashme; git add stashme; git stash -q
