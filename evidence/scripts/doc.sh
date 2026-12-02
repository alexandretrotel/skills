#!/usr/bin/env bash
# Read documentation in its cheapest form.
#
#   doc.sh llms <url>             find llms.txt for a docs site; print where, size and its first lines
#   doc.sh get  <url> [pattern]   fetch the best text variant of a page (.md, Accept: text/markdown,
#                                 raw text, stripped HTML). With a pattern: only matching lines with
#                                 context. Without one: the whole page if small, else its outline.
#
# Env: DOC_MAX (bytes printed in full, default 12000), DOC_CTX (context lines, default 6).
set -uo pipefail

MAX=${DOC_MAX:-12000}
CTX=${DOC_CTX:-6}
UA="doc.sh (docs reader)"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }

# fetch <url> <outfile> [accept] -> prints "code content-type"
fetch() {
  curl -sL --max-time 20 -A "$UA" ${3:+-H "Accept: $3"} -o "$2" -w '%{http_code} %{content_type}' "$1" 2>/dev/null
}

is_text() { case "$1" in *text/markdown*|*text/plain*|*text/x-markdown*) return 0;; esac; return 1; }

strip_html() {
  python3 -I -c '
import sys, html.parser
class P(html.parser.HTMLParser):
    skip = {"script","style","noscript","svg","nav","footer","header","head"}
    def __init__(s): super().__init__(); s.d=0; s.out=[]
    def handle_starttag(s,t,a):
        if t in s.skip: s.d+=1
        elif t in ("h1","h2","h3","h4"): s.out.append("\n"+"#"*int(t[1])+" ")
        elif t in ("p","li","pre","tr","br","div"): s.out.append("\n")
    def handle_endtag(s,t):
        if t in s.skip and s.d: s.d-=1
    def handle_data(s,x):
        if not s.d: s.out.append(x)
p=P(); p.feed(open(sys.argv[1],encoding="utf-8",errors="replace").read())
import re; print(re.sub(r"\n\s*\n+","\n\n","".join(p.out)).strip())
' "$1"
}

show() { # show <file> <label> [pattern]
  local f=$1 label=$2 pat=${3:-}
  local bytes; bytes=$(wc -c <"$f" | tr -d ' ')
  echo "== $label ($bytes bytes)"
  if [ -n "$pat" ]; then
    if ! grep -n -i -E -C "$CTX" -- "$pat" "$f" | head -n 200; then
      echo "(no match for /$pat/; outline below)"
      grep -n -E '^#{1,4} ' "$f" | head -n 80
    fi
  elif [ "$bytes" -le "$MAX" ]; then
    cat "$f"
  else
    echo "(large: outline only; rerun with a pattern to read a section)"
    grep -n -E '^#{1,4} |^- \[' "$f" | head -n 120
  fi
}

cmd=${1:-}; url=${2:-}
[ -z "$cmd" ] || [ -z "$url" ] && usage
case "$url" in http*) ;; *) url="https://$url";; esac
url=${url%/}

case "$cmd" in
  llms)
    origin=$(printf '%s' "$url" | sed -E 's#^(https?://[^/]+).*#\1#')
    tried=""
    for c in "$url/llms.txt" "$url/docs/llms.txt" "$origin/llms.txt" "$origin/docs/llms.txt" "$origin/latest/llms.txt"; do
      case " $tried " in *" $c "*) continue;; esac; tried="$tried $c"
      read -r code ctype < <(fetch "$c" "$TMP/l")
      if [ "$code" = 200 ] && is_text "$ctype"; then
        echo "found: $c"
        full=${c%llms.txt}llms-full.txt
        read -r fcode fctype < <(curl -sIL --max-time 10 -A "$UA" -o /dev/null -w '%{http_code} %{content_type}' "$full")
        [ "$fcode" = 200 ] && is_text "$fctype" && echo "also: $full (whole site; grep it with: doc.sh get $full <pattern>)"
        show "$TMP/l" "$c" "${3:-}"
        exit 0
      fi
    done
    echo "no llms.txt found (tried:$tried)"; exit 1 ;;
  get)
    pat=${3:-}
    base=${url%%#*}
    # 1. URL already points at text
    # 2. <url>.md and <url>/index.md   3. Accept: text/markdown   4. HTML stripped
    for c in "$base" "$base.md" "$base/index.md"; do
      case "$c" in *.md.md|*.txt.md|*.md/index.md|*.txt/index.md) continue;; esac
      read -r code ctype < <(fetch "$c" "$TMP/p")
      if [ "$code" = 200 ] && is_text "$ctype"; then show "$TMP/p" "$c [$ctype]" "$pat"; exit 0; fi
    done
    read -r code ctype < <(fetch "$base" "$TMP/p" "text/markdown, text/plain;q=0.9, text/html;q=0.1")
    if [ "$code" = 200 ] && is_text "$ctype"; then show "$TMP/p" "$base [negotiated $ctype]" "$pat"; exit 0; fi
    if [ "$code" = 200 ]; then
      strip_html "$TMP/p" >"$TMP/s" 2>/dev/null || { echo "could not parse HTML from $base"; exit 1; }
      show "$TMP/s" "$base [HTML stripped; no markdown variant]" "$pat"; exit 0
    fi
    echo "fetch failed: $base (HTTP $code)"; exit 1 ;;
  *) usage ;;
esac
