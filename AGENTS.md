# AGENTS.md

Agent skills live in `skills/<name>/` (`SKILL.md`, optional `references/` and `scripts/`). Their evals live in `evals/<name>/` and run with `claude plugin eval`.

## Workflow

- Create and edit skills with Anthropic's `skill-creator` skill ([anthropics/skills](https://github.com/anthropics/skills)). Where it differs from this file, this file wins. Convert its evals into `evals/<name>/`.
- Install the tools with `brew bundle` and `pnpm install`. Run `pnpm check` before committing. It must pass.

## What earns a skill its place

A skill must add at least one thing the model lacks:

- scripts;
- facts past the training cutoff, or opinionated tool picks;
- "never" guardrails the model breaks by default;
- state kept across sessions;
- the author's preferences.

Restating a framework the model already knows does not count. How often a skill is used is not a criterion.

## Rules

1. Don't write what the model already does. Run the task without the skill first.
2. Don't ship without a measured Δ: at least 3 cases, run with and without the plugin, with `--runs 4` and pinned models. Δ must clear the 95% noise, about `2 × sqrt(2·p·(1−p)/n)` with `n` graded checks per version.
3. Don't exceed 100 lines in `SKILL.md`; aim for 80. Move detail to `references/` or `scripts/`.
4. Prefer "never" rules. Keep a "do X" only when the run without the plugin fails at X.
5. Don't add a router skill, or a skill whose triggers overlap another one. Merge them instead.
6. Don't fix the body when the skill didn't fire. Every case has a `skill-fired` grader. Fix the `description` first.
7. Don't trust a model-drafted skill, `skill-creator` output included, until it is evaluated.
8. Don't keep what the model has caught up on. Rerun the suite on each model release and drop whatever the baseline now passes.
9. Date perishable facts (versions, tool picks, prices) with `Checked: YYYY-MM-DD`, and review them quarterly.
10. Don't ship a script that a one-line command can replace. A script earns its place with non-trivial logic, input too large for context, counting, or a safety sandbox. Each script gets a smoke test on a fixture in `check-skills.sh`.
11. Don't leave dangling names. When a skill is removed or merged, update the `Next` sections, the README and the evals.

## Why these rules

- [SkillsBench](https://arxiv.org/abs/2602.12670):
  - compact skills gained +19pp, while comprehensive ones gained +0.7pp;
  - self-generated skills scored 8 to 11.5pp below having no skill;
  - gains were near zero where the model has strong priors.
- [SWE-Skills-Bench](https://arxiv.org/abs/2603.15401): 92 of 98 public skills had no significant effect.
- [Guardrails Beat Guidance](https://arxiv.org/abs/2604.11088): only constraints helped on their own.
- [Vercel](https://vercel.com/blog/agents-md-outperforms-skills-in-our-agent-evals): the skill never fired in 56% of runs.
