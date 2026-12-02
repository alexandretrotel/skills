# Agent guidance for this repo

Agent skills, shipped as plugins for several harnesses (see README). When adding or changing a skill:

- **Layout:** `skills/<name>/SKILL.md`, with optional `scripts/`, `references/` and `evals/evals.json`.
- **Names always start with a verb**, in kebab-case: `clean-git`, `pick-skill`, `find-evidence`. The folder name and the `name` in `SKILL.md` must match.
- **End every SKILL.md with a `## Next` section** naming the skill to reach for next, without a `/` prefix.
- **Don't list skill names** in `pick-skill` or in shared config: `pick-skill` discovers its siblings. Add or update a workflow in `skills/pick-skill/workflows/` if the skill fits one.
- **README:** add a row in the group that fits (think before acting, build, write and communicate, maintain a project, maintain the machine), and update the workflows table if a workflow changed.
- **Validate before committing:** `claude plugin validate .`, and run the skill's evals when it has some.
- Commits use conventional messages: `feat(<skill>): …`, `docs: …`.
