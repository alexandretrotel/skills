#!/usr/bin/env bash
SUBS=() BARE=1 T=5
while [ $# -gt 0 ]; do
  case $1 in
    --sub)
      SUBS+=("$2")
      shift 2
      ;;
    --no-bare)
      BARE=0
      shift
      ;;
    --timeout)
      T=$2
      shift 2
      ;;
    --)
      shift
      break
      ;;
    -h | --help)
      cat <<'USAGE'
Probe a CLI the way a script sees it (stdout/stderr piped, no TTY), with a timeout per run.
Usage: probe.sh [--sub <name>]... [--no-bare] [--timeout N] -- <command...>
HOME and XDG dirs point to a throwaway directory; anything written there is reported.
USAGE
      exit 0
      ;;
    *)
      echo "probe.sh: unexpected '$1' (put the CLI command after --)" >&2
      exit 2
      ;;
  esac
done
[ $# -gt 0 ] || {
  echo "probe.sh: missing CLI command after --" >&2
  exit 2
}
CMD=("$@")

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/home"
export HOME="$TMP/home" XDG_CONFIG_HOME="$TMP/home/.config" XDG_DATA_HOME="$TMP/home/.local/share" \
  XDG_CACHE_HOME="$TMP/home/.cache" XDG_STATE_HOME="$TMP/home/.local/state"
ESC=$(printf '\033')
HELPSUM=""

run() {
  local label=$1 stdin=$2 envs=() rc
  shift 2
  while [ "$1" != "--" ]; do
    envs+=("$1")
    shift
  done
  shift
  local out=$TMP/out err=$TMP/err
  if [ "$stdin" = open-pipe ]; then
    sleep $((T + 1)) | env "${envs[@]}" perl -e 'alarm shift; exec @ARGV' "$T" "${CMD[@]}" "$@" >"$out" 2>"$err"
  else
    env "${envs[@]}" perl -e 'alarm shift; exec @ARGV' "$T" "${CMD[@]}" "$@" <"$stdin" >"$out" 2>"$err"
  fi
  rc=$?
  echo "### $label"
  echo "cmd: ${envs[*]:+${envs[*]} }${CMD[*]} $*"
  [ $rc = 142 ] && echo "result: TIMED OUT after ${T}s" || echo "exit: $rc"
  echo "stdout: $(wc -l <"$out" | tr -d ' ') lines | stderr: $(wc -l <"$err" | tr -d ' ') lines"
  grep -q "$ESC\[" "$out" "$err" && echo "flag: ANSI escape codes in piped output"
  grep -qiE 'did you mean|similar command|perhaps you meant' "$out" "$err" && echo "flag: suggests a correction"
  grep -qE 'Traceback \(most recent|^panic:|stack backtrace:|Exception in thread|node:internal|^\s+at .+:[0-9]+' "$out" "$err" && echo "flag: stack trace shown"
  if [ -n "$HELPSUM" ] && [ "$(cat "$out" "$err" | cksum)" = "$HELPSUM" ]; then
    echo "output: identical to --help"
  else
    [ -s "$out" ] && {
      echo "stdout head:"
      head -8 "$out" | sed 's/^/  | /'
    }
    [ -s "$err" ] && {
      echo "stderr head:"
      head -8 "$err" | sed 's/^/  | /'
    }
  fi
  echo
}

help_scan() {
  cat "$TMP/out" "$TMP/err" >"$TMP/help"
  echo "### help content ($1): $(wc -l <"$TMP/help" | tr -d ' ') lines"
  grep -qi example "$TMP/help" && echo "has: examples" || echo "missing: examples"
  grep -qE 'https?://' "$TMP/help" && echo "has: link" || echo "missing: docs or support link"
  for f in --version --json --plain --quiet --no-input --dry-run --force --no-color --debug; do grep -q -- "$f" "$TMP/help" && echo "mentions: $f"; done
  echo
}

echo "# CLI probe: ${CMD[*]} (piped, no TTY, ${T}s timeout, throwaway HOME)"
echo
echo "## Help"
run "--help" /dev/null -- --help
help_scan --help
HELPSUM=$(cat "$TMP/out" "$TMP/err" | cksum)
run "-h" /dev/null -- -h
run "help" /dev/null -- help

echo "## Version"
for v in --version -V -v; do run "$v" /dev/null -- "$v"; done

echo "## Color"
run "NO_COLOR=1 --help" /dev/null NO_COLOR=1 -- --help
run "TERM=dumb --help" /dev/null TERM=dumb -- --help
run "--help --no-color" /dev/null -- --help --no-color

if [ $BARE = 1 ]; then
  echo "## Bare invocation and bad input"
  run "bare, stdin an open pipe that never sends (hang check)" open-pipe --
  run "bare, stdin /dev/null" /dev/null --
  run "unknown flag" /dev/null -- --this-flag-does-not-exist-probe
  run "misspelled subcommand 'hepl'" /dev/null -- hepl
else
  echo "## Bare invocation and bad input: skipped (--no-bare)"
  echo
fi

for s in "${SUBS[@]}"; do
  echo "## Subcommand: $s"
  run "$s --help" /dev/null -- "$s" --help
  help_scan "$s --help"
  run "$s -h" /dev/null -- "$s" -h
  run "help $s" /dev/null -- help "$s"
done

if [ -n "$(ls -A "$TMP/home")" ]; then
  echo "## Side effects: the CLI wrote to HOME during the probe:"
  (cd "$TMP/home" && find . -mindepth 1 | head -20 | sed 's/^/  /')
fi
