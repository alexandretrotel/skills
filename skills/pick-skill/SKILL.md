---
name: pick-skill
description: Ask which skill or workflow fits your situation. A router over the skills in alexandretrotel/skills.
disable-model-invocation: true
---

# Pick skill

Recommend **one** skill, or one short sequence, for the user's situation. Say why in one sentence and name the skill they'd reach for next. Don't recite the whole map.

Before stating what a skill does or recommending it, read its SKILL.md (in this session's skills, `~/.claude/skills/<name>/`, or the repo). The summaries below are for orientation only and can be stale. If a skill isn't installed, give the install command: `npx skills add alexandretrotel/skills --skill <name> -g`.

If the situation is ambiguous between two branches below, ask one question that settles it instead of recommending both.

## The skills, by stage

**Think before acting.** Get the goal and the facts right before spending effort.
- **`/first-principles`**: when the problem, plan or cost is treated as fixed and might not be. Goal, assumptions sorted into law / constraint / convention, theoretical best, rebuilt options, cheapest test.
- **`/evidence`**: when a detail could be wrong and matters: an API or flag in the installed version, a config key, a rate, a price, a date. Checks installed files first, then official docs read cheaply, then primary sources. Other skills lean on it; reach for it directly when the *facts* are what's missing.

**Build.**
- **`/design-cli`**: a new command-line tool, or reworking an existing one's flags, help, output, errors and exit codes against clig.dev.

**Maintain a project.**
- **`/clean-git`**: stale branches, worktrees, tags and stashes in the local repo. Local only.
- **`/update-dependencies`**: bump dependencies and toolchain pins in the current project, respecting release-age cutoffs, vetting majors, asking before runtimes.

**Maintain the machine.**
- **`/clean-my-mac`**: disk full, Mac slow, battery drain, fans, too many background processes.

## Workflows

A workflow is a short sequence of the skills above for a bigger job.

**New tool from scratch**: you're about to build a CLI, script or small tool.
1. `/first-principles` if it's unclear the tool should exist, or in this shape. Skip when the need is obvious.
2. `/evidence` on the libraries you'll build on: installed versions, current APIs, the argument parser's real options.
3. `/design-cli` to write the interface spec, then build it.
4. Run the project's tests and the tool itself on real input.

**Project upkeep**: a codebase you'll keep working in.
1. `/clean-git` so the branch list reflects reality. Skip if the repo is already tidy.
2. `/update-dependencies`. It uses `/evidence`-style checks on changelogs to vet majors.
3. Run lint, typecheck, tests and build; commit.

**Big decision**: architecture, tooling, pricing, hiring, any choice everyone treats as obvious.
1. `/first-principles` for the goal, the assumptions and the options.
2. `/evidence` on the two or three facts the recommendation rests on (costs, limits, versions, rules).
3. Revisit the recommendation if a checked fact moved.

**Machine upkeep**: the computer, not a project.
1. `/clean-my-mac`.
2. Global tools are out of scope for `/update-dependencies`; follow `/clean-my-mac`'s advice for those.

## How to answer

```
Use /<skill>: <one sentence on why it fits this situation>.
Then: /<next skill> <when to run it>.
```

For a workflow, list its steps with the user's own subject filled into each prompt, for example `/evidence check the zod version and the email API we'll use`.
