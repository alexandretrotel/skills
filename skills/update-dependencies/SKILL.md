---
name: update-dependencies
description: Update the current project's dependencies and its package manager / toolchain pins to the latest versions, whatever the ecosystem (JavaScript, Rust, Python, Go, Ruby, PHP, JVM, .NET, Swift, Dart, Elixir, Nix, Docker base images, pre-commit hooks…), and suggest GitHub Actions bumps. It respects supply-chain release-age cutoffs (pnpm minimumReleaseAge, npm min-release-age, uv exclude-newer, Dependabot/Renovate cooldown, and any equivalent) and never bypasses them. It investigates anything left behind, bumps what is safe and asks about risky majors. Runtimes (Node, Python, Rust, Go, Java…) are kept separate and only changed after asking the user. Use this whenever the user says "update deps", "bump dependencies", "upgrade packages", "pnpm update", "cargo update", "bundle update", "self-update", "are my deps up to date", "bump to latest", "update github actions", or asks to upgrade a package in the current project. Use it even when they name only one tool or one package. Project scope only, so it does not update global or machine-wide tools.
---

# Update dependencies

Move everything to the latest version that has cleared the supply-chain cooldown, understand what didn't move, bump what's safe, and ask about the rest with a reason. Avoid two failures: **breaking the project with an unvetted major**, and **defeating the user's cutoff** to get a version a day early.

## Scope

**This project only**: manifests, lockfiles, workspace catalogs, the package-manager pin, runtime pins (with the user's OK), and GitHub Actions (as suggestions). Nothing machine-wide: no global installs (`npm i -g`, `cargo install`, `uv tool`), no `brew`, no `rustup update`, no global mise config, no `self-update` that replaces a binary. If the user asks to update global tools or everything on the machine, say it is out of scope for this skill and don't do it here.

**Runtimes are the user's call.** Node, Python, Rust, Go, Ruby, Java, .NET, Swift, Dart, Elixir, and Bun/Deno when code runs on them. A runtime change hits every dependency, native module, CI image, deploy target and teammate, so never change one without asking, not even a patch. Pins live in `mise.toml`/`.tool-versions`, `.nvmrc`, `engines`, `.python-version`/`requires-python`, `rust-toolchain.toml`/`rust-version`, `go.mod` `go`/`toolchain`, `global.json`, Docker `FROM`, CI `setup-*`, and runtime-tracking packages (`@types/node` follows the Node major in use, not `latest`). If a dependency update needs a newer runtime, hold it back and bring it to the runtime question.

## 1. Sync and detect

```bash
git fetch -p && git pull --ff-only    # pull only if clean and tracking; never merge/rebase/reset to make it work
gh pr list --state open --json number,title,headRefName,files   # in-flight dependency PRs (Renovate, Dependabot, stacks)
bash <skill-dir>/scripts/detect.sh
```

If an open PR already does this update, say so before changing anything: a second update on the base branch duplicates it and makes the stack conflict on the lockfile. If the tree is dirty, say so and don't commit unless asked.

`detect.sh` lists manifests and lockfiles (including nested and unrecognized ones), package-manager and runtime pins, cutoff settings (project and user config), workflow `uses:`, and verification scripts. Also look around yourself (Dockerfiles, CI, CONTRIBUTING). Cover every ecosystem present; name any you skip and why. `references/managers.md` has each manager's cutoff setting and gotchas; for anything not listed, find its outdated / in-range update commands and cutoff from `--help` and docs.

## 2. The cutoff is a hard constraint

Most malicious versions are caught within days; the cutoff is the user's defense. Use the configured value (project > user config > manager default); Dependabot `cooldown` and Renovate `minimumReleaseAge` count as the user's policy too. For tools with no gate (cargo, go, Actions…), apply the strictest declared cutoff by checking publish dates by hand; if you can't find a date, say so.

Never lower or remove it, never add exclusions, never pass a flag that zeroes it, decline prompts offering exclusions. "Latest" means latest past the cutoff. A version held back only by the cutoff gets one line in the report. If the user explicitly asks to bypass it for one package, do only that and say what it means.

## 3. Update in range, then triage leftovers

1. `outdated` (recursive for workspaces): the "before" list.
2. Update **within declared ranges** (`pnpm update -r`, `cargo update`, `uv lock --upgrade`, `bundle update --conservative`…). Low risk, no questions. Exact-pin ecosystems skip this.
3. `outdated` again. Each leftover needs a reason:

| Reason | Action |
|---|---|
| Cutoff | one-line note |
| Major (or `0.x` minor) | vet it (below) |
| Exact pin / override / resolution | find why (comment, blame, issue); propose removal if the fixed bug is fixed upstream, else leave and mention |
| Peer constraint | bump together (`react` + `react-dom` + `@types/react`, eslint + plugins) or wait |
| Deprecated / renamed | propose the replacement and migration; ask |
| Needs a newer runtime | hold back for the runtime question |

**Vetting a major:** read the changelog or migration guide, then grep how this codebase uses what changed. Breaking changes that don't touch the code → **bump** (with related packages: `@types/x` with `x`, lockstep families). Small mechanical code changes → **offer** with the list. Wide-reaching (framework, compiler, ORM, test runner, lint config), behavior changes tests may miss, unclear notes or no tests → **ask**, quoting the breaking change, what it touches here and your recommendation. Batch all questions in one message.

## 4. Package-manager pin

Bump existing pins to the latest past the cutoff with the tool's command (`pnpm self-update` when `packageManager` exists, `yarn set version latest`, `./gradlew wrapper --gradle-version <v>`, `bundle update --bundler`) or by editing the pin. Don't add pins unasked. A package-manager major gets vetted like any major (lockfile format, new defaults, CI images).

## 5. Runtimes: ask, then apply

For each pinned runtime: every place it's pinned (flag disagreements), newest patch / minor / major past the cutoff, EOL and LTS status ([endoflife.date](https://endoflife.date)), dependency and deploy-target support, and which held-back updates it would unblock. Ask once:

```
Runtimes (not changed — your call):
  node    20.18.0 → 20.19.5 (patch, recommend) · or 24 LTS (20 is EOL Apr 2026; unblocks vite 7, @types/node 24)
  python  3.11 → 3.13 (all wheels available) · recommend 3.13
```

On a yes, update every place at once, apply the held-back updates, verify. A raised minimum (engines floor, `requires-python`, MSRV) is breaking for a published library: say so separately.

## 6. GitHub Actions: suggest only

For each `uses: owner/repo@ref` (skip `docker://` and `./`), find the newest release past the cutoff (`gh api repos/O/R/releases/latest`, or `git ls-remote --tags`). Keep the pinning style: `@v4` → new major only; exact tag → newest tag; `@<sha> # v4.1.0` → new sha **and** comment. Never downgrade SHAs to tags. For majors, check the inputs the workflow passes still exist. Flag workflow toolchain versions that now disagree with the pins. Apply only when the user says so.

## 7. Verify and report

Reinstall cleanly, then run the project's lint, typecheck, test and build. If something breaks, find the bump; fix it if small and clearly right, otherwise revert that bump and report. Don't leave the project red.

```
## <project> — updated (pnpm 10.4.0 → 10.18.2)
Updated: 23 in range, 2 majors (vitest 3→4, zod 3→4)
Checks: lint ✓ typecheck ✓ test ✓ build ✓

Needs your call:
1. next 15 → 16: removes `next/legacy/image` (7 files). Codemod exists. Recommend: separate PR.

Runtimes (not changed — your call): node 20.18.0 → 20.19.5 (recommend) · or 24 LTS
Left as is: lodash pinned via overrides (CVE fix, still needed)
Waiting on cutoff: vite 7.3.1 (Dec 2)
GitHub Actions (not applied): actions/checkout v4 → v5 · pnpm/action-setup v4.1.0 → v4.2.0
```

Drop empty sections.

## Next

If branches or worktrees are messy, run `clean-git` first. Global and machine-wide tools are out of scope; `clean-my-mac` covers those. If you're not sure what to run, use `pick-skill`.
