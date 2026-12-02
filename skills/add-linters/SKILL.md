---
name: add-linters
description: Add or modernize linters, formatters and code-quality checks in a project, for every language and file type it contains, picking the most recent, fastest maintained tool for each (oxlint with type-aware rules through tsrs, oxfmt, fallow and react-doctor for JS/TS, or bun fmt and bun check in Bun projects; ruff and ty for Python; clippy with workspace lints, rustfmt, cargo-deny and cargo-shear for Rust; golangci-lint v2 for Go; actionlint and zizmor for GitHub Actions; tombi, rumdl, yamllint, shellcheck, shfmt, hadolint, sqlfluff and squawk, mago, RuboCop, detekt, SwiftLint, clang-tidy and more; typos, betterleaks and osv-scanner everywhere). Detects what exists, keeps what the team chose unless a migration is clearly worth it, configures strict but sane rules, wires scripts, git hooks and CI, baselines existing code so only new issues fail, and runs everything once. Use this whenever the user asks to "add linting", "set up a linter/formatter", "add oxlint", "replace ESLint/Prettier", "code quality", "set up clippy", "ruff", "pre-commit hooks", "lint in CI", "what linters should I use", or starts a new project. Use it even when they name only one language or one tool.
---

# Add linters

Every file type in the repo gets a formatter, a linter and, where the language has them, type checks and deeper analysis (dead code, dependencies, security). Fast tools get run; slow ones get skipped. Picks and settings are in `references/tools.md`.

Two failures. **Tool churn**: replacing a working setup because a newer tool exists, or adding three tools that check the same thing. **Red wall**: enabling 400 rules on an existing codebase, then disabling them one by one to get green. Baseline existing issues instead and fail only on new ones.

## 1. Detect

```
bash scripts/detect.sh [dir]
```

(path relative to this skill's directory). It lists file counts per language, existing lint/format/hook/CI configs, manifests and package.json scripts. Also read CI workflows and the hook config to see what actually runs.

## 2. Plan per file type

For each language or file type present, from `references/tools.md`:

- **Missing**: add the default.
- **Present and fine**: keep it, only tighten settings.
- **Present but slow, unmaintained or deprecated** (ESLint → oxlint, Prettier → oxfmt, knip → fallow, taplo → tombi, gitleaks → betterleaks, markdownlint → rumdl, flake8/black/isort → ruff): propose the migration with the tool's own migrator; do it only when the user agrees.
- **Young tools** (marked Watch): mention, don't install.

Show the plan as a table (`File type | Today | Proposed tool | Alternatives | Why`) and **ask the user to pick before installing anything**: the default first, the alternatives from the reference (e.g. oxfmt or Prettier or Biome, ty or pyright, prek or lefthook). Install nothing until they answer. Check versions and flags with `find-evidence`; load the tool's official agent skill if it ships one (`use-official-skills`; react-doctor and fallow do).

## 3. Configure

- Pin versions: dev dependencies for npm tools (with the repo's package manager: Bun, pnpm, npm), `uv` dev group for Python, `mise.toml` for standalone binaries.
- One config file per tool at the repo root, the tool's native format; shared settings at the workspace level (`[workspace.lints]`, pnpm catalog).
- **Errors, never warnings.** A warning gets skipped, so every enabled rule fails the check (`deny`, `error`, `--deny-warnings`, `--max-warnings=0`, `--error-on-warnings`). A rule you won't fix is turned off with a reason, not downgraded.
- Strict on correctness and security, light on style the formatter already owns. Never two tools formatting the same files.
- Existing code: baseline or diff-scope (`fallow --save-baseline`, `react-doctor --scope changed`, `golangci-lint --new-from-merge-base`, a ruff `per-file-ignores` list, scoped `allow`s with a reason). Record what's baselined so it can shrink.

## 4. Wire it

- **Scripts**: one `lint`, one `format`, one `check` entry point (package.json scripts, `justfile`, `mise` tasks or Makefile, whichever the repo uses).
- **Git hooks**: the existing runner, else prek or lefthook. Hooks run formatters and fast linters on staged files only; type checks and whole-repo analysis go to CI.
- **CI**: one job running the check entry point with `--check`/`--locked`, failing on new issues. Pin actions by SHA; zizmor will say so.

## 5. Run once

Run formatters, then autofixes, then the full check. Commit formatting separately from config so blame stays readable (`.git-blame-ignore-revs`). Report:

```
| File type | Tool | Result |
```

Then what was baselined, what needs a human decision, and anything not covered.

## Boundaries

- Never disable a rule just to get green; baseline it or ask.
- Never replace a tool or remove a config without approval.
- Run fixes only on a clean working tree or one the user agreed to touch.

## Next

To bump the tools later, `update-dependencies`. If a tool's behavior or flag is unclear, `find-evidence`. If you're not sure what to run, use `pick-skill`.
