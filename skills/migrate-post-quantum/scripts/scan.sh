#!/usr/bin/env bash
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

usage() {
  cat >&2 <<'USAGE'
usage: scan.sh machine [--probe-ssh-config] [--probe TARGET]... [--label TEXT]
       scan.sh project DIR [--probe-endpoints] [--probe TARGET]... [--label TEXT]

Inventories cryptography for post-quantum readiness, saves a snapshot under
${XDG_STATE_HOME:-~/.local/state}/post-quantum/<scope>/ and prints a summary.
TARGET is host[:port] for TLS or ssh:host for SSH. Read-only.
USAGE
}

[ $# -ge 1 ] || { usage; exit 2; }
case "$1" in -h | --help) usage; exit 0 ;; esac
command -v jq >/dev/null || { echo "scan.sh: jq is required" >&2; exit 2; }
kind=$1
shift
dir=""
if [ "$kind" = project ]; then
  [ $# -ge 1 ] || { usage; exit 2; }
  dir=$(cd "$1" && pwd) || exit 2
  shift
elif [ "$kind" != machine ]; then
  usage
  exit 2
fi

label="" probe_cfg=0 probe_eps=0 targets=()
while [ $# -gt 0 ]; do
  case "$1" in
    --label) label=$2; shift 2 ;;
    --probe) targets+=("$2"); shift 2 ;;
    --probe-ssh-config) probe_cfg=1; shift ;;
    --probe-endpoints) probe_eps=1; shift ;;
    *) echo "scan.sh: unknown option $1" >&2; usage; exit 2 ;;
  esac
done

if [ "$kind" = machine ]; then
  scope="machine-$(hostname -s | tr '[:upper:]' '[:lower:]')"
  items=$(bash "$here/machine.sh")
  [ "$probe_cfg" = 1 ] && targets+=(--ssh-config)
else
  scope="project-$(basename "$dir" | tr '[:upper:]' '[:lower:]')-$(printf '%s' "$dir" | shasum | cut -c1-6)"
  items=$(bash "$here/project.sh" "$dir")
  if [ "$probe_eps" = 1 ]; then
    while read -r h; do [ -n "$h" ] && targets+=("$h"); done < <(LIST_ENDPOINTS=1 bash "$here/project.sh" "$dir" | grep -v '^{')
  fi
fi
[ ${#targets[@]} -gt 0 ] && items="$items"$'\n'"$(bash "$here/probe.sh" "${targets[@]}")"

out_dir="${XDG_STATE_HOME:-$HOME/.local/state}/post-quantum/$scope"
mkdir -p "$out_dir"
chmod 700 "${XDG_STATE_HOME:-$HOME/.local/state}/post-quantum"
ts=$(date -u +%Y%m%dT%H%M%SZ)
file="$out_dir/$ts.json"
printf '%s\n' "$items" | grep '^{' | jq -s --arg kind "$kind" --arg scope "$scope" --arg dir "$dir" --arg label "$label" --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  '{kind: $kind, scope: $scope, path: $dir, label: $label, taken_at: $ts, items: (unique_by(.id))}' >"$file"
echo "$file"
jq -r -f "$here/summary.jq" "$file"
