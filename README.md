# Skills

A small set of agent skills that change how an agent reasons and works.

## Install

Install one skill with the [skills](https://skills.sh) CLI:

```sh
npx skills add alexandretrotel/skills -g -s think-first-principles
```

Drop `-g` to install it in the current project instead of globally. Add `-a claude-code` (or another agent) to pick which agent gets it. Run `npx skills add alexandretrotel/skills -l` to list every skill in this repo.

## Skills

| Skill | What it does |
|---|---|
| [think-first-principles](skills/think-first-principles/) | Rebuilds a problem from what is actually true and recommends one option with the cheapest test. |
