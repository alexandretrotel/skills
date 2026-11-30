#!/usr/bin/env bash
# Probe a CLI's behavior against the basics of clig.dev, the way a script sees it (stdout/stderr piped, no TTY).
# Usage: probe.sh [--sub <subcommand>]... [--no-bare] [--real-home] [--timeout N] -- <command to run the cli...>
# Runs help/version checks, and (unless --no-bare) the bare command, an unknown flag and a misspelled
# subcommand, each with a timeout. HOME and XDG_* point to a throwaway directory unless --real-home,
# so a CLI that acts on input it should have rejected only touches scratch files.

SUBS=()
BARE=1
T=5
while [ $# -gt 0 ]; do
  case "$1" in
    --sub) SUBS+=("$2"); shift 2 ;;
    --no-bare) BARE=0; shift ;;
    --timeout) T="$2"; shift 2 ;;
    --real-home) REAL_HOME=1; shift ;;
    --) shift; break ;;
    -h|--help) sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "probe.sh: unexpected '$1' (put the CLI command after --)" >&2; exit 2 ;;
  esac
done
[ $# -gt 0 ] || { echo "probe.sh: missing CLI command after --" >&2; exit 2; }
CMD=("$@")

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
ESC=$(printf '\033')
if [ -z "$REAL_HOME" ]; then
  mkdir -p "$TMP/home"
  export HOME="$TMP/home" XDG_CONFIG_HOME="$TMP/home/.config" XDG_DATA_HOME="$TMP/home/.local/share" \
         XDG_CACHE_HOME="$TMP/home/.cache" XDG_STATE_HOME="$TMP/home/.local/state"
fi
N=0

run() {
  local label="$1" stdin="$2"; shift 2
  N=$((N+1))
  local out="$TMP/$N.out" err="$TMP/$N.err" to="$TMP/$N.to" holder=""
  local start end rc
  if [ "$stdin" = "open-pipe" ]; then
    mkfifo "$TMP/$N.fifo"
    (sleep $((T+3)) >"$TMP/$N.fifo") & holder=$!
    stdin="$TMP/$N.fifo"
  fi
  start=$(date +%s)
  env $ENVSET "${CMD[@]}" "$@" >"$out" 2>"$err" <"$stdin" &
  local pid=$!
  ( sleep "$T"; if kill -0 "$pid" 2>/dev/null; then : >"$to"; kill -TERM "$pid" 2>/dev/null; sleep 1; kill -KILL "$pid" 2>/dev/null; fi ) &
  local w=$!
  wait "$pid" 2>/dev/null; rc=$?
  kill "$w" 2>/dev/null; wait "$w" 2>/dev/null
  [ -n "$holder" ] && { kill "$holder" 2>/dev/null; wait "$holder" 2>/dev/null; }
  end=$(date +%s)

  echo "### $label"
  echo "cmd: ${ENVSET:+$ENVSET }${CMD[*]} $*"
  if [ -f "$to" ]; then
    echo "result: TIMED OUT after ${T}s (killed)"
  else
    echo "exit: $rc  time: $((end-start))s"
  fi
  local ol el
  ol=$(wc -l <"$out" | tr -d ' '); el=$(wc -l <"$err" | tr -d ' ')
  echo "stdout: $ol lines, $(wc -c <"$out" | tr -d ' ') bytes | stderr: $el lines, $(wc -c <"$err" | tr -d ' ') bytes"
  grep -q "$ESC\[" "$out" "$err" 2>/dev/null && echo "flag: ANSI escape codes in piped output"
  grep -q "$(printf '\b')" "$out" "$err" 2>/dev/null && echo "flag: backspace overstrike (man-style bold) in piped output"
  grep -qiE 'did you mean|similar command|perhaps you meant|most similar|close match' "$out" "$err" && echo "flag: suggests a correction"
  grep -qE 'Traceback \(most recent|^panic:|goroutine [0-9]+ \[|stack backtrace:|Exception in thread|^\s+at .+:[0-9]+:[0-9]+\)?$|node:internal' "$out" "$err" && echo "flag: stack trace shown"
  local sum; sum=$(cat "$out" "$err" | cksum)
  if [ -n "$HELPSUM" ] && [ "$sum" = "$HELPSUM" ]; then
    echo "output: identical to --help"
  else
    if [ "$ol" -gt 0 ]; then echo "stdout head:"; head -n 8 "$out" | sed 's/^/  | /'; fi
    if [ "$el" -gt 0 ]; then echo "stderr head:"; head -n 8 "$err" | sed 's/^/  | /'; fi
  fi
  echo
  cp "$out" "$TMP/last.out"; cp "$err" "$TMP/last.err"
}

help_scan() {
  local f="$TMP/help.txt"
  cat "$TMP/last.out" "$TMP/last.err" >"$f"
  echo "### help content ($1)"
  echo "lines: $(wc -l <"$f" | tr -d ' ')"
  grep -qi 'example' "$f" && echo "has: examples section" || echo "missing: examples"
  grep -qE 'https?://' "$f" && echo "has: link (docs/support)" || echo "missing: docs or support link"
  for flag in --version --json --plain --quiet --no-input --dry-run --force --no-color --debug --verbose; do
    grep -q -- "$flag" "$f" && echo "mentions: $flag"
  done
  echo
}

ENVSET=""
echo "# CLI probe: ${CMD[*]}"
echo "(stdout and stderr are pipes, no TTY; timeout ${T}s per run; HOME=${REAL_HOME:+real}${REAL_HOME:-throwaway})"
echo

echo "## Help"
HELPSUM=""
run "--help" /dev/null --help; help_scan "--help"
HELPSUM=$(cat "$TMP/last.out" "$TMP/last.err" | cksum)
run "-h" /dev/null -h
run "help (subcommand style)" /dev/null help

echo "## Version"
run "--version" /dev/null --version
run "-V" /dev/null -V
run "-v" /dev/null -v

echo "## Color"
ENVSET="NO_COLOR=1"; run "--help with NO_COLOR=1" /dev/null --help
ENVSET="TERM=dumb"; run "--help with TERM=dumb" /dev/null --help
ENVSET="FORCE_COLOR=1"; run "--help with FORCE_COLOR=1 (color allowed here)" /dev/null --help
ENVSET=""
run "--help --no-color" /dev/null --help --no-color

if [ "$BARE" = 1 ]; then
  echo "## Bare invocation and bad input"
  run "bare, stdin is an open pipe that never sends data (hang check)" open-pipe
  run "bare, stdin is /dev/null" /dev/null
  run "unknown flag" /dev/null --this-flag-does-not-exist-probe
  run "misspelled subcommand 'hepl'" /dev/null hepl
else
  echo "## Bare invocation and bad input: skipped (--no-bare)"
  echo
fi

for s in "${SUBS[@]}"; do
  echo "## Subcommand: $s"
  run "$s --help" /dev/null "$s" --help; help_scan "$s --help"
  run "$s -h" /dev/null "$s" -h
  run "help $s" /dev/null help "$s"
  [ "$BARE" = 1 ] && run "-h after an unknown flag ($s --probe-x -h)" /dev/null "$s" --probe-x -h
done

if [ -z "$REAL_HOME" ] && [ -n "$(ls -A "$TMP/home" 2>/dev/null)" ]; then
  echo "## Side effects: the CLI wrote to HOME during the probe (it acted on input it should have refused):"
  (cd "$TMP/home" && find . -mindepth 1 | head -20 | sed 's/^/  /')
  echo
fi
echo "# done. Interpret each fact against references/guidelines.md; TTY behavior (prompts, spinners, color on a terminal) is not covered."
