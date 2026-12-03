---
name: pick-skill
description: Router over the skills of the alexandretrotel collection. Picks the one skill or workflow that fits the situation, says why, and names the next step. Use it when the user asks which skill to use, and before starting a task that one or several of these skills might cover when it isn't obvious which one fits. Skip it when the right skill is already clear.
---

# Pick skill

Recommend **one** skill, or one short sequence, for the situation. Say why in one sentence and name the skill to reach for next. Don't recite the whole map.

When an agent calls this skill on its own (not the user), don't stop to report the choice: say in one line which skill you're using and why, then load it and carry on with the task.

## 1. Find the skills

Use the skills this session lists (the harness's available skills and their descriptions); that is the source of truth, not your memory of the collection. Consider the skills of this collection: `define-goal`, `discover-solutions`, `choose-solution`, `think-first-principles`, `build-agency`, `derive-skills`, `find-evidence`, `use-official-skills`, `evaluate-skills`, `design-cli`, `design-components`, `summarize-content`, `infer-writing-style`, `clean-git`, `update-dependencies`, `enforce-code-quality`, `diagnose-postgres`, `migrate-post-quantum`, `clean-my-mac`. Skills listed in the session but missing here are new: use them too.

Workflows (several skills in sequence) are in `references/workflows.md`. Prefer a workflow when the job spans several stages, a single skill when one fits. Habits (skills to run daily, weekly, monthly or yearly) are there too: when you recommend one and the harness can schedule tasks, offer to schedule it.

Before recommending a skill, read its full instructions as the harness exposes them: the description says when to use it, the body says what it will and won't do.

Name skills as this session exposes them: `/alexandretrotel:<name>` from the plugin, `/<name>` when installed on their own. If a skill you'd recommend isn't installed, give the install command instead: `/plugin install alexandretrotel --marketplace alexandretrotel/skills` in Claude Code, or `npx skills add alexandretrotel/skills --skill <name> -g` elsewhere.

## 2. Choose

When two skills or workflows fit equally, ask one question that separates them instead of recommending both.

## 3. Answer

```
Use /<skill>: <one sentence on why it fits this situation>.
Then: /<next skill> <when to run it>.
```

For a workflow, list its steps with the user's subject filled into each, e.g. `/discover-solutions ways to run background jobs in our Node app`.
