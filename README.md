# Skills

Skills to think before acting, build tools, and maintain projects and machines. Not sure which one fits? Run `pick-skill` and describe your situation.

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

## Think before acting

| Skill | What it does |
|---|---|
| [think-first-principles](skills/think-first-principles/) | Sorts assumptions into law, constraint or convention, estimates the theoretical best, and recommends one rebuilt option with the cheapest test. |
| [find-evidence](skills/find-evidence/) | Checks claims against the installed version, then official docs, then primary sources, instead of memory. Cites what it checked. |
| [use-official-skills](skills/use-official-skills/) | Loads the agent skill each tool's owner maintains. Audit mode proposes replacing local guidance that duplicates it. |

## Build

| Skill | What it does |
|---|---|
| [design-cli](skills/design-cli/) | Designs or reworks a CLI following [clig.dev](https://clig.dev/): spec first, probes the real binary, fixes gaps without breaking existing scripts. |
| [evaluate-skills](skills/evaluate-skills/) | Tests a skill, or a change to it, with `claude plugin eval`: fixes broken cases, runs with and without the plugin, and says whether a difference beats the noise. |

## Write and communicate

| Skill | What it does |
|---|---|
| [summarize-content](skills/summarize-content/) | Condenses any content for its reader: bottom line first, only what's new and decision-changing, laid out for scanning. |

## Maintain a project

| Skill | What it does |
|---|---|
| [clean-git](skills/clean-git/) | Removes merged or abandoned local branches, worktrees, stashes and tags with evidence. Never touches the remote. |
| [update-dependencies](skills/update-dependencies/) | Updates dependencies and toolchain pins in any ecosystem. Respects release-age cutoffs, vets majors, asks before changing runtimes. |

## Maintain the machine

| Skill | What it does |
|---|---|
| [clean-my-mac](skills/clean-my-mac/) | Audits memory, CPU, battery, disk, caches, apps and background processes, then cleans only what you approve. |

## Find the right one

| Skill | What it does |
|---|---|
| [pick-skill](skills/pick-skill/) | Recommends one skill or workflow for your situation and names the next step. Discovers skills itself, so it stays current. |

## Workflows

Skills in the order to run them for a bigger job. Each page has prompts to paste; with the plugin, prefix them (`/alexandretrotel:find-evidence`).

| Workflow | Skills | For |
|---|---|---|
| [Project maintenance](skills/pick-skill/workflows/project-maintenance.md) | clean-git → update-dependencies → verify and commit → use-official-skills (audit) | Keeping a repo healthy between features |
| [Big decision](skills/pick-skill/workflows/big-decision.md) | think-first-principles → find-evidence | Choices that are costly to reverse |
