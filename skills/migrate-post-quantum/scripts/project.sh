#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/lib.sh"

dir="${1:-.}"
cd "$dir" || exit 2
Y=yours

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  files() { git ls-files --cached --others --exclude-standard; }
else
  files() { find . -type f -not -path '*/node_modules/*' -not -path '*/.git/*' -not -path '*/target/*' -not -path '*/.venv/*' | sed 's|^\./||'; }
fi
ALL=$(files)
has() { grep -qE "$1" <<<"$ALL"; }
first() { printf '%s\n' "$ALL" | grep -E "$1" | head -1; }

go_mod() {
  local f v
  f=$(first '(^|/)go\.mod$') || return 0
  [ -n "$f" ] || return 0
  v=$(awk '$1 == "go" {print $2; exit}' "$f")
  if ver_ge "$v" 1.24; then
    item "go:$f" dependency "Go version ($f)" $Y pq 1 "go $v"
  else
    item "go:$f" dependency "Go version ($f)" $Y classical 1 "go $v: older go lines keep ML-KEM off even on a new toolchain" "Set go 1.24+ in go.mod"
  fi
}

node_version() {
  local f v
  for f in .node-version .nvmrc; do
    [ -f "$f" ] && v=$(tr -d 'v \n' <"$f") && break
  done
  [ -z "${v:-}" ] && [ -f package.json ] && v=$(jq -r '.engines.node // empty' package.json | grep -oE '[0-9]+(\.[0-9]+)*' | head -1)
  [ -z "${v:-}" ] && [ -f package.json ] && jq -e '.packageManager // "" | startswith("bun@")' package.json >/dev/null 2>&1 && {
    item node:bun dependency "Bun runtime" $Y unknown 1 "$(jq -r .packageManager package.json)" "Probe a PQ endpoint from Bun to confirm its TLS groups"
    return 0
  }
  [ -n "${v:-}" ] || return 0
  if ver_ge "$v" 24.5 || { ver_ge "$v" 22.20 && ! ver_ge "$v" 23; }; then
    item node:version dependency "Node.js version" $Y pq 1 "node $v"
  else
    item node:version dependency "Node.js version" $Y classical 1 "node $v" "Node 24.5+ or 22.20+ (OpenSSL 3.5)"
  fi
}

rust_tls() {
  [ -f Cargo.lock ] || return 0
  local v
  v=$(awk '/^name = "rustls"$/ {getline; gsub(/"/, "", $3); print $3; exit}' Cargo.lock)
  [ -n "$v" ] || return 0
  if ver_ge "$v" 0.23.27; then item rust:rustls dependency "rustls" $Y pq 1 "rustls $v"; else item rust:rustls dependency "rustls" $Y classical 1 "rustls $v" "cargo update -p rustls to 0.23.27+ (X25519MLKEM768 default with aws-lc-rs)"; fi
}

python_tls() {
  has '(^|/)(pyproject\.toml|requirements[^/]*\.txt)$' || return 0
  local v
  v=$(printf '%s\n' "$ALL" | grep -E '(^|/)(pyproject\.toml|requirements[^/]*\.txt|uv\.lock)$' | while IFS= read -r f; do grep -hoE 'cryptography[=>~ ]+[0-9.]+' "$f" 2>/dev/null; done | head -1)
  item python:tls dependency "Python TLS" $Y unknown 1 "uses the OpenSSL Python links (${v:-cryptography not pinned})" "Run on a Python linked to OpenSSL 3.5+; check the deploy image too"
}

docker_bases() {
  local f img
  for f in $(printf '%s\n' "$ALL" | grep -E '(^|/)(Dockerfile[^/]*|Containerfile)$'); do
    while read -r img; do
      case "$img" in
        node:1[0-9]* | node:2[0-1]* | python:3.[0-9]-* | golang:1.1* | golang:1.2[0-3]* | *:latest | ubuntu:2[0-3]* | debian:bookworm* | debian:12*)
          item "docker:$f:$img" dependency "Base image $img ($f)" $Y classical 1 "$img" "Use a base with OpenSSL 3.5+ (Debian 13, Ubuntu 26.04, Alpine 3.22+) or a recent language image; pin it"
          ;;
        *) item "docker:$f:$img" dependency "Base image $img ($f)" $Y unknown 1 "$img" "Check its OpenSSL version: docker run --rm <image> openssl version" ;;
      esac
    done < <(awk 'toupper($1) == "FROM" {print $2}' "$f" | grep -v '^\$')
  done
}

grep_code() {
  local pattern=$1 id=$2 name=$3 status=$4 priority=$5 fix=$6 hits
  hits=$(printf '%s\n' "$ALL" | grep -vE '(^|/)(node_modules|vendor|dist|build|target)/|\.(lock|svg|png|jpg|min\.js)$|lock\.(json|yaml)$' | xargs grep -nIE "$pattern" 2>/dev/null | head -5)
  [ -n "$hits" ] || return 0
  item "$id" code "$name" $Y "$status" "$priority" "$(printf '%s' "$hits" | cut -c1-160 | tr '\n' ';')" "$fix"
}

server_config() {
  grep_code 'ssl_ecdh_curve|ssl_conf_command +Groups|tls-groups|ecdhCurve|CurvePreferences|jdk\.tls\.namedGroups|set_groups|curves_list|SSL_CTX_set1_groups' code:groups "Hard-coded TLS groups" classical 1 "Remove the override or put X25519MLKEM768 first (nginx: ssl_ecdh_curve X25519MLKEM768:X25519; Go: drop CurvePreferences or add tls.X25519MLKEM768)"
  grep_code 'KexAlgorithms' code:ssh-kex "Hard-coded SSH key exchange" classical 1 "Put mlkem768x25519-sha256,sntrup761x25519-sha512 first"
  grep_code 'rsa\.GenerateKey|ecdh\.P256|generateKeyPair(Sync)?\(.(rsa|ec|x25519)|KeyPairGenerator\.getInstance\(.(RSA|EC)|RSA\.generate|rsa\.generate_private_key|ec\.generate_private_key|X25519PrivateKey' code:asym-keys "Classical key generation in code" classical 2 "Use hybrid ML-KEM (X25519MLKEM768 / X-Wing) for key exchange or encryption; keep classical signatures until PQ ones are deployable"
  grep_code '"alg"\s*:\s*"(RS|ES|PS)[0-9]+"|algorithm[s]?\s*[:=]\s*\[?["'"'"'](RS|ES|PS)[0-9]+|SigningMethod(RS|ES|PS)[0-9]+|SignatureAlgorithm\.(RS|ES|PS)[0-9]+' code:jwt "JWT signing algorithm" no-pq-yet 3 "No PQ JWT algorithm standardized for production yet; track (ML-DSA for JOSE is a draft)"
  grep_code 'sslmode=(disable|allow|prefer)' code:db-tls "Database connection without enforced TLS" classical 1 "sslmode=verify-full, and a Postgres built on OpenSSL 3.5+ for PQ key exchange"
}

keys_in_repo() {
  local hits
  hits=$(printf '%s\n' "$ALL" | grep -vE '(^|/)node_modules/' | xargs grep -lIE -- '-----BEGIN ([A-Z]+ )?PRIVATE KEY-----' 2>/dev/null | head -5 | tr '\n' ' ')
  [ -n "$hits" ] && item code:private-keys code "Private keys committed" $Y classical 1 "$hits" "Remove them from the repo and history, rotate, store in a secret manager"
  return 0
}

endpoints() {
  printf '%s\n' "$ALL" | grep -vE '(^|/)(node_modules|vendor|dist)/|\.(lock|svg|png|jpg|md)$|lock\.(json|yaml)$' | xargs grep -hoIE 'https://[a-zA-Z0-9.-]+\.[a-z]{2,}' 2>/dev/null | sed 's|https://||' | grep -vE '(^|\.)(example\.(com|org)|localhost|schema\.org|w3\.org)$' | sort | uniq -c | sort -rn | head -15 | awk '{print $2}'
}

go_mod
node_version
rust_tls
python_tls
docker_bases
server_config
keys_in_repo
if [ "${LIST_ENDPOINTS:-}" = 1 ]; then endpoints; fi
