#!/usr/bin/env bash
set -u
export LC_ALL=C GIT_TERMINAL_PROMPT=0

REMOTE="" BASE=""
while [ $# -gt 0 ]; do
  case $1 in
    --remote) REMOTE=$2; shift ;;
    --base) BASE=$2; shift ;;
    *) echo "usage: audit.sh [--base B] [--remote R]"; exit 2 ;;
  esac
  shift
done

cd "$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "not a git repository"; exit 1; }
NOW=$(date +%s)
age() { echo $(( (NOW - $1) / 86400 )); }

[ -z "$REMOTE" ] && REMOTE=$(git remote | grep -x origin || git remote | head -1)
[ -z "$BASE" ] && BASE=$(git symbolic-ref --quiet --short "refs/remotes/$REMOTE/HEAD" 2>/dev/null | sed "s|^$REMOTE/||")
if [ -z "$BASE" ]; then
  for b in main master trunk develop; do git rev-parse -q --verify "$b" >/dev/null && { BASE=$b; break; }; done
fi
BASEREF=$BASE
git rev-parse -q --verify "refs/remotes/$REMOTE/$BASE" >/dev/null && BASEREF="$REMOTE/$BASE"
CURRENT=$(git branch --show-current)
WT_BRANCHES=$(git worktree list --porcelain | sed -n 's|^branch refs/heads/||p')

merge_state() {
  local ref=$1 mb tmpc
  git merge-base --is-ancestor "$ref" "$BASEREF" 2>/dev/null && { echo merged; return; }
  mb=$(git merge-base "$BASEREF" "$ref" 2>/dev/null) || { echo unrelated; return; }
  tmpc=$(git commit-tree "$ref^{tree}" -p "$mb" -m _ 2>/dev/null)
  [ "$(git cherry "$BASEREF" "$tmpc" 2>/dev/null | cut -c1)" = "-" ] && { echo squash-merged; return; }
  git cherry "$BASEREF" "$ref" 2>/dev/null | grep -q '^+' && echo unmerged || echo rebased
}

echo "== repo"
echo "path: $(pwd)  remote: ${REMOTE:-none}  base: $BASEREF  current: ${CURRENT:-detached}  uncommitted: $(git status --porcelain | wc -l | tr -d ' ')"

echo; echo "== worktrees (path|branch|age_days|dirty|untracked|merge_state|flags)"
git worktree list --porcelain | awk 'BEGIN{RS=""; FS="\n"} {
    p=b=f=""; for(i=1;i<=NF;i++){
      if($i ~ /^worktree /) p=substr($i,10)
      else if($i ~ /^branch /) b=substr($i,19)
      else if($i ~ /^(detached|bare)/) b="(" $i ")"
      else if($i ~ /^(locked|prunable)/) { split($i,w," "); f=f w[1] " " }
    } print p "|" b "|" (NR==1 ? "main-worktree " : "") f }' |
while IFS='|' read -r p b f; do
  a=- dirty=- untr=- ms=-
  if [ ! -d "$p" ]; then f="${f}missing-dir "
  else
    dirty=$(git -C "$p" status --porcelain -uno | wc -l | tr -d ' ')
    untr=$(git -C "$p" ls-files --others --exclude-standard | wc -l | tr -d ' ')
    a=$(age "$(git -C "$p" log -1 --format=%ct)")
    g=$(git -C "$p" rev-parse --git-dir)
    for op in rebase-merge rebase-apply MERGE_HEAD CHERRY_PICK_HEAD BISECT_LOG; do [ -e "$g/$op" ] && f="${f}in-progress:$op "; done
  fi
  case $b in "("*|"$BASE") ;; *) ms=$(merge_state "refs/heads/$b") ;; esac
  echo "$p|$b|$a|$dirty|$untr|$ms|$f"
done

echo; echo "== local branches (branch|age_days|upstream|ahead_of_base|merge_state|flags)"
git for-each-ref refs/heads --format='%(refname:short)|%(committerdate:unix)|%(upstream:short)|%(upstream:track)' |
while IFS='|' read -r b ts up tr; do
  f="" ms=- ahead=-
  [ "$b" = "$BASE" ] && f="${f}base "
  [ "$b" = "$CURRENT" ] && f="${f}current "
  [ "$b" != "$CURRENT" ] && echo "$WT_BRANCHES" | grep -qxF "$b" && f="${f}in-worktree "
  case $b in release*|stable*|gh-pages|prod|production|staging|develop|dev|hotfix/*|support/*|maint*|lts*|*.x) f="${f}long-lived " ;; esac
  case $tr in *gone*) f="${f}upstream-gone " ;; esac
  rb=$up; git rev-parse -q --verify "refs/remotes/$rb" >/dev/null || rb="$REMOTE/$b"
  if git rev-parse -q --verify "refs/remotes/$rb" >/dev/null; then
    [ "$(git rev-list --count "refs/remotes/$rb..refs/heads/$b")" = 0 ] && f="${f}fully-on-remote:$rb "
  elif [ -z "$up" ]; then f="${f}never-pushed "
  fi
  if [ "$b" != "$BASE" ]; then
    ms=$(merge_state "refs/heads/$b")
    ahead=$(git rev-list --count "$BASEREF..refs/heads/$b")
  fi
  echo "$b|$(age "$ts")|${up:--}|$ahead|$ms|$f"
done

echo; echo "== tags (tag|type|age_days|on_remote|in_base|flags)"
RTAGS=$([ -n "$REMOTE" ] && git ls-remote --tags --refs "$REMOTE" 2>/dev/null | sed 's|.*refs/tags/||')
git for-each-ref refs/tags --sort=-creatordate --format='%(refname:short)|%(objecttype)|%(creatordate:unix)' |
while IFS='|' read -r t ty ts; do
  f=""
  echo "$t" | grep -qE '[0-9]+\.[0-9]+' && f="${f}version-like "
  echo "$t" | grep -qiE '(^|[/@._-])(tmp|test|wip|backup|bak|old|delete|foo|try)([/@._-]|$)' && f="${f}throwaway-name "
  onr=no; echo "$RTAGS" | grep -qxF "$t" && onr=yes
  inb=no; git merge-base --is-ancestor "refs/tags/$t^{commit}" "$BASEREF" 2>/dev/null && inb=yes
  echo "$t|$([ "$ty" = tag ] && echo annotated || echo lightweight)|$(age "$ts")|$onr|$inb|$f"
done

echo; echo "== stashes (ref|age_days|message)"
git stash list --format='%gd|%ct|%gs' | while IFS='|' read -r r ts m; do echo "$r|$(age "$ts")|$m"; done
