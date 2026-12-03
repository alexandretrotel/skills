# Workflows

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

A workflow applies only when its skills are available in this session; otherwise recommend the steps that are, and say which are missing.

# Habits

Skills worth running on a schedule. If your harness can schedule tasks (Claude Code's `/schedule`, for example), schedule them; otherwise set a reminder and run them by hand.

| Every | Run |
|---|---|
| Day | `build-agency`: follow up yesterday's step, do today's |
| Week | `clean-git` and `update-dependencies` on active repos; `diagnose-postgres` to compare with last week; `clean-my-mac` |
| Month | `derive-skills` on the month's history; `use-official-skills` audit of your rules and skills; `migrate-post-quantum` to compare with last month's snapshot |
| Year | `define-goal` to revisit what you're aiming for |
