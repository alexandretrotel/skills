---
name: update-dependencies
description: Update dependencies and package managers to their latest versions, either for the current project (package.json/lockfiles, Cargo.toml, pyproject, go.mod, mise.toml, packageManager pin, GitHub Actions) or globally on the machine (pnpm/npm/bun/yarn/mise/uv/cargo/rustup/brew binaries and globally installed tools), never mixing the two. It respects supply-chain release-age cutoffs (pnpm minimumReleaseAge, npm min-release-age, yarn npmMinimalAgeGate, bun minimumReleaseAge, uv exclude-newer, mise install_before, Dependabot/Renovate cooldown) and never bypasses them. It investigates anything left behind, bumps what is safe and asks about risky majors. Use this whenever the user says "update deps", "bump dependencies", "upgrade packages", "pnpm outdated/update", "bun update", "cargo update", "self-update", "update my global tools", "update everything", "are my deps up to date", "bump to latest", "update github actions", or asks to upgrade any package manager. Use it even when they name only one tool or one package.
---

# Update dependencies

Do what a careful maintainer does on update day: move everything to the latest version that has cleared the supply-chain cooldown, understand anything that didn't move, bump what's safe, and ask about the rest with a clear reason. The two failure modes to avoid are **breaking the project with an unvetted major** and **defeating the user's supply-chain protection** to get a version a day early.

## 1. Pick the scope: project *or* global

The two scopes touch different things, and mixing them causes surprises: a "project update" that silently upgrades the machine's global pnpm, or a "global update" that rewrites a repo's lockfile. Decide first, say which one you're doing in one line, and stay inside it.

| | **Project** | **Global** |
|---|---|---|
| Touches | manifests, lockfiles, workspace catalogs, `packageManager`/`engines`/`devEngines` pins, `mise.toml`/`.tool-versions` in the repo, `rust-toolchain.toml`, `.github/workflows` (suggest only) | package-manager binaries, `-g` packages, `cargo install`/`uv tool`/`pipx` tools, rustup toolchains, global mise config, brew (only if asked) |
| Never | `npm i -g`, `brew`, `rustup update`, global `mise`, or a `self-update` that replaces the binary | any file inside a project. Run from `~` so project pins don't leak in |
| Cutoff | project config first, then user config | user/global config |

How to choose:
- Inside a repo with "update deps / bump packages / pnpm update" → **project**.
- "global", "my tools", "my machine", "everything installed", `-g`, "update pnpm itself" outside a repo → **global**.
- Ambiguous ("update everything", "update my package managers" from inside a repo) → ask which one, or offer both as two separate passes, project first. Don't merge them.

Updating the package manager is part of **both** scopes, in different forms. In project scope, bump the *pin* (`packageManager`, `engines`, `mise.toml`, `.yarn/releases`). In global scope, upgrade the *binary* the way it was installed.

## 2. Detect (read-only)

```bash
bash <skill-dir>/scripts/detect.sh project [dir]   # or: detect.sh global
```

This prints the ecosystems, lockfiles, version pins, every release-age setting it can find, the workflow `uses:` list, and verification scripts (project), or the installed managers, how each was installed, global packages, and cutoffs (global). Then read the sections of `references/managers.md` for the managers it found. They hold the exact commands and cutoff setting names.

In project scope, note uncommitted changes. If the tree is dirty, tell the user, so update changes don't get tangled with their work. Don't commit unless asked.

## 3. Find the cutoff and treat it as a hard constraint

The cutoff is a deliberate defense: most malicious package versions are caught and unpublished within days, so waiting N days before installing removes most of that risk. The user set it, so the skill works around it, never through it.

- Use what's configured. Precedence: project file > user config > manager default (e.g. pnpm's built-in 1 day). Dependabot `cooldown` / Renovate `minimumReleaseAge` in the repo are a statement of the user's policy too. For tools without their own setting (cargo, go, GitHub Actions), apply the strictest cutoff the project declares, by checking publish dates by hand.
- Never lower or remove it, never add packages to its exclusion list (`minimumReleaseAgeExclude`, `npmPreapprovedPackages`, `minimumReleaseAgeExcludes`, `exclude-newer-package`), never pass a flag that zeroes it, never use `--before` tricks, and decline any interactive prompt offering to add exclusions (pnpm has one; run non-interactively). If the user explicitly asks to bypass it for a specific package, that's their call. Do it for that package only and say what it means.
- "Latest" means **latest that has cleared the cutoff**. When the newest release is too young, take the newest one that's old enough (managers that enforce the cutoff do this automatically). When you pick versions by hand, check the publish time: `npm view <pkg> time --json`, crates.io API, `gh api .../releases`.
- A version held back only by the cutoff is not a problem to investigate. It gets one line in the report (step 8).

## 4. Update within ranges, then see what's left

The safe pass first, then the leftovers:

1. `outdated` (recursive for workspaces). Keep this list; it's the "before".
2. Update **within declared ranges** (`pnpm update -r`, `bun update`, `cargo update`, `uv lock --upgrade`, `mise upgrade`…). This only takes semver-compatible versions, so it's low risk and needs no questions.
3. `outdated` again. Everything still listed is a **leftover** for step 5.

## 5. Triage every leftover

For each leftover, find out *why* it didn't move. The reason decides what to do:

| Reason | How to tell | Action |
|---|---|---|
| **Cutoff** | latest is younger than the cutoff | nothing; one-line note |
| **Major** (or `0.x` minor, which is breaking by semver convention) | range excludes it | vet it (below) |
| **Exact pin / override / resolution** | `"1.2.3"`, `overrides`, `resolutions`, `[patch]` | find why it's pinned (comment, git blame, linked issue). If it was a CVE or bug workaround that newer versions fix, propose removing the pin. Otherwise leave it and mention it |
| **Peer constraint** | install warns, or another dep requires `<N` | wait for the dependent to support it, or bump them together (e.g. `eslint` + its plugins, `react` + `react-dom` + `@types/react`) |
| **Deprecated / renamed / moved** | `npm view` shows `deprecated`, repo archived, package renamed | propose the replacement with the migration steps; ask |
| **Platform / engine** | needs a newer node/rust/python than the project targets | mention; bump the runtime only as its own decision |

**Vetting a major.** Read the actual changelog or migration guide (GitHub releases, `CHANGELOG.md`, the project's upgrade docs; `pnpm outdated --notes` or `npm view <pkg> repository.url` gets you there). Then check what this codebase actually uses: grep the imports and the APIs the notes say changed or were removed. A major whose breaking changes don't touch anything the code uses is safe. Classify:

- **Safe → bump it.** Patch/minor, or a major whose breaking changes don't apply here (dropped an old Node version the project doesn't use, removed an API nobody calls, ESM-only when the project is already ESM). Update related packages together (`@types/x` with `x`, framework + its plugins, monorepo package families like `@tanstack/*` or `@babel/*`, all at the same version).
- **Needs code changes, mechanical and small → offer to do it**, with the list of changes.
- **Doubtful → ask.** Wide-reaching (framework majors like Next/React/Vite/TypeScript/ESLint config format, ORMs, test runners), behavior changes that tests may not catch (date/number parsing, auth, crypto, serialization), unclear notes, or no tests to verify with. Explain in a sentence or two *why* it might not be safe, quoting the specific breaking change, what it would touch here (files/count), and your recommendation.

Batch the questions into one message at the end of triage, not one per package. Things you were sure about are already done.

## 6. Update the package manager itself

- **Project:** bump the pin to the latest version past the cutoff: `pnpm self-update` (rewrites `packageManager`/`engines`), `yarn set version latest` / `corepack up`, or edit `packageManager`/`engines`/`devEngines`/`.bun-version`/mise pin. Only update pins that exist; don't add a `packageManager` field unasked (suggest it). If no pin exists and the command would replace the global binary instead (e.g. `pnpm self-update` with no `packageManager`), skip it. That belongs to global scope.
- **Global:** use the installer it came from (`detect.sh global` shows this): standalone → `pnpm self-update` / `bun upgrade` / `mise self-update` / `uv self update` / `rustup self update`; npm-installed → `npm i -g <pm>@latest`; brew → `brew upgrade <pm>`; corepack → `corepack install -g <pm>@latest`; mise-managed → `mise up <pm>`. Using the wrong path creates a second copy that shadows the first on `PATH`. Afterwards, check `command -v` and `--version` show the new one.

A package-manager major (pnpm 11→12, yarn 3→4, npm 11→12) gets the same vetting as any major: lockfile format changes, changed defaults (e.g. a newly default cutoff or build-script blocking), CI images that need the same version.

## 7. GitHub Actions (project scope: suggest, don't apply)

If `.github/workflows` exists, read `references/github-actions.md`, work out which `uses:` are behind (respecting the cutoff and the existing pinning style, sha vs tag), and end the report with a short suggestion block. Apply only when the user says so. Also flag workflow toolchain versions (`node-version`, pnpm `version:`) that now disagree with the pins you just bumped.

## 8. Verify and report

Reinstall cleanly (`pnpm install`, `cargo check --all-targets`, `uv sync`…), then run the project's own checks: lint, typecheck, test, build, whichever exist. If something breaks, find out which bump caused it. Fix it if the fix is small and clearly correct; otherwise revert that one bump and report it. Don't leave the project red.

Keep the report short: what changed, what needs a decision. Blocked-by-cutoff items get one compact line.

```
## <project name or "Global"> — updated (<manager> <old>→<new>)

Updated: 23 packages in range, 4 majors (typescript 5.9→6.0, vitest 3→4, @types/node 22→24, zod 3→4)
Checks: lint ✓ typecheck ✓ test ✓ build ✓

Needs your call:
1. next 15 → 16 — removes `next/legacy/image` (used in 7 files) and makes async request APIs mandatory. Codemod exists. Recommend: yes, separate PR.
2. eslint 9 → 10 — waiting on eslint-plugin-react (peer <10). Recommend: wait.

Left as is: lodash pinned 4.17.20 via overrides (comment links a CVE fix; still needed).
Waiting on cutoff (3d): vite 7.3.1 (eligible Dec 2), @biomejs/biome 2.4.0 (Dec 1).

GitHub Actions (not applied):  actions/checkout v4 → v5 · pnpm/action-setup v4.1.0 → v4.2.0
```

Drop any section that has nothing in it. In global scope the same shape works: binaries updated with old→new, global packages updated, anything that refused (with the reason), and cutoff-blocked items in one line.
