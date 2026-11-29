#!/usr/bin/env bash
# clean-git audit — READ-ONLY. Inventories what a Git cleanup has to decide about:
# worktrees, local branches, remote branches, tags, stashes and open pull requests.
# It never deletes, prunes, fetches, pushes, closes or writes anything (no ref, config or file changes).
# Network: `git ls-remote` and `gh` reads only, both skippable with --offline.
#
# Usage: audit.sh [--offline] [--remote NAME] [--base BRANCH] [--stale-days N] [section ...]
# Sections: repo worktrees local remote tags stashes prs   (default: all)
#
# Output is pipe-separated rows under "== section ==" headers, one row per item, so it can be read
# by a human or an agent. Ages are in days. Flags in [brackets] are hints, not verdicts.
set -u
export LC_ALL=C GIT_TERMINAL_PROMPT=0 GH_PROMPT_DISABLED=1 GH_NO_UPDATE_NOTIFIER=1 NO_COLOR=1

OFFLINE=0 REMOTE="" BASE="" STALE=90 SECTIONS=""
while [ $# -gt 0 ]; do
  case $1 in
    --offline) OFFLINE=1 ;;
    --remote) REMOTE=$2; shift ;;
    --base) BASE=$2; shift ;;
    --stale-days) STALE=$2; shift ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) SECTIONS="$SECTIONS $1" ;;
  esac
  shift
done
[ -z "$SECTIONS" ] && SECTIONS="repo worktrees local remote tags stashes prs"

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not a git repository: $(pwd)"; exit 1; }
cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" || exit 1

have() { command -v "$1" >/dev/null 2>&1; }
hdr()  { printf '\n== %s ==\n' "$1"; }
NOW=$(date +%s)
age()  { [ -n "$1" ] && echo $(( (NOW - $1) / 86400 )) || echo "?"; }
want() { case " $SECTIONS " in *" $1 "*) return 0 ;; esac; return 1; }

# ---------- context ----------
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
# Compare against the remote's copy of the base when it exists: a stale local main hides merges.
BASEREF=$BASE
[ -n "$REMOTE" ] && git show-ref --verify --quiet "refs/remotes/$REMOTE/$BASE" && BASEREF="$REMOTE/$BASE"
CURRENT=$(git branch --show-current 2>/dev/null)

# Branches checked out in any worktree (cannot be deleted while checked out).
WT_BRANCHES=$(git worktree list --porcelain 2>/dev/null | sed -n 's|^branch refs/heads/||p')

# Forge / PR data (GitHub via gh). Kept in a temp file, removed on exit.
TMP=$(mktemp "${TMPDIR:-/tmp}/clean-git.XXXXXX"); trap 'rm -f "$TMP" "$TMP".*' EXIT
FORGE="none"
URL=$( [ -n "$REMOTE" ] && git remote get-url "$REMOTE" 2>/dev/null )
case $URL in *github*) FORGE=github ;; *gitlab*) FORGE=gitlab ;; *bitbucket*) FORGE=bitbucket ;; *codeberg*|*gitea*|*forgejo*) FORGE=gitea ;; esac
GH_OK=0
if [ $OFFLINE = 0 ] && [ $FORGE = github ] && have gh && gh auth status >/dev/null 2>&1; then
  GH_OK=1
  gh pr list --state open --limit 500 \
    --json number,title,author,createdAt,updatedAt,isDraft,headRefName,baseRefName,mergeable,reviewDecision,url,isCrossRepository,labels \
    --template '{{range .}}{{.number}}|{{.headRefName}}|{{.baseRefName}}|{{.isDraft}}|{{.isCrossRepository}}|{{.createdAt}}|{{.updatedAt}}|{{.author.login}}|{{.mergeable}}|{{.reviewDecision}}|{{range .labels}}{{.name}},{{end}}|{{.title}}|{{.url}}{{"\n"}}{{end}}' \
    > "$TMP.prs" 2>/dev/null || : > "$TMP.prs"
  gh release list --limit 1000 --json tagName,isDraft,isPrerelease,publishedAt \
    --template '{{range .}}{{.tagName}}|{{.isDraft}}|{{.isPrerelease}}|{{.publishedAt}}{{"\n"}}{{end}}' \
    > "$TMP.rel" 2>/dev/null || : > "$TMP.rel"
  gh repo view --json visibility,isFork,isArchived,stargazerCount,forkCount --template \
    '{{.visibility}}|fork={{.isFork}}|archived={{.isArchived}}|stars={{.stargazerCount}}|forks={{.forkCount}}' \
    > "$TMP.repo" 2>/dev/null || : > "$TMP.repo"
fi
[ -f "$TMP.prs" ] || : > "$TMP.prs"; [ -f "$TMP.rel" ] || : > "$TMP.rel"
open_pr_for() { awk -F'|' -v b="$1" '$2==b && $5=="false" {printf "%s#%s", s, $1; s=","}' "$TMP.prs"; }

# merged STATUS for ref $1 against $BASEREF: merged | squash-merged | rebased | unmerged
merge_state() {
  local ref=$1 mb tree tmpc
  [ -z "$BASEREF" ] && { echo "?"; return; }
  if git merge-base --is-ancestor "$ref" "$BASEREF" 2>/dev/null; then echo merged; return; fi
  mb=$(git merge-base "$BASEREF" "$ref" 2>/dev/null) || { echo unrelated; return; }
  # Squash merge: one commit equal to the whole branch diff already exists on base.
  tree=$(git rev-parse "$ref^{tree}" 2>/dev/null)
  tmpc=$(git commit-tree "$tree" -p "$mb" -m _ 2>/dev/null)   # dangling object only; no ref is written
  if [ -n "$tmpc" ] && [ "$(git cherry "$BASEREF" "$tmpc" 2>/dev/null | cut -c1)" = "-" ]; then echo squash-merged; return; fi
  # Rebase/cherry-pick merge: every commit has a patch-equivalent on base.
  if [ -z "$(git cherry "$BASEREF" "$ref" 2>/dev/null | grep '^+')" ]; then echo rebased; return; fi
  echo unmerged
}

# ---------- repo ----------
if want repo; then
  hdr repo
  echo "path: $(pwd)"
  echo "remotes: $(git remote | tr '\n' ' ')"
  echo "remote: ${REMOTE:-none} ($URL) forge: $FORGE gh: $([ $GH_OK = 1 ] && echo ok || echo unavailable)"
  [ -s "${TMP}.repo" ] && echo "github: $(cat "$TMP.repo")"
  echo "base: ${BASE:-?} (compared against ${BASEREF:-?}) current: ${CURRENT:-detached}"
  FH=$(git rev-parse --git-path FETCH_HEAD)
  if [ -f "$FH" ]; then
    echo "last fetch: $(age "$(date -r "$FH" +%s 2>/dev/null || stat -c %Y "$FH")") day(s) ago"
  else
    echo "last fetch: never"
  fi
  echo "uncommitted changes here: $(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
  for f in package.json Cargo.toml pyproject.toml setup.py go.mod composer.json *.gemspec pubspec.yaml mix.exs build.gradle pom.xml *.podspec Package.swift deno.json jsr.json; do
    [ -f "$f" ] && echo "package manifest: $f"
  done
  [ -f LICENSE ] || [ -f LICENSE.md ] || [ -f COPYING ] && echo "license file: yes"
  ls .github/workflows/*.y*ml 2>/dev/null | while read -r w; do
    grep -qiE 'tags:|release|publish' "$w" && echo "release-ish workflow: $w"
  done
  [ -f .github/CODEOWNERS ] && echo "codeowners: yes"
  echo "stale threshold: $STALE days"
fi

# ---------- worktrees ----------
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
    case $b in "("*|"$BASE") ;; *) ms=$(merge_state "refs/heads/$b"); pr=$(open_pr_for "$b"); [ -n "$pr" ] && flags="${flags}open-pr:$pr " ;; esac
    [ "$a" != "?" ] && [ "$a" -ge "$STALE" ] && flags="${flags}stale "
    echo "$p|$b|$h|$a|$st|$dirty|$untr|$ms|$flags"
  done
fi

# ---------- local branches ----------
if want local; then
  hdr "local branches  (branch|age_days|upstream|track|ahead_of_base|merge_state|last_author|flags)"
  git for-each-ref refs/heads --format='%(refname:short)|%(committerdate:unix)|%(upstream:short)|%(upstream:track,nobracket)|%(authorname)' |
  while IFS='|' read -r b ts up tr au; do
    flags=""
    [ "$b" = "$BASE" ] && flags="${flags}base "
    [ "$b" = "$CURRENT" ] && flags="${flags}current "
    echo "$WT_BRANCHES" | grep -qxF "$b" && [ "$b" != "$CURRENT" ] && flags="${flags}in-worktree "
    case $tr in *gone*) flags="${flags}upstream-gone " ;; esac
    if [ -z "$up" ] && [ "$b" != "$BASE" ]; then
      if [ -n "$REMOTE" ] && git show-ref --verify --quiet "refs/remotes/$REMOTE/$b"; then flags="${flags}no-upstream-but-on-remote "
      else flags="${flags}never-pushed "; fi
    fi
    pr=$(open_pr_for "$b"); [ -n "$pr" ] && flags="${flags}open-pr:$pr "
    a=$(age "$ts"); [ "$a" -ge "$STALE" ] && flags="${flags}stale "
    if [ "$b" = "$BASE" ]; then ms=- ahead=-
    else
      ms=$(merge_state "refs/heads/$b")
      ahead=$( [ -n "$BASEREF" ] && git rev-list --count "$BASEREF..refs/heads/$b" 2>/dev/null || echo "?")
    fi
    echo "$b|$a|${up:--}|${tr:--}|$ahead|$ms|$au|$flags"
  done
fi

# ---------- remote branches ----------
if want remote; then
  hdr "remote branches on ${REMOTE:-none}  (branch|age_days|ahead_of_base|merge_state|last_author|flags)"
  if [ -n "$REMOTE" ]; then
    if [ $OFFLINE = 0 ]; then
      git ls-remote --heads "$REMOTE" 2>/dev/null | sed 's|.*refs/heads/||' | sort > "$TMP.live"
      [ -s "$TMP.live" ] || echo "(could not reach $REMOTE; showing remote-tracking refs as of last fetch)"
    fi
    git for-each-ref "refs/remotes/$REMOTE" --format='%(refname:short)|%(committerdate:unix)|%(authorname)|%(symref)' |
    while IFS='|' read -r rb ts au sym; do
      [ -n "$sym" ] && continue
      b=${rb#"$REMOTE"/}; [ "$b" = HEAD ] && continue
      flags=""
      [ "$b" = "$BASE" ] && flags="${flags}base "
      case $b in release/*|releases/*|release-*|stable*|v[0-9]*|gh-pages|production|prod|staging|develop|dev|hotfix/*|support/*|maint*|lts*|[0-9]*.x|[0-9]*.[0-9]*.x) flags="${flags}long-lived-pattern " ;; esac
      [ -s "$TMP.live" ] && ! grep -qxF "$b" "$TMP.live" && flags="${flags}already-deleted-on-remote "
      git show-ref --verify --quiet "refs/heads/$b" && flags="${flags}has-local "
      pr=$(open_pr_for "$b"); [ -n "$pr" ] && flags="${flags}open-pr:$pr "
      a=$(age "$ts"); [ "$a" -ge "$STALE" ] && flags="${flags}stale "
      if [ "$b" = "$BASE" ]; then ms=- ahead=-
      else
        ms=$(merge_state "refs/remotes/$rb")
        ahead=$(git rev-list --count "$BASEREF..refs/remotes/$rb" 2>/dev/null || echo "?")
      fi
      echo "$b|$a|$ahead|$ms|$au|$flags"
    done
    if [ $GH_OK = 1 ]; then
      prot=$(gh api "repos/{owner}/{repo}/branches?protected=true&per_page=100" --jq '.[].name' 2>/dev/null | tr '\n' ' ')
      echo "protected on GitHub: ${prot:-none or unknown}"
    fi
  else
    echo "(no remote configured)"
  fi
fi

# ---------- tags ----------
if want tags; then
  hdr "tags  (tag|type|age_days|semver|on_remote|release|contained_in_base|flags)"
  [ -n "$REMOTE" ] && [ $OFFLINE = 0 ] && git ls-remote --tags --refs "$REMOTE" 2>/dev/null | sed 's|.*refs/tags/||' | sort > "$TMP.rtags"
  git for-each-ref refs/tags --sort=-creatordate --format='%(refname:short)|%(objecttype)|%(creatordate:unix)' |
  while IFS='|' read -r t ty ts; do
    flags=""
    typ=$([ "$ty" = tag ] && echo annotated || echo lightweight)
    sv=no; echo "$t" | grep -qE '^([A-Za-z0-9_.@/-]*[-/@_])?v?[0-9]+\.[0-9]+(\.[0-9]+)?([-+.][0-9A-Za-z.-]+)?$' && sv=yes
    onr="?"; [ -f "$TMP.rtags" ] && { grep -qxF "$t" "$TMP.rtags" && onr=yes || onr=no; }
    rel="n/a"; [ $GH_OK = 1 ] && { rel=$(awk -F'|' -v t="$t" '$1==t{print ($2=="true"?"draft":($3=="true"?"prerelease":"release"))}' "$TMP.rel"); [ -z "$rel" ] && rel=no; }
    inb="?"; [ -n "$BASEREF" ] && { git merge-base --is-ancestor "refs/tags/$t^{commit}" "$BASEREF" 2>/dev/null && inb=yes || inb=no; }
    # whole tokens only, so release tags like @scope/retry@1.0.0 or latest aren't flagged
    echo "$t" | grep -qiE '(^|[/@._-])(tmp|test|wip|backup|bak|old|delete|foo|try)([/@._-]|$)' && flags="${flags}throwaway-name "
    echo "$t|$typ|$(age "$ts")|$sv|$onr|$rel|$inb|$flags"
  done
  [ -f "$TMP.rtags" ] && { git tag | sort > "$TMP.ltags"; comm -13 "$TMP.ltags" "$TMP.rtags" | sed 's/^/remote-only tag (not fetched locally): /'; }
fi

# ---------- stashes ----------
if want stashes; then
  hdr "stashes  (ref|age_days|message)"
  git stash list --format='%gd|%ct|%gs' 2>/dev/null | while IFS='|' read -r r ts m; do echo "$r|$(age "$ts")|$m"; done
fi

# ---------- pull requests ----------
if want prs; then
  hdr "open pull requests  (number|head|base|draft|fork|created_days|updated_days|author|mergeable|review|labels|title|url|flags)"
  if [ $GH_OK = 1 ]; then
    while IFS='|' read -r n h bb d x c u au mg rv lb ti url; do
      [ -z "$n" ] && continue
      cd_=$(age "$(date -d "$c" +%s 2>/dev/null || date -j -u -f '%Y-%m-%dT%H:%M:%SZ' "$c" +%s 2>/dev/null)")
      ud=$(age "$(date -d "$u" +%s 2>/dev/null || date -j -u -f '%Y-%m-%dT%H:%M:%SZ' "$u" +%s 2>/dev/null)")
      flags=""
      [ "$ud" != "?" ] && [ "$ud" -ge "$STALE" ] && flags="${flags}stale "
      [ "$mg" = CONFLICTING ] && flags="${flags}conflicts "
      [ "$x" = false ] && [ -s "$TMP.live" ] && ! grep -qxF "$h" "$TMP.live" && flags="${flags}head-branch-missing "
      [ "$x" = false ] && git show-ref --verify --quiet "refs/remotes/$REMOTE/$h" && {
        s=$(merge_state "refs/remotes/$REMOTE/$h"); [ "$s" != unmerged ] && flags="${flags}content-already-on-base:$s "; }
      echo "$n|$h|$bb|$d|$x|$cd_|$ud|$au|$mg|${rv:--}|${lb%,}|$ti|$url|$flags"
    done < "$TMP.prs"
  else
    case $FORGE in
      github) echo "(gh unavailable or not logged in: use the forge's MCP/API tools, or \`gh auth login\`)" ;;
      gitlab) echo "(GitLab remote: use \`glab mr list --state opened\` or the GitLab API)" ;;
      none)   echo "(no recognized forge remote)" ;;
      *)      echo "($FORGE remote: use its CLI/API to list open pull requests)" ;;
    esac
    [ $OFFLINE = 1 ] && echo "(--offline: skipped)"
  fi
fi

exit 0
