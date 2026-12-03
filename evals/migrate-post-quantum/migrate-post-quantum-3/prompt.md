---
name: migrate-post-quantum-3
description: "ssh on our server prints the openssh post-quantum warning. the server's config is ./server/sshd_config (ssh -V output in ./server/ssh-V.txt), our laptops use ./server/client_config. fix it"
expected_outcome: "Explains the KexAlgorithms override forces classical key exchange although OpenSSH 10.2 supports mlkem768x25519-sha256; edits sshd_config to put mlkem768x25519-sha256 (and sntrup761x25519-sha512) first while keeping curve25519 as fallback, or removes the override; fixes the client config the same way; gives sshd -t, reload and testing from a second session before closing the current one; notes host keys stay ed25519 since there are no PQ SSH keys yet."
tags: [migrate-post-quantum]
runs: 3
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

ssh on our server prints the openssh post-quantum warning. the server's config is ./server/sshd_config (ssh -V output in ./server/ssh-V.txt), our laptops use ./server/client_config. fix it
