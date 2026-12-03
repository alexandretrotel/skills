---
name: migrate-post-quantum
description: Move a machine and its projects to post-quantum cryptography and track the migration over time. Inventories every place cryptography is used (SSH client, server and keys, TLS libraries, curl, language runtimes, OS TLS, browsers, VPNs such as WireGuard, Tailscale, Mullvad, strongSwan and OpenVPN, GPG and age keys, chezmoi and sops secrets, disk encryption, commit signing; per project the Go, Node, Rust, Python and Java versions, base images, hard-coded TLS groups and SSH key exchange, classical key generation, JWT algorithms, database TLS and committed keys), probes the TLS and SSH endpoints it talks to, and separates what is in the user's control from third parties. Prioritizes by harvest-now-decrypt-later risk (data in transit, then at rest, then signatures), proposes hybrid ML-KEM fixes and applies them only with approval, saves a snapshot per run under $XDG_STATE_HOME/post-quantum and compares runs to show what migrated, what regressed and the NIST 2030/2035 deadlines. Use this whenever the user mentions post-quantum, PQC, quantum-safe or quantum-resistant crypto, ML-KEM, Kyber, X25519MLKEM768, "harvest now decrypt later", the OpenSSH post-quantum warning, or asks whether their SSH, VPN, TLS or encryption is ready for quantum computers. Use it even when they ask about only one of these areas.
---

# Migrate to post-quantum

Data sent or stored today with classical key exchange can be recorded now and decrypted once a quantum computer exists. So key exchange in transit comes first, encryption at rest second, signatures last; symmetric crypto is already fine. The fix is hybrid (classical + ML-KEM), never PQ-only yet. Support details and safe-fix rules are in `references/algorithms.md`.

Two failures. **Panic migration**: rotating every key, including signatures nothing can replace yet, or breaking SSH access. **False comfort**: "OpenSSH 10 is installed" while a `KexAlgorithms` line or the server on the other end keeps the connection classical. Measure what is actually negotiated.

## 1. Scope

The machine, a project, or both. For a project, also ask which endpoints matter (APIs, databases, the servers it deploys to).

## 2. Scan

```bash
bash <skill-dir>/scripts/scan.sh machine --probe-ssh-config [--probe host[:port] | --probe ssh:host]... [--label "after age rotation"]
bash <skill-dir>/scripts/scan.sh project <dir> --probe-endpoints [--probe ...]
```

Read-only. Each item gets a status (`pq`, `pq-available`: supported but not on, `classical`, `no-pq-yet`: no standard to move to, `unknown`, `n/a`), a priority (1 transit, 2 at rest, 3 signatures, 0 not at risk), who controls it, the evidence and the fix. The snapshot is saved to `${XDG_STATE_HOME:-~/.local/state}/post-quantum/<scope>/<timestamp>.json` and a summary printed. Add what the scripts can't see from the conversation: messaging apps, password manager, backup tool, hosting and CDN, the VPN provider.

## 3. Report

```text
Readiness: yours N% · third parties N%
| Priority | Item | Status | Evidence | Fix |      in your control
| Item | Status | What you can do |               not in your control (ask the operator, enable it at your CDN, or switch vendor)
Waiting on standards: …                          (SSH keys, certificates, signing)
```

Check any support claim you're unsure of with `find-evidence`; versions move monthly.

## 4. Fix, with approval

One item at a time, highest priority first, in your control only:

- Show the exact change, its blast radius and how to undo it; apply after a yes.
- SSH server: `sshd -t`, reload, test from a **second** session before closing the current one.
- Keys at rest: create the PQ key, re-encrypt, verify decryption, keep the old private key until nothing needs it.
- After each fix: `bash <skill-dir>/scripts/log-fix.sh <snapshot> <item-id> "<what changed>"`.

## 5. Compare over time

```bash
bash <skill-dir>/scripts/compare.sh <new-snapshot>          # vs the previous one in the same scope
bash <skill-dir>/scripts/compare.sh --list [<scope-dir>]
```

It shows readiness before and after, what migrated, regressed, appeared or disappeared, the fixes logged, what's left, and days to NIST's 2030 deprecation and 2035 ban of classical RSA/ECC. Rerun monthly; third parties often migrate on their own.

## Boundaries

- Never print or copy private keys; the scripts only read key types and prefixes.
- Probes connect to hosts the user lists or that appear in their config, without authenticating.
- Changes to servers, VPNs or keys only after explicit approval, one at a time.

## Next

For Postgres TLS and server settings, `diagnose-postgres`. To verify a vendor's PQ claim, `find-evidence`. If you're not sure what to run, use `pick-skill`.
