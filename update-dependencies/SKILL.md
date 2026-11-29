---
name: update-dependencies
description: Update the current project's dependencies and its package manager / toolchain pins to the latest versions, whatever the ecosystem (JavaScript, Rust, Python, Go, Ruby, PHP, JVM, .NET, Swift, Dart, Elixir, Nix, Docker base images, pre-commit hooks…), and suggest GitHub Actions bumps. It respects supply-chain release-age cutoffs (pnpm minimumReleaseAge, npm min-release-age, uv exclude-newer, Dependabot/Renovate cooldown, and any equivalent) and never bypasses them. It investigates anything left behind, bumps what is safe and asks about risky majors. Use this whenever the user says "update deps", "bump dependencies", "upgrade packages", "pnpm update", "cargo update", "bundle update", "self-update", "are my deps up to date", "bump to latest", "update github actions", or asks to upgrade a package in the current project. Use it even when they name only one tool or one package. Project scope only. For machine-wide/global tool updates, point the user to topgrade (see the clean-my-mac skill).
---

# Update dependencies

Do what a careful maintainer does on update day: move everything to the latest version that has cleared the supply-chain cooldown, understand anything that didn't move, bump what's safe, and ask about the rest with a clear reason. The two failure modes to avoid are **breaking the project with an unvetted major** and **defeating the user's supply-chain protection** to get a version a day early.

## 1. Scope: this project only

This skill updates the project in the current directory: every dependency manifest and lockfile in it, workspace catalogs, the pins of the package manager and toolchains (`packageManager`, `engines`, `mise.toml`, `.tool-versions`, `rust-toolchain.toml`, `go.mod` toolchain, `global.json`, Gradle wrapper…), and (as suggestions) `.github/workflows`. It doesn't touch anything installed on the machine: no global installs (`npm i -g`, `cargo install`, `uv tool`, `gem install`), no `brew`, no `rustup update`, no global mise config, and no `self-update` that replaces a binary. Changing the machine from inside a project update surprises people, and it can break other projects that rely on those tools.

If the user asks for global/machine-wide updates ("update my global tools", "update pnpm itself" outside a repo, "update everything on my machine"), don't do them here. Recommend [topgrade](https://github.com/topgrade-rs/topgrade): one command that runs every installed manager's own upgrade (brew, mas, npm/pnpm/bun globals, cargo, rustup, mise, uv, …). Try `topgrade --dry-run` first to preview. The clean-my-mac skill covers this. If they're in a project and ask for "everything", do the project and mention topgrade for the rest in one line.

## 2. Detect (read-only)

```bash
bash <skill-dir>/scripts/detect.sh [dir]
```

This prints the manifests and lockfiles it recognizes, other files that look like lockfiles, version pins, every release-age setting it can find (project files and user config, since both apply to installs here), the workflow `uses:` list, and the verification scripts. The script is a starting point, not the full list: also look at the repo yourself (top-level files, CI config, Dockerfiles, `README`/`CONTRIBUTING` for "how to update deps" notes) for anything it didn't name.

Then, for each ecosystem present:
- **Covered in `references/managers.md`** (pnpm, npm, yarn, bun, deno, mise, cargo, uv/Python, go, with a shorter list of others): read just those sections for the exact commands and cutoff setting names.
- **Anything else:** work it out the same way. Find the manager's "list outdated" and "update within constraints" commands and its release-age setting from `<tool> --help` and its docs. If unsure, check the version installed here, since flags change. If the ecosystem has no outdated command, compare the lockfile against the registry's latest versions. The workflow below doesn't depend on the ecosystem.

Monorepos often mix ecosystems (a JS frontend, a Rust crate, a Python script, a Dockerfile). Cover every one you find, not only the main one, and name any you skipped and why.

Note uncommitted changes. If the tree is dirty, tell the user, so update changes don't get tangled with their work. Don't commit unless asked.

## 3. Find the cutoff and treat it as a hard constraint

The cutoff is a deliberate defense: most malicious package versions are caught and unpublished within days, so waiting N days before installing removes most of that risk. The user set it, so the skill works around it, never through it.

- Use what's configured. Precedence: project file > user config > manager default (e.g. pnpm's built-in 1 day). Dependabot `cooldown` / Renovate `minimumReleaseAge` in the repo are a statement of the user's policy too. For tools without their own setting (cargo, go, GitHub Actions, and many others), apply the strictest cutoff the project declares, by checking publish dates by hand.
- Never lower or remove it, never add packages to its exclusion list (`minimumReleaseAgeExclude`, `npmPreapprovedPackages`, `exclude-newer-package` and the like), never pass a flag that zeroes it, never use `--before` tricks, and decline any interactive prompt offering to add exclusions (pnpm has one; run non-interactively). If the user explicitly asks to bypass it for a specific package, that's their call. Do it for that package only and say what it means.
- "Latest" means **latest that has cleared the cutoff**. When the newest release is too young, take the newest one that's old enough (managers that enforce the cutoff do this automatically). When you pick versions by hand, check the publish time on the registry (`npm view <pkg> time --json`, crates.io / PyPI / RubyGems / Maven Central APIs, `gh api .../releases`). If you can't find a publish date for a package, say so rather than assuming it's old enough.
- A version held back only by the cutoff is not a problem to investigate. It gets one line in the report (step 8).

## 4. Update within ranges, then see what's left

The safe pass first, then the leftovers:

1. `outdated` (recursive for workspaces). Keep this list; it's the "before".
2. Update **within declared constraints** (e.g. `pnpm update -r`, `cargo update`, `uv lock --upgrade`, `bundle update --conservative`, `composer update`). This only takes compatible versions, so it's low risk and needs no questions. Ecosystems without ranges (exact pins everywhere, e.g. Maven, Docker tags, many `requirements.txt`) skip this step, and every bump goes through triage.
3. `outdated` again. Everything still listed is a **leftover** for step 5.

## 5. Triage every leftover

For each leftover, find out *why* it didn't move. The reason decides what to do:

| Reason | How to tell | Action |
|---|---|---|
| **Cutoff** | latest is younger than the cutoff | nothing; one-line note |
| **Major** (or `0.x` minor, which is breaking by semver convention; for non-semver schemes like CalVer, read the notes) | constraint excludes it | vet it (below) |
| **Exact pin / override / resolution** | exact version, `overrides`, `resolutions`, `[patch]`, constraints files, version catalogs | find why it's pinned (comment, git blame, linked issue). If it was a CVE or bug workaround that newer versions fix, propose removing the pin. Otherwise leave it and mention it |
| **Peer constraint** | install warns, or another dep requires `<N` | wait for the dependent to support it, or bump them together (e.g. `eslint` + its plugins, `react` + `react-dom` + `@types/react`, a framework + its plugins in any ecosystem) |
| **Deprecated / renamed / moved** | registry marks it deprecated/yanked, repo archived, package renamed | propose the replacement with the migration steps; ask |
| **Platform / engine** | needs a newer runtime/toolchain than the project targets | mention; bump the runtime only as its own decision |

**Vetting a major.** Read the actual changelog or migration guide (GitHub releases, `CHANGELOG.md`, the project's upgrade docs; the registry page links to the repo). Then check what this codebase actually uses: grep the imports and the APIs the notes say changed or were removed. A major whose breaking changes don't touch anything the code uses is safe. Classify:

- **Safe → bump it.** Patch/minor, or a major whose breaking changes don't apply here (dropped a runtime version the project doesn't use, removed an API nobody calls, ESM-only when the project is already ESM). Update related packages together (`@types/x` with `x`, framework + its plugins, families released in lockstep like `@tanstack/*`, `@babel/*`, `tokio-*`, `boto3`/`botocore`).
- **Needs code changes, mechanical and small → offer to do it**, with the list of changes.
- **Doubtful → ask.** Wide-reaching (framework majors like Next/React/Django/Rails/Spring, compilers and type checkers, lint config formats, ORMs, test runners), behavior changes that tests may not catch (date/number parsing, auth, crypto, serialization), unclear notes, or no tests to verify with. Explain in a sentence or two *why* it might not be safe, quoting the specific breaking change, what it would touch here (files/count), and your recommendation.

Batch the questions into one message at the end of triage, not one per package. Things you were sure about are already done.

## 6. Update the package manager and toolchain pins

Bump the project's pins to the latest version past the cutoff, using the manager's own command where one exists (e.g. `pnpm self-update` rewrites `packageManager`/`engines`, `yarn set version latest`, `./gradlew wrapper --gradle-version <v>`, `bundle update --bundler`), or by editing the pin (`packageManager`, `engines`, `.bun-version`, mise/asdf, `rust-toolchain.toml`, `go.mod` toolchain, `global.json`, `.python-version`, Docker base image tags). Only update pins that exist. Don't add new pins unasked, but suggest them. If there's no pin and the command would replace the global binary instead (e.g. `pnpm self-update` with no `packageManager`), skip it. Updating the binary itself is a machine-wide change; mention topgrade.

A package-manager or runtime major (pnpm 11→12, Gradle 8→9, Python 3.13→3.14) gets the same vetting as any major: lockfile format changes, changed defaults (e.g. a newly default cutoff or build-script blocking), CI images and Dockerfiles that need the same version.

## 7. GitHub Actions (suggest, don't apply)

If `.github/workflows` exists, read `references/github-actions.md`, work out which `uses:` are behind (respecting the cutoff and the existing pinning style, sha vs tag), and end the report with a short suggestion block. Apply only when the user says so. Also flag workflow toolchain versions (`node-version`, `python-version`, pnpm `version:`, `toolchain:`) that now disagree with the pins you just bumped.

## 8. Verify and report

Reinstall cleanly with the manager's install/sync command, then run the project's own checks: lint, typecheck, test, build, whichever exist (package scripts, Makefile, CI workflow steps tell you which). If something breaks, find out which bump caused it. Fix it if the fix is small and clearly correct; otherwise revert that one bump and report it. Don't leave the project red.

Keep the report short: what changed, what needs a decision. Blocked-by-cutoff items get one compact line.

```
## <project name> — updated (<manager> <old>→<new>)

Updated: 23 packages in range, 4 majors (typescript 5.9→6.0, vitest 3→4, @types/node 22→24, zod 3→4)
Checks: lint ✓ typecheck ✓ test ✓ build ✓

Needs your call:
1. next 15 → 16 — removes `next/legacy/image` (used in 7 files) and makes async request APIs mandatory. Codemod exists. Recommend: yes, separate PR.
2. eslint 9 → 10 — waiting on eslint-plugin-react (peer <10). Recommend: wait.

Left as is: lodash pinned 4.17.20 via overrides (comment links a CVE fix; still needed).
Waiting on cutoff (3d): vite 7.3.1 (eligible Dec 2), @biomejs/biome 2.4.0 (Dec 1).

GitHub Actions (not applied):  actions/checkout v4 → v5 · pnpm/action-setup v4.1.0 → v4.2.0
```

Drop any section that has nothing in it.
