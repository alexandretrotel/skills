# Skills

Personal agent skills, grouped by the stage of work they help with. Not sure which one to use? Run `pick-skill` (`/pick-skill`, or `/alexandretrotel:pick-skill` with the plugin) and describe your situation.

## Install

The repo is a plugin for the major agent harnesses, and plain skills for everything else. Use one install method per harness, not both, or every skill shows up twice.

| Harness | Install |
|---|---|
| Claude Code | `/plugin install alexandretrotel --marketplace alexandretrotel/skills` |
| Codex | `codex plugin marketplace add alexandretrotel/skills`, then install `alexandretrotel` from `/plugins` |
| GitHub Copilot CLI | `copilot plugin install alexandretrotel/skills` |
| Gemini CLI | `gemini extensions install https://github.com/alexandretrotel/skills --auto-update` |
| Cursor and other [Agent Plugins](https://agent-plugins.org) clients | Load the repo as a plugin; it ships a root `plugin.json` |
| Any other agent | `npx skills add alexandretrotel/skills` (add `--skill find-evidence -g` for one skill, globally) |

In Claude Code, plugin skills are namespaced: `/alexandretrotel:find-evidence`, `/alexandretrotel:pick-skill`, and so on. They still trigger on their own when a request matches.

## Think before acting

Get the goal, the facts and the tool owners' guidance right before spending effort.

| Skill | What it does |
|---|---|
| [think-first-principles](skills/think-first-principles/) | Reasons about a problem from first principles: states the real goal, sorts every assumption into law, constraint or convention, estimates the theoretical best with numbers, rebuilds two or three options from what's actually true, and recommends one with the cheapest test to run first. |
| [find-evidence](skills/find-evidence/) | Checks claims against ground truth instead of memory: the installed version and its own files for code, then the official docs for that version read in their cheapest form (llms.txt, .md pages, grep), and primary sources for everything else (laws, rates, prices, specs). Cites what it checked and flags what it couldn't. Other skills lean on it. |
| [use-official-skills](skills/use-official-skills/) | Uses the guidance each tool's owner maintains for agents: before a task, finds the official skill for every tool, app, format or library it touches (loaded, shipped with the installed package or MCP server, the vendor's plugin or repo, the org catalog) and loads it, one-shot by default. In audit mode, proposes replacing CLAUDE.md, AGENTS.md, rules and copied skills that duplicate officially maintained ones, keeping only your own decisions. |

## Build

| Skill | What it does |
|---|---|
| [design-cli](skills/design-cli/) | Designs a new command-line tool or reworks an existing one following [clig.dev](https://clig.dev/): writes the interface spec first, probes the real binary for help, streams, exit codes, color and hangs, reports gaps by severity with rule IDs, and fixes them without breaking scripts that depend on the current interface. |

## Write and communicate

| Skill | What it does |
|---|---|
| [summarize-content](skills/summarize-content/) | Turns any content (docs, threads, meetings, tickets, PRs) into the shortest digest that keeps what the reader needs: infers the reader instead of asking, keeps only what's new and decision-changing, puts the bottom line first, and lays it out for scanning with short sentences, lists, tables, diagrams or code examples when the medium supports them. |

## Maintain a project

| Skill | What it does |
|---|---|
| [clean-git](skills/clean-git/) | Cleans a Git repo locally: stale or missing worktrees, merged, squash-merged or abandoned local branches, old stashes and throwaway local tags. Reports with evidence, deletes only what is clearly safe or approved, and never touches the remote or pull requests. |
| [update-dependencies](skills/update-dependencies/) | Updates a project's dependencies, package manager and toolchain pins to the latest versions, for any ecosystem (JS, Rust, Python, Go, Ruby, JVM, Docker…). Respects supply-chain release-age cutoffs, vets majors, asks before touching runtimes (Node, Python, Rust…) and suggests GitHub Actions bumps. |

## Maintain the machine

| Skill | What it does |
|---|---|
| [clean-my-mac](skills/clean-my-mac/) | Exhaustive macOS cleanup: audits memory, CPU, battery, disk, caches, dev tools, Homebrew, apps, login items and background processes, then cleans only what you approve. |

## Find the right one

| Skill | What it does |
|---|---|
| [pick-skill](skills/pick-skill/) | Router over these skills: describe your situation and it recommends one skill or one short workflow, says why, and names the next one. It reads the skills and workflows next to it, so it stays current as skills are added. Agents can also call it on their own when it's unclear which skill fits. |

## Workflows

A few skills in the order to run them, for a bigger job. Each page has when to use it, the steps with prompts to paste, and what you get from each step. Prompts use the short form (`/evidence`); with the plugin, type `/alexandretrotel:find-evidence`.

| Workflow | Skills | For |
|---|---|---|
| [New tool from scratch](skills/pick-skill/workflows/new-tool.md) | think-first-principles → use-official-skills → find-evidence → design-cli | Taking a CLI or small tool from idea to shipped |
| [Project upkeep](skills/pick-skill/workflows/project-upkeep.md) | clean-git → update-dependencies → use-official-skills (audit) | Keeping a repo healthy between features |
| [Big decision](skills/pick-skill/workflows/big-decision.md) | think-first-principles → find-evidence | Architecture, tooling, pricing or hiring choices that are costly to reverse |
| [Outsource my guidance](skills/pick-skill/workflows/outsource-guidance.md) | use-official-skills (audit) | Replacing hand-written or copied guidance with skills their owners maintain |
| [Machine upkeep](skills/pick-skill/workflows/machine-upkeep.md) | clean-my-mac | A full disk, a slow Mac, or monthly hygiene |
