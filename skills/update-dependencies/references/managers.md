# Package managers

Only what is easy to get wrong. Flags change between releases: if one fails, check `<tool> <cmd> --help` for the installed version rather than guessing.

## Release-age cutoffs

Each setting links to its official docs. Names, units and defaults change between releases: when the linked page disagrees with this table, the page wins. Last checked 2026-12-02.

| Manager | Setting (unit) | Where | Never use |
|---|---|---|---|
| pnpm | [`minimumReleaseAge`](https://pnpm.io/settings/dependency-resolution#minimumreleaseage) (minutes; default 1440 on recent pnpm) | `pnpm-workspace.yaml`, `pnpm config get` | `--minimum-release-age 0`, adding to `minimumReleaseAgeExclude`. pnpm may prompt to add exclusions and `pnpm audit --fix` adds them: run with `CI=1`, pass `--no-add-release-age-exclusions` |
| npm | [`min-release-age`](https://docs.npmjs.com/cli/v11/using-npm/config#min-release-age) (days), older `before=<date>` | `.npmrc`, `npm config get` | `--min-release-age=0`, `--before`, `npx npm-check-updates -u` (ignores the cutoff) |
| yarn Berry | [`npmMinimalAgeGate`](https://yarnpkg.com/configuration/yarnrc#npmMinimalAgeGate) (`3d` or minutes) | `.yarnrc.yml` | adding to `npmPreapprovedPackages` |
| bun | [`minimumReleaseAge`](https://bun.com/docs/runtime/bunfig) (seconds) under `[install]` | `bunfig.toml`, `~/.bunfig.toml` | `--minimum-release-age 0`, `minimumReleaseAgeExcludes` |
| deno | [`minimumDependencyAge`](https://docs.deno.com/runtime/packages/supply_chain/) (ISO 8601 duration, e.g. `"P3D"`) | `deno.json` | exempting packages in its object form |
| uv | [`exclude-newer`](https://docs.astral.sh/uv/reference/settings/#exclude-newer) (date or `"7 days"`) | `[tool.uv]` in pyproject, `uv.toml` | `exclude-newer-package` |
| mise | [`minimum_release_age`](https://mise.jdx.dev/configuration/settings.html#minimum_release_age) (`"7d"`, or a date; default 24h). Older configs use `install_before`, deprecated since 2026.10 | `mise settings ls` | `"0s"` |
| cargo, go, Bundler, Composer, Maven, Gradle, pre-commit, Docker, Actions | none built in | | apply the project's strictest cutoff by hand from publish dates |

Publish dates: `npm view <pkg> time --json`, `https://crates.io/api/v1/crates/<c>/versions`, `https://pypi.org/pypi/<p>/json`, `go list -m -json <mod>@<v>` (`Time`), `gh api repos/O/R/releases`, `git ls-remote --tags`.

## Gotchas by manager

- **pnpm:** `pnpm update` without `-r` only touches the workspace root. `pnpm update -r --latest <pkg>` also updates `catalog:` entries in `pnpm-workspace.yaml`. Overrides often pin a CVE fix: check before dropping. `pnpm self-update` rewrites `packageManager` only when the field exists; without it, it replaces the global binary (out of scope).
- **npm:** no `update --latest`; cross majors with `npm install <pkg>@latest` (`-w <ws>`). A new npm major may need a newer Node (runtime question).
- **yarn:** check Berry vs classic with `yarn --version`. Berry `yarn up '*'` crosses majors, so name packages. `yarn set version latest` updates `packageManager` and `.yarn/releases`; classic → Berry is a migration, suggest it.
- **bun:** `bun update` (in range), `bun update --latest <pkg>`. If the code runs on bun, bun is a runtime. `bun upgrade` is global (out of scope).
- **mise:** only the repo's `mise.toml`/`.tool-versions`, never the global config. Pass tool names (`mise upgrade --bump pnpm`), otherwise global tools are included. Runtimes in it (node, python…) need the user's OK.
- **cargo:** `cargo update` (in range), `cargo upgrade --incompatible -p <crate>` (cargo-edit) for majors. Bump `[workspace.dependencies]` once. Recent cargo respects `rust-version`, so held-back crates may be waiting on an MSRV bump.
- **uv/Python:** `uv lock --upgrade`, `uv lock --upgrade-package <p>`, `uv sync`. uv won't cross `<N` or `==` pins: that's a manual, vetted edit. Poetry: `poetry show --outdated`, `poetry update`; pip-tools: `pip-compile --upgrade`.
- **go:** `go list -m -u all`, `go get -u ./... && go mod tidy`. Majors are new import paths (`/v2`). `go get -u` can raise the `go` line: check the diff and hold back anything that does.
- **Bundler:** `bundle outdated`, `bundle update --conservative`; `bundle update --bundler` bumps `BUNDLED WITH`.
- **Gradle/Maven:** exact pins, so everything goes through triage. Gradle wrapper: `./gradlew wrapper --gradle-version <v>` (twice to refresh the jar).
- **Docker:** language images (`node`, `python`, `golang`…) are runtime pins. Keep digest pinning and update tag and digest together.
- **pre-commit:** `pre-commit autoupdate` ignores any cutoff; check tag dates, then `--repo <url>` one by one (`--freeze` keeps SHAs).
- **Anything else** (Stack, Nix, submodules, vendored code…): find the file humans edit and the lockfile, the tool's outdated / in-range update commands, and its cutoff. If you can't update or verify it safely, report it as not updated with current vs latest.
