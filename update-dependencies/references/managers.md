# Package manager reference

Read only the sections for the managers you detected. Flags and setting names change from release to release. If a command fails or a flag is unknown, check `<tool> <cmd> --help` or the changelog of the installed version. Don't guess.

Each section gives: **cutoff** (the release-age / cooldown setting you must respect), **project** commands, and **self** (bumping the project's pin of the manager). Machine-wide updates (global packages, manager binaries, toolchains) are out of scope. Recommend topgrade for those.

## Contents
- [pnpm](#pnpm) · [npm](#npm) · [yarn](#yarn) · [bun](#bun) · [deno](#deno)
- [mise](#mise) · [cargo / rustup](#cargo--rustup) · [uv / Python](#uv--python) · [go](#go)

---

## pnpm

**Cutoff.** `minimumReleaseAge`, in **minutes**, in `pnpm-workspace.yaml` or the global `config.yaml` (`pnpm config get minimumReleaseAge`). Recent majors default to 1440 (1 day). Related: `minimumReleaseAgeExclude` (allowlist), `minimumReleaseAgeStrict`, `referenceTime`.
- pnpm can **prompt to add packages to `minimumReleaseAgeExclude`**, and `pnpm audit --fix` adds exclusions on its own. Both bypass the cutoff. Decline the prompt and run in non-interactive mode (`CI=1` or `--reporter=append-only`). If you run `pnpm audit --fix`, pass `--no-add-release-age-exclusions`.
- Never pass `--minimum-release-age 0` or `--minimum-release-age-exclude`.

**Project.**
```bash
pnpm outdated -r                      # add --long or --notes for release notes where the registry offers them
pnpm update -r                        # within declared ranges, safe pass
pnpm update -r --latest <pkg...>      # cross a range/major for packages you've vetted
pnpm update -r --latest               # all at once, only if nothing major is left to vet
pnpm outdated -r --include-github-actions   # recent pnpm can also see workflow `uses:`
```
- Catalogs (`catalog:` in `pnpm-workspace.yaml`): `pnpm update -r --latest` updates the catalog entry. Check the diff touched `pnpm-workspace.yaml`.
- `pnpm update` without `-r` only touches the root importer of a workspace.
- Overrides (`pnpm.overrides` / `overrides:` in workspace yaml) often pin a transitive dep for a CVE. Check that the pin is still needed and still the right version, but don't drop it silently.
- If `pnpm outdated` still lists something after `update --latest`, the usual causes are: version blocked by the cutoff, a peer-dependency constraint, a `pnpm.overrides` pin, or the package being pinned exactly (`1.2.3`) on purpose.

**Self.** `pnpm self-update` rewrites `packageManager` (and `engines.pnpm` / `devEngines` on recent versions) to the latest. Run it only when a `packageManager` field exists; without one it replaces the machine's pnpm binary instead, which is out of scope. Check the target version is older than the cutoff before writing it. Use `npm view pnpm time --json`.

## npm

**Cutoff.** `min-release-age` in **days** (`npm config get min-release-age`, `.npmrc`), available in npm 11.x late releases and later. The older equivalent is `before=<date>`. Don't set `--before` or `--min-release-age=0` to get around either.

**Project.**
```bash
npm outdated                # --workspaces / -ws for workspaces
npm update                  # within ranges; updates lockfile, and package.json ranges in recent npm
npm install <pkg>@latest    # cross a major after vetting; use -w <ws> for workspaces
```
npm has no `--latest` for update. For bulk major bumps, edit the ranges or install each package `@latest`. Don't reach for `npx npm-check-updates -u`, because it ignores the cutoff.

**Self.** Bump `packageManager: npm@x` / `engines.npm` / `devEngines` only if they're already there.

## yarn

Tell Berry (2+) and classic (1.x) apart with `yarn --version` inside the project.

**Cutoff (Berry).** `npmMinimalAgeGate` in `.yarnrc.yml` (a duration such as `3d`, or a number of minutes; can also be scoped per `npmScopes`). Exceptions go in `npmPreapprovedPackages`. Don't add entries to the exceptions list. Classic has no gate.

**Project (Berry).**
```bash
yarn outdated                         # needs plugin on older Berry; otherwise `yarn upgrade-interactive` (read the list, then quit)
yarn up '*'                           # bumps to latest of each package, which crosses majors, so prefer naming packages
yarn up <pkg>                         # one package to latest
yarn up -R <pkg>                      # refresh a transitive dep within ranges
yarn dedupe
```
**Project (classic).** `yarn outdated`, `yarn upgrade` (in range), `yarn upgrade <pkg> --latest`.

**Self.** `yarn set version latest` (updates `packageManager` and `.yarn/releases` if `yarnPath` is used; both belong in the commit) or `corepack up`. Classic projects: moving to Berry is a migration, so suggest it rather than doing it.

## bun

**Cutoff.** `minimumReleaseAge` in **seconds** under `[install]` in `bunfig.toml` (project) or `~/.bunfig.toml` / `$XDG_CONFIG_HOME/.bunfig.toml` (global). Exceptions: `minimumReleaseAgeExcludes`. Don't pass `--minimum-release-age 0`.

**Project.**
```bash
bun outdated            # --filter '*' / -r for workspaces on recent bun
bun update              # within ranges
bun update --latest <pkg...>
bun update -i           # interactive, so avoid in automation
```

**Self.** Bump `packageManager: bun@x` / `engines.bun` / `.bun-version` / the mise pin only if present. `bun upgrade` replaces the machine's binary, which is out of scope.

## deno

**Cutoff.** Recent deno has `minimumDependencyAge` in `deno.json`. Check `deno help outdated` for a matching flag. Respect it if set.

**Project.** `deno outdated`, `deno outdated --update` (in range), `deno outdated --update --latest [pkg]`.

**Self.** Bump the deno version in mise/CI only if pinned.

## mise

mise manages runtimes and CLI tools. Here it means the repo's `mise.toml` / `.tool-versions` only, never `~/.config/mise/config.toml`.

**Cutoff.** Check `mise settings ls 2>/dev/null | grep -iE 'before|age'`. Recent mise has an `install_before` setting (e.g. `"7d"`, also `--before` on install/upgrade). Respect it, and if it's absent, still apply any cutoff the user's other tools declare when choosing a version by hand.

**Project.**
```bash
mise outdated               # tools in this project
mise outdated --bump        # also shows what a pin bump would look like
mise upgrade --bump         # upgrades and rewrites the version in mise.toml
```
Pins like `node = "22"` already float within the major. `--bump` turns that into the new major, which counts as a major update to vet: a node major can break native modules, engines fields, CI images.

Run mise commands from the project directory, and pass the tool names from the project's config (`mise outdated node pnpm`, `mise upgrade --bump node pnpm`). Without names, mise also includes tools from the global config, which are out of scope. `mise upgrade` installs the new versions on the machine as a side effect, which is fine because it's what the project's pins require.

## cargo / rustup

**Cutoff.** Cargo has no built-in release-age gate. If the user has one elsewhere (Renovate `minimumReleaseAge`, a `cargo-cooldown` style config, a note in CLAUDE.md), apply it by hand: look at the publish date on crates.io (`cargo info <crate>` on recent cargo, or `https://crates.io/api/v1/crates/<crate>/versions`).

**Project.**
```bash
cargo update --dry-run --verbose   # what would change within semver; --verbose lists newer incompatible versions too
cargo update                       # in-range bump of Cargo.lock
cargo upgrade --incompatible --dry-run   # cargo-edit: shows major bumps; then cargo upgrade -p <crate> --incompatible
cargo update --breaking            # nightly-only alternative to cargo-edit
```
After: `cargo check --all-targets`, `cargo test`. For workspaces, bump `[workspace.dependencies]` once rather than in each member. Consider updating `rust-version` (MSRV) only when a dependency requires it, and say so.

**Toolchain.** `rust-toolchain.toml` with a specific `channel = "1.xx"` pin: suggest the bump rather than doing it if CI images or MSRV policy might depend on it.

## uv / Python

**Cutoff.** `exclude-newer` in `[tool.uv]` (pyproject.toml) or `uv.toml`. Recent uv accepts relative durations (`"7 days"`) as well as dates. Exceptions: `exclude-newer-package`. Don't override them.

**Project.**
```bash
uv lock --upgrade --dry-run     # preview (older uv: just run and inspect the diff)
uv lock --upgrade               # within the constraints in pyproject.toml
uv lock --upgrade-package <pkg>
uv sync
```
uv won't widen an upper bound (`<3`) or a `==` pin. Crossing one is a manual edit of `pyproject.toml` and counts as a major update to vet. Poetry: `poetry show --outdated`, `poetry update`; pip-tools: `pip-compile --upgrade`.

## go

**Cutoff.** None built in; apply the user's cutoff by hand from module publish times (`go list -m -versions -json <mod>` plus the proxy's `.info` timestamps).

**Project.**
```bash
go list -m -u all                # what's newer
go get -u ./... && go mod tidy   # minor/patch; majors are new import paths (/v2) and need code changes
go get -u=patch ./...            # patch only
```
**Toolchain.** `go` / `toolchain` lines in go.mod: bump `toolchain` freely, bump `go` (the minimum) only deliberately.
