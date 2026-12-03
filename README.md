# Skills

Skills that make an agent think before it acts, check its facts, build to proven standards, and leave things cleaner than it found them.

## Install

Use one install method per harness, not both, or every skill shows up twice.

| Harness | Install |
|---|---|
| Claude Code | `/plugin install alexandretrotel --marketplace alexandretrotel/skills` |
| Codex | `codex plugin marketplace add alexandretrotel/skills`, then install `alexandretrotel` from `/plugins` |
| GitHub Copilot CLI | `copilot plugin install alexandretrotel/skills` |
| Gemini CLI | `gemini extensions install https://github.com/alexandretrotel/skills --auto-update` |
| Cursor and other [Agent Plugins](https://agent-plugins.org) clients | Load the repo as a plugin; it ships a root `plugin.json` |
| Any other agent | `npx skills add alexandretrotel/skills` (add `--skill find-evidence -g` for one skill, globally) |

In Claude Code, plugin skills are namespaced (`/alexandretrotel:find-evidence`) and still trigger on their own when a request matches.

## Skills

### Think and automate

| Skill | What it does |
|---|---|
| [think-first-principles](skills/think-first-principles/) | Sorts assumptions into law, constraint or convention, estimates the theoretical best, and recommends one rebuilt option with the cheapest test. |
| [derive-skills](skills/derive-skills/) | Finds what you do again and again from your agent history or a short interview, asks what you actually want gone, and picks the right form: rule, script, skill, hook, schedule or connector. |

### Check before trusting

| Skill | What it does |
|---|---|
| [find-evidence](skills/find-evidence/) | Loads the agent skill each tool's owner publishes, then checks claims against the installed version, official docs and primary sources instead of memory. Cites what it checked; can audit your rules for guidance that duplicates official skills. |
| [evaluate-skills](skills/evaluate-skills/) | Tests a skill, or a change to it, with `claude plugin eval`: fixes broken cases, runs with and without the plugin, and says whether a difference beats the noise. |

### Make it well

| Skill | What it does |
|---|---|
| [design-cli](skills/design-cli/) | Designs or reworks a CLI following [clig.dev](https://clig.dev/): spec first, probes the real binary, fixes gaps without breaking existing scripts. |
| [summarize-content](skills/summarize-content/) | Condenses any content for its reader: bottom line first, only what's new and decision-changing, laid out for scanning. |
| [infer-writing-style](skills/infer-writing-style/) | Fingerprints how someone writes, in 15 languages: measured habits, quoted evidence and testable rules, validated on a test passage and saved for reuse. |

### Leave it cleaner

| Skill | What it does |
|---|---|
| [update-dependencies](skills/update-dependencies/) | Updates dependencies and toolchain pins in any ecosystem. Respects release-age cutoffs, vets majors, asks before changing runtimes. |
| [enforce-code-quality](skills/enforce-code-quality/) | Adds the fastest maintained linter, formatter and quality checks for every file type in a repo (oxlint, oxfmt, fallow, ruff, ty, clippy, golangci-lint, zizmor…), wired into scripts, hooks and CI, with existing issues baselined. |
| [diagnose-postgres](skills/diagnose-postgres/) | Read-only Postgres health check (indexes, vacuum and wraparound, WAL, replication, locks, schema, security, backups) that saves each run and shows what was resolved, what got worse, and the deadlines. Fixes only what you approve. |
| [migrate-post-quantum](skills/migrate-post-quantum/) | Inventories post-quantum readiness on your machine and in a project (SSH, TLS, runtimes, VPNs, GPG and age keys, endpoints), splits what you control from what you don't, and fixes with approval. |

## Workflows

Skills that work better together. Run them in order; each one hands its output to the next.

| Goal | Steps |
|---|---|
| Challenge how it's always done | `think-first-principles` rebuilds the options → `find-evidence` checks the 2–3 facts the pick rests on |
| Build a CLI | `find-evidence` loads the stack's own skill → `design-cli` → `find-evidence` on the installed APIs |
| Fix a slow or growing Postgres | `diagnose-postgres` snapshot → `find-evidence` loads the vendor's Postgres skill → apply approved fixes → `diagnose-postgres` again to compare |
| Keep a repo healthy | `update-dependencies` → `enforce-code-quality` for any file type left unchecked → `find-evidence` (audit) on CLAUDE.md, rules and local skills |
| Improve a skill | `summarize-content` tightens the SKILL.md → `evaluate-skills` compares before and after |
| Automate what you repeat | `derive-skills` finds your routines and the form each needs → build the one you confirm → `evaluate-skills` tests it |

## Habits

Skills worth running on a schedule. If your harness can schedule tasks (Claude Code's `/schedule`, for example), schedule them; otherwise set a reminder and run them by hand.

| Every | Run |
|---|---|
| Week | `update-dependencies` on active repos; `diagnose-postgres` to compare with last week |
| Month | `derive-skills` on the month's history; `find-evidence` audit of your rules and skills; `migrate-post-quantum` to compare with last month's snapshot |
