# AGENTS.md

Skills live in `skills/<name>/` (`SKILL.md`, optional `references/` and `scripts/`). Evals live in `evals/<name>/` and run with `claude plugin eval`.

## Rules

1. A skill must add what the model lacks: scripts, facts past its training cutoff, "never" guardrails it breaks by default, state across sessions, or the author's preferences. Drop it once the model no longer needs it.
2. Measure before shipping: at least 3 eval cases, with and without the plugin, `--runs 4`, pinned models. Δ must clear `2 × sqrt(2·p·(1−p)/n)`.
3. Keep `SKILL.md` under 100 lines. Move detail to `references/` or `scripts/`.
4. Prefer "never" rules. No skill whose triggers overlap another's.
5. If a skill didn't fire, fix its `description`, not its body.
6. Date perishable facts with `Checked: YYYY-MM-DD`.
7. A script must do what a one-line command can't.
8. When removing a skill, remove its evals and every mention of it.
