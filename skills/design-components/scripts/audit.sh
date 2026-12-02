#!/usr/bin/env bash

usage() {
  cat <<'TXT'
Grep React component sources for common components.build violations. Hits are leads, not verdicts:
read each one in context before reporting it. Silence does not mean compliant: keyboard maps, focus,
controlled state and docs need reading or running the component.
Usage: audit.sh [path ...]   (default: .; scans .tsx/.jsx, skips node_modules, dist, build, .next, tests)
TXT
}
case ${1-} in -h|--help) usage; exit 0 ;; esac
[ $# -gt 0 ] || set -- .
for p in "$@"; do [ -e "$p" ] || { echo "audit.sh: no such path '$p'" >&2; exit 2; }; done

FILES=$(find "$@" -type f \( -name '*.tsx' -o -name '*.jsx' \) \
  -not -path '*/node_modules/*' -not -path '*/dist/*' -not -path '*/build/*' -not -path '*/.next/*' \
  -not -name '*.test.*' -not -name '*.spec.*' -not -name '*.stories.*' 2>/dev/null)
[ -n "$FILES" ] || { echo "audit.sh: no .tsx/.jsx files under: $*" >&2; exit 1; }
N=0

hit() {
  local rule=$1 msg=$2 re=$3 skip=${4-}
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    printf '%-4s %s  %s  | %s\n' "$rule" "${line%%:*}:$(echo "$line" | cut -d: -f2)" "$msg" \
      "$(echo "$line" | cut -d: -f3- | sed 's/^[[:space:]]*//' | cut -c1-100)"
    N=$((N+1))
  done < <(echo "$FILES" | tr '\n' '\0' | xargs -0 grep -nE "$re" 2>/dev/null | if [ -n "$skip" ]; then grep -vE "$skip"; else cat; fi)
}

filehit() {
  local rule=$1 msg=$2 has=$3 lacks=$4 f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    if grep -qE "$has" "$f" && ! grep -qE "$lacks" "$f"; then
      printf '%-4s %s  %s\n' "$rule" "$f" "$msg"; N=$((N+1))
    fi
  done <<< "$FILES"
}

clickable() {
  local f
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    awk -v f="$f" '
      {
        line = $0
        while (match(line, /<[a-zA-Z][a-zA-Z0-9.]*/)) {
          tag = substr(line, RSTART + 1, RLENGTH - 1); start = NR; text = ""; role = 0
          line = substr(line, RSTART + RLENGTH)
        }
        if ($0 ~ /role=/) role = 1
        if ($0 ~ /onClick=/ && tag ~ /^(div|span|li|td|tr|img|p|section|article|label)$/ && !role)
          printf "A1   %s:%d  clickable <%s> is not keyboard reachable; use a button or link (opened line %d)\n", f, NR, tag, start
      }' "$f"
  done <<< "$FILES"
}
CLICK=$(clickable); [ -z "$CLICK" ] || { echo "$CLICK"; N=$((N+$(echo "$CLICK" | wc -l))); }
hit A4 "positive tabIndex breaks tab order" 'tabIndex=\{?["'"'"']?[1-9]'
hit A6 "focus outline removed without a focus-visible style" 'outline:[[:space:]]*none|outline-none' 'focus-visible'
hit A10 "zoom blocked" 'user-scalable=no|maximum-scale=1'
hit A3 "img without alt" '<img[[:space:]>]' 'alt='
hit D1 "per-state class prop; use data-state" '(open|closed|active|selected|disabled)ClassName|classes=\{\{'
hit Y2 "className built by concatenation; use cn()" 'className=\{`|className=\{[^}]*["'"'"'][[:space:]]*\+'
hit Y5 "interpolated arbitrary value is never generated; use a CSS variable" '-\[\$\{'
hit R4 "untyped polymorphic/any props" '\bas[?]?:[[:space:]]*any|\}:[[:space:]]*any\)'
hit Y4 "raw palette color in component; prefer a semantic token" '(bg|text|border|ring|fill|stroke)-(red|blue|green|gray|slate|zinc|neutral|stone|yellow|orange|purple|pink|indigo|sky|emerald|rose|amber|violet|teal|cyan|lime|fuchsia)-[0-9]{2,3}'

EXPORTS='export[[:space:]]+(default[[:space:]]+)?(function|const)[[:space:]]+[A-Z]'
filehit P3 "exports a component but never spreads rest props" "$EXPORTS" '\{\.\.\.[a-zA-Z]+\}'
filehit D2 "exports a component but sets no data-slot" "$EXPORTS" 'data-slot'
filehit Y2 "takes a className prop but never calls cn()/twMerge/clsx" 'className\??:|[{,][[:space:]]*className[[:space:]]*[,}]' '\b(cn|twMerge|clsx|cva)\(|@stylexjs'
filehit A9 "input with placeholder but no label or aria-label in file" '<input[^>]*placeholder' '<label|aria-label|aria-labelledby'

echo "--" >&2
echo "$N lead(s) in $(echo "$FILES" | wc -l | tr -d ' ') file(s). Confirm each by reading the code." >&2
