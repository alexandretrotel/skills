---
name: derive-skills
description: Find what the user does again and again and decide, task by task, whether it should become a skill, a rule in memory, a script, a hook, a scheduled agent, a connector, or stay manual. Reads the agent's session history when available (Claude Code, Codex, Gemini CLI) with a local script that clusters recurring requests and their cadence, otherwise interviews the user about their day, week and periodic check-ups. Checks with the user whether they actually want each task automated (some are done by hand because they enjoy them or learn from them), picks the right form from first principles, looks for an existing official skill first, and ranks candidates by time saved. Builds one only after the user confirms. Use this whenever the user asks "what should I automate", "what could be a skill", "derive skills from my sessions", "find my routines", "I keep asking you the same thing", "what do I do every week", "save me time", or wants a periodic review of their workflows. Use it even when they only describe their week and ask what's worth automating.
---

# Derive skills

A routine is worth automating when it repeats, follows the same steps, costs real time, and the user doesn't want to do it. Find the repetition from evidence, not from what sounds automatable; then let the user say which ones they want gone.

Two failures. **Automating everything**: a skill for a task done twice, or for one the user enjoys. **Wrong form**: a skill for what is really a preference (a rule), a deterministic command (a script) or a time trigger (a schedule).

## 1. Gather

- **History**, if the harness keeps it: `python3 scripts/routines.py` (paths relative to this skill's directory) reads Claude Code, Codex and Gemini CLI session stores locally, or files you pass, and prints recurring requests with count, cadence, projects and examples. Default window 90 days (`--since 30d`, `--since all`). Ask before reading history the user didn't mention.
- **What's already known**: memory, CLAUDE.md or AGENTS.md, installed skills, and connectors the session has (calendar, mail, issue tracker) if the user agrees.
- **No history, or too little** (under ~3 weeks): interview, two rounds at most. "Walk me through a typical workday." "What do you do every week without fail?" "What happens monthly or quarterly: reports, reviews, renewals, check-ups?" "What do you keep re-explaining to me?"

## 2. List the routines

Merge clusters that are the same task in different words. For each:

```
Task: <in the user's words>
Evidence: <count, cadence, dates, or "from interview">
Time per run: <estimate, ask if unclear>
Steps: <what happens each time>
Trigger: <a time, an event (PR opened, email received), or the user remembering>
Variance: <same every time, or judgment needed>
```

Drop what happened fewer than three times, unless it's long and periodic (a quarterly report).

## 3. Ask whether they want it gone

For each candidate, run the short version of `define-goal`'s probes: "Do you like doing this? Would you miss it? Does doing it yourself keep you in touch with something?" Tasks done by hand for pleasure, craft or learning stay manual; offer only the part they dislike (gathering inputs, formatting). One question per task, all candidates in one message.

## 4. Pick the form

Apply `think-first-principles`: what does the task actually need?

| The task is | Form |
|---|---|
| A preference repeated or a correction given more than once | A rule in memory or CLAUDE.md, not a skill |
| Fixed steps, no judgment | A script or a slash command |
| Steps plus judgment, knowledge or a quality bar | A skill |
| Triggered by a harness event (edit, commit, session start) | A hook |
| Triggered by time | A scheduled agent or cron job |
| Needs data from an outside app | A connector or MCP server, plus one of the above |
| Rare, or different every time | Nothing |

Before proposing to build anything, check that an installed skill or the tool owner's official skill doesn't already cover it (`use-official-skills`).

## 5. Rank and propose

```
| # | Task | Form | Saves / month | Build effort | Why this form |
```

Saves per month = runs per month × minutes per run × share automated. Rank by that against build effort; put rules first, since they cost almost nothing. Propose the top one with the cheapest first version, and build it only after the user confirms (with the harness's skill-creation tool if there is one). For a new skill, write evals too (`evaluate-skills`).

## Boundaries

- History stays local: read it on this machine, show aggregates and short snippets, never send it anywhere or store copies. The script redacts tokens and emails; still skip anything sensitive.
- The user decides what is automated. Never schedule, hook or connect anything without explicit approval.

## Next

To test a skill you built, `evaluate-skills`. If a candidate looks like a decision between tools, `discover-solutions` then `choose-solution`. If you're not sure what to run, use `pick-skill`.
