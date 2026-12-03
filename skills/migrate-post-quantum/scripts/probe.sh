#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/lib.sh"

T=third-party

tls() {
  local host=${1%:*} port=443 openssl out group
  [ "$1" != "$host" ] && port=${1##*:}
  openssl=$(modern_openssl) || {
    item "tls:$1" endpoint "TLS $1" $T unknown 1 "no OpenSSL 3.5+ to probe with" "brew install openssl@3"
    return
  }
  out=$(timeout 10 "$openssl" s_client -connect "$host:$port" -servername "$host" -groups X25519MLKEM768:X25519:P-256 </dev/null 2>&1)
  group=$(printf '%s\n' "$out" | grep -oE '(Negotiated TLS1.3 group|Server Temp Key|Peer Temp Key): [A-Za-z0-9_, -]+' | head -1 | sed 's/.*: //')
  if [ -z "$group" ] && ! printf '%s' "$out" | grep -q 'CONNECTED'; then
    item "tls:$1" endpoint "TLS $1" $T unknown 1 "unreachable"
  elif printf '%s' "$group" | grep -qi 'mlkem'; then
    item "tls:$1" endpoint "TLS $1" $T pq 1 "negotiated $group"
  else
    item "tls:$1" endpoint "TLS $1" $T classical 1 "negotiated ${group:-classical}" "Not yours to fix: ask the operator, turn PQ on if it's your CDN or load balancer, or prefer a PQ-ready vendor"
  fi
}

ssh_host() {
  local host=$1 out kex
  out=$(timeout 15 ssh -vv -o BatchMode=yes -o ConnectTimeout=8 -o PreferredAuthentications=none -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=DEBUG2 "$host" true 2>&1)
  kex=$(printf '%s\n' "$out" | grep -oE 'kex: algorithm: [A-Za-z0-9@.-]+' | head -1 | awk '{print $3}')
  case "$kex" in
    "") item "ssh:$host" endpoint "SSH $host" $T unknown 1 "no key exchange (unreachable or blocked)" ;;
    mlkem* | sntrup*) item "ssh:$host" endpoint "SSH $host" $T pq 1 "negotiated $kex" ;;
    *) item "ssh:$host" endpoint "SSH $host" $T classical 1 "negotiated $kex" "Upgrade the server to OpenSSH 9.9+ or ask its operator" ;;
  esac
}

ssh_config_hosts() {
  awk 'tolower($1) == "host" {for (i = 2; i <= NF; i++) if ($i !~ /[*?!]/) print $i}' "$HOME/.ssh/config" 2>/dev/null | sort -u
}

if [ $# -eq 0 ]; then
  echo "usage: probe.sh [ssh:]host[:port]... | --ssh-config" >&2
  exit 2
fi
for target in "$@"; do
  case "$target" in
    --ssh-config) for h in $(ssh_config_hosts); do ssh_host "$h"; done ;;
    ssh:*) ssh_host "${target#ssh:}" ;;
    *) tls "$target" ;;
  esac
done
