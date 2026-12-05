# Skills

Agent skills to think before acting, check facts, build well and keep things clean.

## Install

Pick one method per harness, or every skill shows up twice.

| Harness | Install |
|---|---|
| Claude Code | `/plugin install alexandretrotel --marketplace alexandretrotel/skills` |
| Codex | `codex plugin marketplace add alexandretrotel/skills`, then install `alexandretrotel` from `/plugins` |
| GitHub Copilot CLI | `copilot plugin install alexandretrotel/skills` |
| Gemini CLI | `gemini extensions install https://github.com/alexandretrotel/skills --auto-update` |
| Cursor and other [Agent Plugins](https://agent-plugins.org) clients | Load the repo as a plugin |
| Any other agent | `npx skills add alexandretrotel/skills` |

## Skills

| Skill | What it does |
|---|---|
| [think-first-principles](skills/think-first-principles/) | Rebuilds a problem from what is actually true and recommends one option with the cheapest test. |
| [find-evidence](skills/find-evidence/) | Checks claims against the installed version, official docs and primary sources instead of memory. |
| [summarize-content](skills/summarize-content/) | Condenses any content for its reader, bottom line first. |
| [infer-writing-style](skills/infer-writing-style/) | Measures how someone writes and saves the style for reuse. |
| [update-dependencies](skills/update-dependencies/) | Updates dependencies in any ecosystem, respecting release-age cutoffs. |
| [diagnose-postgres](skills/diagnose-postgres/) | Read-only Postgres health check that tracks progress between runs. |
