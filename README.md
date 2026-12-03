# Skills

Skills that make an agent think before it acts, check its facts, build to proven standards, and leave things cleaner than it found them. Not sure which one fits? Run `pick-skill` and describe your situation.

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

### Think before acting

| Skill | What it does |
|---|---|
| [define-goal](skills/define-goal/) | Finds what you or your company actually want through short guided introspection, then writes it as a SMART goal with measures, constraints and non-goals. |
| [discover-solutions](skills/discover-solutions/) | Maps every known way to solve a problem from experts, big players, people who had it, books and research, sorted by evidence. Maps, doesn't pick. |
| [choose-solution](skills/choose-solution/) | Ranks the top 3 solutions for your profile: filters on real constraints, verifies the facts each rests on, shows the weights. |
| [think-first-principles](skills/think-first-principles/) | Sorts assumptions into law, constraint or convention, estimates the theoretical best, and recommends one rebuilt option with the cheapest test. |

### Act on it

| Skill | What it does |
|---|---|
| [build-agency](skills/build-agency/) | Trains high agency: a short profile of what you postpone and fear, the trap you fall into, then one uncomfortable-but-safe step done in the session and followed up next time. |
| [derive-skills](skills/derive-skills/) | Finds what you do again and again from your agent history or a short interview, asks what you actually want gone, and picks the right form: rule, script, skill, hook, schedule or connector. |

### Check before trusting

| Skill | What it does |
|---|---|
| [find-evidence](skills/find-evidence/) | Checks claims against the installed version, then official docs, then primary sources, instead of memory. Cites what it checked. |
| [use-official-skills](skills/use-official-skills/) | Loads the agent skill each tool's owner maintains. Audit mode proposes replacing local guidance that duplicates it. |
| [evaluate-skills](skills/evaluate-skills/) | Tests a skill, or a change to it, with `claude plugin eval`: fixes broken cases, runs with and without the plugin, and says whether a difference beats the noise. |

### Make it well

| Skill | What it does |
|---|---|
| [design-cli](skills/design-cli/) | Designs or reworks a CLI following [clig.dev](https://clig.dev/): spec first, probes the real binary, fixes gaps without breaking existing scripts. |
| [design-components](skills/design-components/) | Builds or reworks UI components following [components.build](https://www.components.build/): API first, composable parts, accessible by default, fixes gaps without breaking call sites. |
| [summarize-content](skills/summarize-content/) | Condenses any content for its reader: bottom line first, only what's new and decision-changing, laid out for scanning. |
| [infer-writing-style](skills/infer-writing-style/) | Fingerprints how someone writes, in 15 languages: measured habits, quoted evidence and testable rules, validated on a test passage and saved for reuse. |

### Leave it cleaner

| Skill | What it does |
|---|---|
| [clean-git](skills/clean-git/) | Removes merged or abandoned local branches, worktrees, stashes and tags with evidence. Never touches the remote. |
| [update-dependencies](skills/update-dependencies/) | Updates dependencies and toolchain pins in any ecosystem. Respects release-age cutoffs, vets majors, asks before changing runtimes. |
| [enforce-code-quality](skills/enforce-code-quality/) | Adds the fastest maintained linter, formatter and quality checks for every file type in a repo (oxlint, oxfmt, fallow, ruff, ty, clippy, golangci-lint, zizmor…), wired into scripts, hooks and CI, with existing issues baselined. |
| [diagnose-postgres](skills/diagnose-postgres/) | Read-only Postgres health check (indexes, vacuum and wraparound, WAL, replication, locks, schema, security, backups) that saves each run and shows what was resolved, what got worse, and the deadlines. Fixes only what you approve. |
| [migrate-post-quantum](skills/migrate-post-quantum/) | Inventories post-quantum readiness on your machine and in a project (SSH, TLS, runtimes, VPNs, GPG and age keys, endpoints), splits what you control from what you don't, fixes with approval, and tracks progress run over run. |
| [clean-my-mac](skills/clean-my-mac/) | Audits memory, CPU, battery, disk, caches, apps and background processes, then cleans only what you approve. |

### Find the right one

| Skill | What it does |
|---|---|
| [pick-skill](skills/pick-skill/) | Recommends one skill or workflow for your situation and names the next step. Discovers skills itself, so it stays current. |

## Workflows

Skills that work better together. Run them in order; each one hands its output to the next.

| Goal | Steps |
|---|---|
| Make a costly decision | `define-goal` → `discover-solutions` maps the options → `choose-solution` ranks the top 3 for you → `find-evidence` on what's still unverified |
| Get unstuck | `define-goal` finds what you actually want → `build-agency` turns it into a step done today, then follows up each session |
| Challenge how it's always done | `think-first-principles` rebuilds the options → `find-evidence` checks the 2–3 facts the pick rests on |
| Build a CLI or UI kit | `use-official-skills` loads the stack's own guidance → `design-cli` or `design-components` → `find-evidence` on the installed APIs |
| Fix a slow or growing Postgres | `diagnose-postgres` snapshot → `use-official-skills` for the vendor's Postgres skill → apply approved fixes → `diagnose-postgres` again to compare |
| Keep a repo healthy | `clean-git` → `update-dependencies` → `enforce-code-quality` for any file type left unchecked → `use-official-skills` (audit) on CLAUDE.md, rules and local skills |
| Improve a skill | `summarize-content` tightens the SKILL.md → `evaluate-skills` compares before and after |
| Automate what you repeat | `derive-skills` finds your routines and the form each needs → build the one you confirm → `evaluate-skills` tests it |

## Habits

Skills worth running on a schedule. If your harness can schedule tasks (Claude Code's `/schedule`, for example), schedule them; otherwise set a reminder and run them by hand.

| Every | Run |
|---|---|
| Day | `build-agency`: follow up yesterday's step, do today's |
| Week | `clean-git` and `update-dependencies` on active repos; `diagnose-postgres` to compare with last week; `clean-my-mac` |
| Month | `derive-skills` on the month's history; `use-official-skills` audit of your rules and skills; `migrate-post-quantum` to compare with last month's snapshot |
| Year | `define-goal` to revisit what you're aiming for |

Not sure where to start? `pick-skill` picks the skill or workflow for your situation.
