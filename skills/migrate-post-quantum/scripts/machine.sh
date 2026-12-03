#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/lib.sh"

Y=yours

ssh_client() {
  command -v ssh >/dev/null || return 0
  local v kex first
  v=$(ssh -V 2>&1 | head -1)
  kex=$(ssh -G pq-probe.invalid 2>/dev/null | awk '$1 == "kexalgorithms" {print $2}')
  first=${kex%%,*}
  case "$first" in
    mlkem* | sntrup*) item ssh-client ssh "OpenSSH client key exchange" $Y pq 1 "$v; first kex $first" ;;
    *)
      if grep -q mlkem768x25519 < <(ssh -Q kex); then
        item ssh-client ssh "OpenSSH client key exchange" $Y pq-available 1 "$v; first kex $first" "Remove the KexAlgorithms override in ~/.ssh/config, or put mlkem768x25519-sha256,sntrup761x25519-sha512 first"
      else
        item ssh-client ssh "OpenSSH client key exchange" $Y classical 1 "$v; no PQ kex offered" "Upgrade OpenSSH to 10.0+ (mlkem768x25519-sha256 default)"
      fi
      ;;
  esac
}

ssh_server() {
  local f kex confs=()
  for f in /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf; do
    [ -f "$f" ] && confs+=("$f")
  done
  [ "${#confs[@]}" -gt 0 ] || return 0
  kex=$(grep -hiE '^\s*KexAlgorithms' "${confs[@]}" 2>/dev/null | head -1 | awk '{print $2}')
  if [ -z "$kex" ]; then
    item sshd ssh "OpenSSH server key exchange" $Y pq 1 "no KexAlgorithms override; server default of $(ssh -V 2>&1 | awk '{sub(/,$/, "", $1); print $1}')"
  elif grep -qE '^[-+^]?(mlkem|sntrup)' <<<"$kex"; then
    item sshd ssh "OpenSSH server key exchange" $Y pq 1 "KexAlgorithms $kex"
  else
    item sshd ssh "OpenSSH server key exchange" $Y classical 1 "KexAlgorithms $kex" "Prepend mlkem768x25519-sha256,sntrup761x25519-sha512 in sshd_config, test from a second session, then reload sshd"
  fi
}

ssh_keys() {
  local f t
  for f in "$HOME"/.ssh/*.pub; do
    [ -f "$f" ] || continue
    t=$(awk '{print $1; exit}' "$f")
    item "ssh-key:$(basename "$f")" ssh "SSH key $(basename "$f")" $Y no-pq-yet 3 "$t" "No PQ signature in OpenSSH yet; prefer ed25519 meanwhile and rotate when one ships"
  done
}

openssl_bins() {
  local c v n
  for c in /opt/homebrew/bin/openssl /usr/local/bin/openssl /usr/bin/openssl; do
    [ -x "$c" ] || continue
    v=$("$c" version 2>/dev/null)
    n=$(echo "$v" | awk '{print $2}')
    case "$v" in
      OpenSSL*) if ver_ge "$n" 3.5; then
        item "tls-lib:$c" tls "TLS library $c" $Y pq 1 "$v (X25519MLKEM768 in default keyshare)"
      else
        item "tls-lib:$c" tls "TLS library $c" $Y classical 1 "$v" "Upgrade to OpenSSL 3.5+"
      fi ;;
      LibreSSL*) item "tls-lib:$c" tls "TLS library $c" $Y classical 1 "$v (system copy, used by /usr/bin tools)" "Prefer tools linked to OpenSSL 3.5+ or the OS TLS stack; it updates with the OS" ;;
    esac
  done
}

curl_bins() {
  local c v
  for c in /opt/homebrew/opt/curl/bin/curl /usr/local/opt/curl/bin/curl /usr/bin/curl; do
    [ -x "$c" ] || continue
    v=$("$c" -V 2>/dev/null | head -1)
    case "$v" in
      *OpenSSL/[3-9].[5-9]* | *OpenSSL/[4-9]* | *OpenSSL/3.[1-9][0-9]*) item "curl:$c" tls "curl $c" $Y pq 1 "$v" ;;
      *) item "curl:$c" tls "curl $c" $Y classical 1 "$v" "Use a curl linked to OpenSSL 3.5+ (brew install curl) for scripts that move sensitive data" ;;
    esac
  done
}

runtimes() {
  local v
  if command -v node >/dev/null; then
    v=$(node -p 'process.versions.node + " " + process.versions.openssl' 2>/dev/null)
    if ver_ge "${v#* }" 3.5; then item runtime:node runtime "Node.js" $Y pq 1 "node $v (OpenSSL)"; else item runtime:node runtime "Node.js" $Y classical 1 "node $v (OpenSSL)" "Node 24.5+ or 22.20+ bundles OpenSSL 3.5"; fi
  fi
  if command -v python3 >/dev/null; then
    v=$(python3 -c 'import ssl,sys; print(sys.version.split()[0], ssl.OPENSSL_VERSION)' 2>/dev/null)
    case "$v" in
      *OpenSSL\ 3.[5-9]* | *OpenSSL\ [4-9]*) item runtime:python runtime "Python ssl" $Y pq 1 "python $v" ;;
      *) item runtime:python runtime "Python ssl" $Y classical 1 "python $v" "Use a Python linked to OpenSSL 3.5+" ;;
    esac
  fi
  if command -v go >/dev/null; then
    v=$(go env GOVERSION 2>/dev/null | sed 's/^go//')
    if ver_ge "$v" 1.24; then item runtime:go runtime "Go toolchain" $Y pq 1 "go $v (X25519MLKEM768 default since 1.24)"; else item runtime:go runtime "Go toolchain" $Y classical 1 "go $v" "Go 1.24+"; fi
  fi
  if java -version >/dev/null 2>&1; then
    v=$(java -version 2>&1 | awk -F'"' '/version/ {print $2; exit}')
    if ver_ge "$v" 27; then
      item runtime:java runtime "Java" $Y pq 1 "java $v (hybrid default, JEP 527)"
    elif ver_ge "$v" 24; then
      item runtime:java runtime "Java" $Y pq-available 1 "java $v (ML-KEM available)" "Java 27+ makes hybrid the TLS default; on 24-26 set jdk.tls.namedGroups"
    else
      item runtime:java runtime "Java" $Y classical 1 "java $v" "Java 27+"
    fi
  fi
  if command -v dotnet >/dev/null; then
    item runtime:dotnet runtime ".NET" $Y unknown 1 "dotnet $(dotnet --version 2>/dev/null); follows the OS TLS stack" "Check with probe.sh against a PQ endpoint"
  fi
}

os_tls() {
  local v
  if command -v sw_vers >/dev/null; then
    v=$(sw_vers -productVersion)
    if ver_ge "$v" 26; then item os-tls os "macOS TLS (URLSession, Network.framework, Safari)" $Y pq 1 "macOS $v"; else item os-tls os "macOS TLS" $Y classical 1 "macOS $v" "macOS 26+ advertises X25519MLKEM768 by default"; fi
  fi
}

browsers() {
  local app v
  for app in "Google Chrome:131" "Firefox:132" "Brave Browser:131" "Microsoft Edge:131" "Arc:131"; do
    local name=${app%%:*} min=${app##*:} plist="/Applications/${app%%:*}.app/Contents/Info.plist"
    [ -f "$plist" ] || continue
    v=$(defaults read "${plist%.plist}" CFBundleShortVersionString 2>/dev/null)
    if ver_ge "$v" "$min"; then item "browser:$name" browser "$name" $Y pq 1 "$v"; else item "browser:$name" browser "$name" $Y classical 1 "$v" "Update the browser"; fi
  done
}

gpg_keys() {
  command -v gpg >/dev/null || return 0
  local v algos
  v=$(gpg --version | awk 'NR == 1 {print $3}')
  algos=$(gpg --list-secret-keys --with-colons 2>/dev/null | awk -F: '$1 == "ssb" || $1 == "sec" {print $1 "=" $4}' | sort | uniq -c | tr -s ' ' | tr '\n' ',' | sed 's/,$//')
  if [ -z "$algos" ]; then
    item gpg at-rest "GnuPG keys" $Y n/a 2 "gpg $v, no secret keys"
  elif grep -q 'ssb=8' <<<"$algos"; then
    item gpg at-rest "GnuPG encryption keys" $Y pq 2 "gpg $v; $algos"
  elif ver_ge "$v" 2.5; then
    item gpg at-rest "GnuPG encryption keys" $Y pq-available 2 "gpg $v; $algos (algo ids: 1 RSA, 18 ECDH, 22 EdDSA, 8 Kyber)" "Add a Kyber (ML-KEM) encryption subkey: gpg --quick-add-key <fpr> ky768_cv25519 encr"
  else
    item gpg at-rest "GnuPG encryption keys" $Y classical 2 "gpg $v; $algos" "GnuPG 2.5+ for Kyber subkeys"
  fi
}

age_keys() {
  command -v age >/dev/null || return 0
  local v f pq=0 classic=0 files=""
  v=$(age --version 2>/dev/null)
  for f in "${XDG_CONFIG_HOME:-$HOME/.config}"/age/*.txt "${XDG_CONFIG_HOME:-$HOME/.config}"/sops/age/keys.txt "${XDG_CONFIG_HOME:-$HOME/.config}"/chezmoi/key.txt "$HOME"/.age/*.txt; do
    [ -f "$f" ] || continue
    files="$files ${f/#$HOME/~}"
    pq=$((pq + $(grep -c '^AGE-SECRET-KEY-PQ-1' "$f" 2>/dev/null || true)))
    classic=$((classic + $(grep -c '^AGE-SECRET-KEY-1' "$f" 2>/dev/null || true)))
  done
  local recip
  recip=$(grep -hoE 'age1(pq1)?[0-9a-z]{6}' "${XDG_CONFIG_HOME:-$HOME/.config}"/chezmoi/chezmoi.toml 2>/dev/null | head -1)
  if [ "$classic" -gt 0 ] || [ "${recip#age1pq1}" = "$recip" ] && [ -n "$recip" ]; then
    if ver_ge "${v#v}" 1.3; then
      item age at-rest "age keys" $Y pq-available 2 "age $v; identities:$files; PQ $pq, classic $classic; chezmoi recipient ${recip:-none}..." "age-keygen -pq a new identity, re-encrypt (chezmoi: update [age] recipient and re-add encrypted files), keep the old identity to decrypt history"
    else
      item age at-rest "age keys" $Y classical 2 "age $v; PQ $pq, classic $classic" "age 1.3+ for age1pq1 recipients"
    fi
  elif [ "$pq" -gt 0 ]; then
    item age at-rest "age keys" $Y pq 2 "age $v; PQ identities $pq"
  else
    item age at-rest "age" $Y n/a 2 "age $v; no identities found in the usual places"
  fi
}

vpn() {
  command -v wg >/dev/null && item vpn:wireguard vpn "WireGuard" $Y classical 1 "$(wg --version 2>/dev/null | head -1)" "Add a 256-bit PresharedKey per peer, or run Rosenpass for a rotating PQ PSK"
  command -v tailscale >/dev/null && item vpn:tailscale vpn "Tailscale" third-party unknown 1 "$(tailscale version 2>/dev/null | head -1)" "Check Tailscale's current PQ status; it's WireGuard underneath"
  if command -v mullvad >/dev/null; then
    if grep -qiE 'quantum.*(on|yes|true)' < <(mullvad tunnel get 2>/dev/null); then item vpn:mullvad vpn "Mullvad" $Y pq 1 "quantum-resistant tunnel on"; else item vpn:mullvad vpn "Mullvad" $Y pq-available 1 "quantum-resistant tunnel off" "mullvad tunnel set quantum-resistant on"; fi
  fi
  command -v swanctl >/dev/null && item vpn:strongswan vpn "strongSwan IKEv2" $Y unknown 1 "$(swanctl --version 2>/dev/null | head -1)" "strongSwan 6+: add ke1_mlkem768 to proposals (RFC 9370)"
  command -v openvpn >/dev/null && item vpn:openvpn vpn "OpenVPN" $Y unknown 1 "$(openvpn --version 2>/dev/null | head -1)" "Needs OpenSSL 3.5+ and tls-groups X25519MLKEM768:X25519"
  return 0
}

signing() {
  local fmt key
  fmt=$(git config --global gpg.format 2>/dev/null)
  key=$(git config --global user.signingkey 2>/dev/null)
  [ -n "$key" ] && item git-signing signing "Git commit signing" $Y no-pq-yet 3 "format ${fmt:-openpgp}" "No PQ signature for git yet; track"
  return 0
}

disk() {
  command -v fdesetup >/dev/null || return 0
  if grep -q "On" < <(fdesetup status 2>/dev/null); then
    item filevault at-rest "FileVault" $Y pq 0 "AES-XTS (symmetric, not at risk)"
  else
    item filevault at-rest "FileVault" $Y classical 0 "off" "Turn FileVault on"
  fi
}

ssh_client
ssh_server
ssh_keys
openssl_bins
curl_bins
runtimes
os_tls
browsers
gpg_keys
age_keys
vpn
signing
disk
