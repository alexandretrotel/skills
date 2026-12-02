---
name: pick-skill
description: Router over the skills of the alexandretrotel collection and their workflows. Picks the one skill or short sequence that fits the situation, says why, and names the next step. Use it when the user asks which skill or workflow to use, and before starting a task that one or several of these skills might cover when it isn't obvious which one fits. Skip it when the right skill is already clear.
---

# Pick skill

Recommend **one** skill, or one short sequence, for the situation. Say why in one sentence and name the skill to reach for next. Don't recite the whole map.

When an agent calls this skill on its own (not the user), don't stop to report the choice: say in one line which skill you're using and why, then load it and carry on with the task.

## 1. Find the skills

The skills of this collection are the folders next to this one (`../*/SKILL.md` from this skill's directory). List them and read each `description`; that is the source of truth, so don't rely on memory of what the collection contains. If this skill was installed alone and has no siblings, use the skills this session lists, or the repo: https://github.com/alexandretrotel/skills/tree/main/skills.

Before recommending a skill, read its whole SKILL.md: the description says when to use it, the body says what it will actually do and what it won't.

Name skills the way this session exposes them: `/alexandretrotel:<name>` when they come from the plugin, `/<name>` when installed on their own. If a skill you'd recommend isn't installed, give the install command instead: `/plugin install alexandretrotel --marketplace alexandretrotel/skills` in Claude Code, or `npx skills add alexandretrotel/skills --skill <name> -g` elsewhere.

## 2. Single skill or workflow

A workflow is a short sequence of skills for a bigger job. They live in `workflows/` next to this file; list them and read the one whose "When to use it" matches. Prefer a workflow when the job spans several stages (decide then check facts, or clean, update and verify); prefer a single skill when it fits one.

When two skills or workflows fit equally, ask one question that separates them instead of recommending both.

## 3. Answer

```
Use /<skill>: <one sentence on why it fits this situation>.
Then: /<next skill> <when to run it>.
```

For a workflow, list its steps with the user's own subject filled into each prompt, for example `/find-evidence check current pricing and limits for the two hosting options you recommended`.
