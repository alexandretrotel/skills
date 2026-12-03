# Post-quantum support (checked December 2026)

Support moves fast: confirm versions with `find-evidence` before advising.

## What's at risk, in order

| Priority | What | Why |
|---|---|---|
| 1 | Key exchange in transit (TLS, SSH, VPN, DB connections) | Recorded traffic can be decrypted later ("harvest now, decrypt later") |
| 2 | Asymmetric encryption at rest (GPG, age, sealed secrets, KMS-wrapped keys) | Same: stored ciphertext waits for a quantum computer |
| 3 | Signatures and identity (SSH keys, certificates, code and commit signing, JWT) | A forgery needs a quantum computer at the time of use, so there's time; standards are still landing |
| 0 | Symmetric crypto and hashes (AES-256, ChaCha20, SHA-256+) | Not meaningfully at risk; AES-128 is still fine for most uses |

Always deploy **hybrid** (classical + ML-KEM), never PQ-only yet, and keep a classical fallback.

## Standards

ML-KEM (FIPS 203) for key exchange; ML-DSA (FIPS 204) and SLH-DSA (FIPS 205) for signatures. TLS hybrid `X25519MLKEM768` (RFC 10024, codepoint 0x11EC). NIST IR 8547: 112-bit RSA/ECC deprecated after 2030, disallowed after 2035. CNSA 2.0 (US national security systems) requires ML-KEM-1024.

## By component

| Component | PQ from | Notes |
|---|---|---|
| OpenSSH | 9.0 (sntrup761x25519), 9.9 (mlkem768x25519), default 10.0, warning on classical 10.1, mlkem768nistp256 10.5 | A `KexAlgorithms` override or an old server silently falls back. No PQ host or user keys yet |
| OpenSSL | 3.5 LTS (ML-KEM, ML-DSA, SLH-DSA; X25519MLKEM768 in the default keyshare) | 4.1 adds PQ groups to DTLS 1.3. LibreSSL on macOS (`/usr/bin/openssl`, `/usr/bin/curl`) is classical |
| macOS / iOS 26+ | URLSession, Network.framework, Safari advertise X25519MLKEM768 by default | SecureTransport has no TLS 1.3 |
| Chrome, Edge, Brave | 131+ (ML-KEM) | |
| Firefox | 132+ | |
| Go | 1.24 default X25519MLKEM768; 1.26 adds P-256/P-384 hybrids | Off if go.mod's `go` line is older, `CurvePreferences` is set, or `GODEBUG=tlsmlkem=0` |
| Node.js | 24.5+, 22.20+ (OpenSSL 3.5) | |
| Python | Follows the linked OpenSSL (3.5+) | Check the deploy image, not just the laptop |
| Java | ML-KEM/ML-DSA APIs in 24; hybrid TLS default in 27 (JEP 527) | `jdk.tls.namedGroups` overrides it |
| rustls | 0.23.27+ default with aws-lc-rs | |
| Bun, .NET | Unverified: probe a PQ endpoint | |
| nginx, Caddy, HAProxy | Follow their TLS library | Hard-coded `ssl_ecdh_curve` or groups lists block PQ |
| PostgreSQL | Follows its OpenSSL for TLS | Enforce `sslmode=verify-full` first |
| WireGuard | No PQ in the protocol | 256-bit `PresharedKey` per peer, or Rosenpass (rotating PQ PSK) |
| Mullvad | Quantum-resistant tunnels (opt-in setting) | `mullvad tunnel set quantum-resistant on` |
| Tailscale | Unverified | WireGuard underneath; check their docs |
| strongSwan (IKEv2) | 6.0+ (RFC 9370 additional key exchange, `ke1_mlkem768`) | Enable IKE fragmentation |
| OpenVPN | With OpenSSL 3.5+ and `tls-groups X25519MLKEM768:X25519` | |
| age | 1.3 PQ recipients (`age1pq1…`, mlkem768x25519); 1.4 makes them the default | Can't mix PQ and classic recipients in one file; keep old identities to decrypt history |
| GnuPG | 2.5 Kyber (ML-KEM + ECC composite) encryption subkeys | Recipients need GnuPG 2.5+ too |
| sops, chezmoi | Use age underneath | Rotate the recipient, re-encrypt |
| Signal, iMessage | PQ (PQXDH/SPQR, PQ3) | Nothing to do |
| WebPKI certificates, DNSSEC, JWT/JOSE, git and code signing | No deployable PQ yet | Track; don't block on them |

## Probing what a peer negotiates

- TLS: `openssl s_client -connect host:443 -groups X25519MLKEM768:X25519` with OpenSSL 3.5+; the "Negotiated TLS1.3 group" line names it.
- SSH: `ssh -vv -o PreferredAuthentications=none host` prints `kex: algorithm: …` before authenticating.

## Safe fixing

- SSH server: change `KexAlgorithms`, run `sshd -t`, reload, and test a new connection from a **second** session before closing the first.
- Re-encryption: create the PQ key, re-encrypt, verify decryption, keep the old private key until nothing depends on it.
- Servers: deploy hybrid groups first in the list, keep classical ones after them for old clients.
