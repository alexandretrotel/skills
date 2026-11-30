#!/usr/bin/env bash
set -u
export LC_ALL=C GIT_TERMINAL_PROMPT=0 NO_COLOR=1

OFFLINE=0 REMOTE="" BASE="" STALE=90 SECTIONS=""
while [ $# -gt 0 ]; do
  case $1 in
    --offline) OFFLINE=1 ;;
    --remote) REMOTE=$2; shift ;;
    --base) BASE=$2; shift ;;
    --stale-days) STALE=$2; shift ;;
    -h|--help) echo "usage: audit.sh [--base B] [--remote R] [--stale-days N] [--offline] [repo worktrees local tags stashes]"; exit 0 ;;
    *) SECTIONS="$SECTIONS $1" ;;
  esac
  shift
done
[ -z "$SECTIONS" ] && SECTIONS="repo worktrees local tags stashes"

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not a git repository: $(pwd)"; exit 1; }
cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" || exit 1

hdr()  { printf '\n== %s ==\n' "$1"; }
NOW=$(date +%s)
age()  { [ -n "$1" ] && echo $(( (NOW - $1) / 86400 )) || echo "?"; }
want() { case " $SECTIONS " in *" $1 "*) return 0 ;; esac; return 1; }

if [ -z "$REMOTE" ]; then
  REMOTE=$(git remote | grep -qx origin && echo origin || git remote | head -1)
fi
if [ -z "$BASE" ]; then
  [ -n "$REMOTE" ] && BASE=$(git symbolic-ref --quiet --short "refs/remotes/$REMOTE/HEAD" 2>/dev/null | sed "s|^$REMOTE/||")
  if [ -z "$BASE" ]; then
    for b in main master trunk develop; do
      if git show-ref --verify --quiet "refs/heads/$b" || git show-ref --verify --quiet "refs/remotes/$REMOTE/$b"; then BASE=$b; break; fi
    done
  fi
fi
BASEREF=$BASE
[ -n "$REMOTE" ] && git show-ref --verify --quiet "refs/remotes/$REMOTE/$BASE" && BASEREF="$REMOTE/$BASE"
CURRENT=$(git branch --show-current 2>/dev/null)
WT_BRANCHES=$(git worktree list --porcelain 2>/dev/null | sed -n 's|^branch refs/heads/||p')
TMP=$(mktemp "${TMPDIR:-/tmp}/clean-git.XXXXXX"); trap 'rm -f "$TMP" "$TMP".*' EXIT

merge_state() {
  local ref=$1 mb tree tmpc
  [ -z "$BASEREF" ] && { echo "?"; return; }
  if git merge-base --is-ancestor "$ref" "$BASEREF" 2>/dev/null; then echo merged; return; fi
  mb=$(git merge-base "$BASEREF" "$ref" 2>/dev/null) || { echo unrelated; return; }
  tree=$(git rev-parse "$ref^{tree}" 2>/dev/null)
  tmpc=$(git commit-tree "$tree" -p "$mb" -m _ 2>/dev/null)
  if [ -n "$tmpc" ] && [ "$(git cherry "$BASEREF" "$tmpc" 2>/dev/null | cut -c1)" = "-" ]; then echo squash-merged; return; fi
  if [ -z "$(git cherry "$BASEREF" "$ref" 2>/dev/null | grep '^+')" ]; then echo rebased; return; fi
  echo unmerged
}

if want repo; then
  hdr repo
  echo "path: $(pwd)"
  echo "remote: ${REMOTE:-none}  base: ${BASE:-?} (compared against ${BASEREF:-?})  current: ${CURRENT:-detached}"
  FH=$(git rev-parse --git-path FETCH_HEAD)
  if [ -f "$FH" ]; then
    echo "last fetch: $(age "$(date -r "$FH" +%s 2>/dev/null || stat -c %Y "$FH")") day(s) ago"
  else
    echo "last fetch: never"
  fi
  echo "uncommitted changes here: $(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
  echo "stale threshold: $STALE days"
fi

if want worktrees; then
  hdr "worktrees  (path|branch|head|age_days|state|dirty|untracked|branch_merge|flags)"
  MAIN_WT=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
  git worktree list --porcelain | awk 'BEGIN{RS=""; FS="\n"} {
      p=b=h=f=""; for(i=1;i<=NF;i++){
        if($i ~ /^worktree /) p=substr($i,10);
        else if($i ~ /^HEAD /) h=substr($i,6,10);
        else if($i ~ /^branch /) b=substr($i,19);
        else if($i ~ /^detached/) b="(detached)";
        else if($i ~ /^bare/) b="(bare)";
        else if($i ~ /^locked/) f=f "locked ";
        else if($i ~ /^prunable/) f=f "prunable ";
      } print p "|" b "|" h "|" f }' |
  while IFS='|' read -r p b h f; do
    flags=$f; st=ok dirty=- untr=- ms=- a="?"
    [ "$p" = "$MAIN_WT" ] && flags="${flags}main-worktree "
    if [ ! -d "$p" ]; then st=missing-dir
    else
      dirty=$(git -C "$p" status --porcelain --untracked-files=no 2>/dev/null | wc -l | tr -d ' ')
      untr=$(git -C "$p" ls-files --others --exclude-standard 2>/dev/null | wc -l | tr -d ' ')
      a=$(age "$(git -C "$p" log -1 --format=%ct 2>/dev/null)")
      g=$(git -C "$p" rev-parse --git-dir 2>/dev/null)
      for op in rebase-merge rebase-apply MERGE_HEAD CHERRY_PICK_HEAD BISECT_LOG; do [ -e "$g/$op" ] && flags="${flags}in-progress:$op "; done
    fi
    case $b in "("*|"$BASE") ;; *) ms=$(merge_state "refs/heads/$b") ;; esac
    [ "$a" != "?" ] && [ "$a" -ge "$STALE" ] && flags="${flags}stale "
    echo "$p|$b|$h|$a|$st|$dirty|$untr|$ms|$flags"
  done
fi

if want local; then
  hdr "local branches  (branch|age_days|upstream|track|ahead_of_base|merge_state|flags)"
  git for-each-ref refs/heads --format='%(refname:short)|%(committerdate:unix)|%(upstream:short)|%(upstream:track,nobracket)' |
  while IFS='|' read -r b ts up tr; do
    flags=""
    [ "$b" = "$BASE" ] && flags="${flags}base "
    [ "$b" = "$CURRENT" ] && flags="${flags}current "
    echo "$WT_BRANCHES" | grep -qxF "$b" && [ "$b" != "$CURRENT" ] && flags="${flags}in-worktree "
    case $b in release/*|releases/*|release-*|stable*|gh-pages|production|prod|staging|develop|dev|hotfix/*|support/*|maint*|lts*|[0-9]*.x|[0-9]*.[0-9]*.x) flags="${flags}long-lived-pattern " ;; esac
    case $tr in *gone*) flags="${flags}upstream-gone " ;; esac
    rb=""
    if [ -n "$up" ] && git show-ref --verify --quiet "refs/remotes/$up"; then rb=$up
    elif [ -n "$REMOTE" ] && git show-ref --verify --quiet "refs/remotes/$REMOTE/$b"; then rb="$REMOTE/$b"
    fi
    if [ -n "$rb" ]; then
      [ "$(git rev-list --count "refs/remotes/$rb..refs/heads/$b" 2>/dev/null)" = 0 ] && flags="${flags}fully-on-remote:$rb "
    elif [ -z "$up" ] && [ "$b" != "$BASE" ]; then flags="${flags}never-pushed "
    fi
    a=$(age "$ts"); [ "$a" -ge "$STALE" ] && flags="${flags}stale "
    if [ "$b" = "$BASE" ]; then ms=- ahead=-
    else
      ms=$(merge_state "refs/heads/$b")
      ahead=$( [ -n "$BASEREF" ] && git rev-list --count "$BASEREF..refs/heads/$b" 2>/dev/null || echo "?")
    fi
    echo "$b|$a|${up:--}|${tr:--}|$ahead|$ms|$flags"
  done
fi

if want tags; then
  hdr "local tags  (tag|type|age_days|semver|on_remote|contained_in_base|flags)"
  [ -n "$REMOTE" ] && [ $OFFLINE = 0 ] && git ls-remote --tags --refs "$REMOTE" 2>/dev/null | sed 's|.*refs/tags/||' | sort > "$TMP.rtags"
  git for-each-ref refs/tags --sort=-creatordate --format='%(refname:short)|%(objecttype)|%(creatordate:unix)' |
  while IFS='|' read -r t ty ts; do
    flags=""
    typ=$([ "$ty" = tag ] && echo annotated || echo lightweight)
    sv=no; echo "$t" | grep -qE '^([A-Za-z0-9_.@/-]*[-/@_])?v?[0-9]+\.[0-9]+(\.[0-9]+)?([-+.][0-9A-Za-z.-]+)?$' && sv=yes
    onr="?"; [ -s "$TMP.rtags" ] && { grep -qxF "$t" "$TMP.rtags" && onr=yes || onr=no; }
    inb="?"; [ -n "$BASEREF" ] && { git merge-base --is-ancestor "refs/tags/$t^{commit}" "$BASEREF" 2>/dev/null && inb=yes || inb=no; }
    echo "$t" | grep -qiE '(^|[/@._-])(tmp|test|wip|backup|bak|old|delete|foo|try)([/@._-]|$)' && flags="${flags}throwaway-name "
    echo "$t|$typ|$(age "$ts")|$sv|$onr|$inb|$flags"
  done
fi

if want stashes; then
  hdr "stashes  (ref|age_days|message)"
  git stash list --format='%gd|%ct|%gs' 2>/dev/null | while IFS='|' read -r r ts m; do echo "$r|$(age "$ts")|$m"; done
fi

exit 0
