# Tools by language

Picks as of December 2026: the fastest maintained tool that is production-ready, with the incumbent named when a team already uses it. Versions move fast: check the current release and flags with `find-evidence` before configuring.

**Watch** = promising but young; offer it, don't default to it.

## JavaScript and TypeScript

Install and run with the repo's package manager: `bun add -d` / `bunx` in Bun projects, `pnpm add -D` / `pnpm exec` otherwise.

**Bun projects** (Bun 1.4+): `bun fmt` formats JS, TS, CSS, HTML, JSON, YAML and Markdown natively (`--check`, `--staged`, `--changed`; settings in `bunfig.toml` `[fmt]`; `bun fmt --doctor` lists packages it replaces), and `bun check` type-checks with tsc's errors on all cores. Use them instead of oxfmt and tsc there; Bun has no linter, so oxlint still applies.

| Job | Default | Notes |
|---|---|---|
| Lint | **oxlint** | 700+ rules (ESLint core, typescript-eslint, react, jsx-a11y, import, unicorn, jest/vitest, next…). Migrate with `npx @oxlint/migrate` (add `--type-aware`). Keep ESLint only for a plugin with no oxlint equivalent |
| Type-aware lint | **oxlint `--type-aware`** with **tsrs** (or `oxlint-tsgolint`) | 60 of 62 typescript-eslint typed rules. tsrs (Nov 2026) is up to 5× faster and ~70% lighter than tsgolint; oxlint uses it automatically once installed. Needs TypeScript 7. `--type-check` also reports compiler errors in the same pass |
| Format | **oxfmt** | Prettier-compatible output, ~2× Biome; formats JS/TS, JSON, YAML, TOML, CSS, HTML, Markdown, MDX, GraphQL, Vue, Svelte; sorts imports, Tailwind classes and package.json. Still 0.x beta: pin the version; offer Prettier if the team wants a 1.x tool |
| All-in-one alternative | **Biome** | Lint + format + import sort in one tool, type rules without tsc (fewer, less precise). Fine to keep where already used |
| Presets | **ultracite** | Zero-config preset over oxlint/oxfmt or Biome; keep it if present and add rules through it |
| Types | **tsc** (TypeScript 7, native) | `tsc --noEmit`, or `oxlint --type-check`; frameworks have their own (`astro check`, `vue-tsc`, `svelte-check`) |
| Dead code, deps, cycles, duplication, boundaries | **fallow** | Rust, one binary: unused files/exports/deps, circular deps, duplication, complexity, architecture boundaries, design-system drift. `fallow audit` gates only what a PR introduces; baseline with `--save-baseline`. **knip** if you need its 140+ plugins |
| React | **react-doctor** | `npx react-doctor@latest`: 0–100 health score on correctness, performance, a11y, security; `--scope changed` in PRs; `ci install` writes a workflow |
| CSS | **stylelint** | Only for real CSS codebases; oxfmt formats CSS |
| Published libraries | **publint**, **@arethetypeswrong/cli** | Package exports and types resolve for every consumer |
| Monorepos | **pnpm catalogs**, then **sherif** | Catalogs (`catalog:` in pnpm-workspace.yaml; Bun supports them in the root package.json) give each shared dependency one version by construction. sherif lints what catalogs don't: versions left outside the catalog, package.json fields, unordered or duplicate deps |

## Python

| Job | Default | Notes |
|---|---|---|
| Lint + format | **ruff** | `ruff check --fix`, `ruff format`. 400+ default rules since 0.16; enable `preview` only deliberately. Replaces flake8, isort, black, pyupgrade, bandit (`S`) |
| Types | **ty** | Astral, 1.0 stable on 2026-12-01, fastest on most benchmarks. Keep **pyright**/**basedpyright** or **mypy** where established; **pyrefly** (Meta) is the other fast option |
| Dependencies | **deptry** | Unused, missing and transitive dependencies |
| Notebooks | ruff | Lints and formats `.ipynb` |

## Rust

| Job | Default | Notes |
|---|---|---|
| Format | **rustfmt** | `cargo fmt --all --check` |
| Lint | **clippy** | Configure in `[workspace.lints]` (members `lints.workspace = true`), not `#![deny]` attributes; CI `cargo clippy --workspace --all-targets --all-features --locked` (fails on any lint, since all are `deny`) |
| Supply chain | **cargo-deny** | Advisories, licenses, bans, sources: `cargo deny check` |
| Unused deps | **cargo-shear** | Parser-based, catches workspace deps; fewer false positives than cargo-machete. `--fix` removes them |
| Cargo.toml | **tombi** | Format and lint TOML, sorts keys |
| Docs | rustdoc | `RUSTDOCFLAGS="-D warnings" cargo doc --no-deps` |
| Published crates | **cargo-semver-checks** | Catches breaking API changes before release |

Clippy starting point, every lint an error:

```toml
[workspace.lints.rust]
unsafe_code = "forbid"
unused_qualifications = "deny"
warnings = "deny"

[workspace.lints.clippy]
all = { level = "deny", priority = -1 }
pedantic = { level = "deny", priority = -1 }
module_name_repetitions = "allow"
missing_errors_doc = "allow"
missing_panics_doc = "allow"
dbg_macro = "deny"
todo = "deny"
unwrap_used = "deny"
expect_used = "deny"
print_stdout = "deny"
```

Groups need `priority = -1` so single-lint overrides win. A lint is either `deny` or `allow` with a reason, never `warn`. Allow `print_stdout` in CLIs and drop `unsafe_code = "forbid"` for FFI crates; add `missing_docs = "deny"` for libraries; `expect_used` can be allowed in tests with `allow-expect-in-tests = true` in `clippy.toml`.

## Go

| Job | Default | Notes |
|---|---|---|
| Lint | **golangci-lint v2** | `version: "2"`, `linters.default: standard` plus `gosec`, `revive`, `errorlint`, `bodyclose`, `nolintlint`, `modernize`, `exhaustive`, `gocritic`. Existing code: `--new-from-merge-base=main` |
| Format | **golangci-lint fmt** | Runs `gofumpt` and `goimports` (enable under `formatters`) |
| Vulnerabilities | **govulncheck** | Only reports vulnerable code paths actually called |

## Config and data files

| Files | Lint | Format | Notes |
|---|---|---|---|
| YAML | **yamllint** (Watch: **ryl**, Rust, reads yamllint config) | oxfmt in JS projects, else **yamlfmt** | Kubernetes: **kubeconform** for schemas |
| GitHub Actions | **actionlint** + **zizmor** | | actionlint for correctness (runs shellcheck on `run:`), zizmor for security (injection, permissions, unpinned actions) |
| TOML | **tombi** (`--error-on-warnings`) | tombi or oxfmt | taplo is unmaintained |
| JSON | schema in editor | oxfmt or Biome | |
| Markdown | **rumdl** | rumdl | Rust, markdownlint-compatible rules and config, 10× faster than markdownlint-cli2 |
| .editorconfig | **editorconfig-checker** | | |

## Scripts, containers, infra, data

| Files | Lint | Format | Notes |
|---|---|---|---|
| Shell | **shellcheck** | **shfmt** | Watch: **shuck** (Rust, shellcheck-compatible mode, zsh) |
| Dockerfile | **hadolint** | | Watch: radolint. Images: **dockle** or **trivy image** |
| SQL | **sqlfluff** (or **sqruff** when speed matters) | same | Postgres migrations: **squawk** (locks, rewrites, unsafe DDL) |
| Terraform | **tflint** | `terraform fmt` | Security: **trivy config** |
| Nix | **statix**, **deadnix** | **nixfmt** | |
| Protobuf | **buf lint**, **buf breaking** | `buf format` | |

## Other languages

| Language | Lint / analyze | Format |
|---|---|---|
| PHP | **mago** (lint + analyzer + architecture guard, 1.x); **PHPStan** where established | mago, or **Pint** in Laravel |
| Ruby | **RuboCop**, or **Standard** for zero-config (Watch: sonicop) | same |
| Kotlin | **detekt** | **ktlint** |
| Swift | **SwiftLint** | **swift format** (in the toolchain) |
| Java | **Error Prone** + **NullAway** | **palantir-java-format** or **google-java-format** via Spotless |
| C / C++ | **clang-tidy** | **clang-format** |
| C# | .NET analyzers (`AnalysisLevel` latest, warnings as errors in CI) | `dotnet format` |
| Elixir | **credo**, **dialyxir** | `mix format` |
| Dart / Flutter | `dart analyze` with `package:lints` or `flutter_lints` | `dart format` |
| Lua | **selene** | **StyLua** |
| Zig | `zig build` warnings | `zig fmt` |

## Every repo

| Job | Tool | Notes |
|---|---|---|
| Spelling | **typos** | Low false positives, fixes in place |
| Secrets | **betterleaks** | Gitleaks successor by its author, same config and flags; gitleaks is maintenance-only |
| Vulnerable dependencies | **osv-scanner** | All ecosystems in one pass |
| Git hooks | **prek** (pre-commit compatible, Rust) or **lefthook** | Reuse whatever runner exists (husky + lint-staged included) |
| Tool versions | **mise** | Pins non-npm tools (shellcheck, hadolint, golangci-lint…) for local and CI |
