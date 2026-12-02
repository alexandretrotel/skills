---
name: choose-solution
description: Pick the best solutions for a specific person or company and return the top 3 sorted by fit. Starts from who they are (goal, hard constraints, budget, team, skills, existing stack and commitments, risk tolerance), takes the options from a discover-solutions map, drops what violates a real constraint using first principles, verifies the few facts each finalist depends on with find-evidence, and scores the rest with criteria weighted by that profile. For each of the top 3 it says why it fits them, what it costs, the main risk, what would make it wrong and the cheapest test to run first. Use this whenever the user asks "which should we choose", "what's best for us", "pick for me", "recommend one", "top options for my situation", "should I use X or Y", or has a list of options or a landscape and needs to decide. Use it even when they only compare two options.
---

# Choose solution

The best option in general is rarely the best option for this team, this budget, this deadline. Know the entity, filter on what's truly fixed, verify what the choice rests on, then rank. Return three, not one: the runner-ups are the fallback when the first test fails.

Two failures. **Generic answer**: the most popular option, with "it depends" for context. **Fake precision**: a 47-row scoring matrix with weights nobody agreed to. A few criteria, weights the user can see and change.

## 1. Profile the entity

The goal comes from `define-goal` if it ran; if the goal is vague ("make it better"), run `define-goal` first. Then gather, from the conversation, the repo (stack, lockfiles, infra), memory, CLAUDE.md and company docs:

- **Goal and success measure**
- **Hard constraints**: budget, deadline, regulation, team size and skills, scale now and in a year
- **Already in place**: stack, contracts, data, commitments that make switching costly
- **Risk tolerance**: can they afford an early-stage tool, a migration, a single vendor?

Ask for what's missing and decisive in one message, with your guess as the default. Put the profile at the top of the output so the user can correct it.

## 2. Get the options

Use the `discover-solutions` map from this conversation. If there's none, run `discover-solutions` first; choosing from the two options the user happens to know is the failure this pair of skills exists to prevent.

## 3. Filter from first principles

- State each constraint as real (law, physics, money they don't have, a contract) or convention ("we always use X"), as `think-first-principles` does. Only real constraints eliminate.
- Drop options that violate a real constraint; keep a one-line reason each.
- If nothing survives, rebuild from what is actually required and add that option.

## 4. Verify what the finalists rest on

For each finalist, the 2–3 facts that would change the ranking if wrong: price at their volume, a limit, compatibility with their stack and versions, licence, maintenance status. Check them with `find-evidence`. Mark anything unverified.

## 5. Rank

Score finalists on 4–6 criteria weighted by the profile, for example: goal fit, total cost including switching, reversibility, evidence strength (from the map), team can run it, time to first value. Show the weights in one line; the user can change them.

```
## Choice: <problem> for <entity> (<date>)
Profile: <goal · hard constraints · in place · risk tolerance>   (correct me if wrong)
Weights: goal fit 30% · cost 20% · reversibility 20% · evidence 15% · team fit 15%

1. <option>: why it fits <entity> · cost · main risk · wrong if … · first test: <cheapest experiment, with pass/fail>
2. <option>: …
3. <option>: …

Dropped: <option> (violates <real constraint>), …
Unverified: <facts that would change the order>
```

#1 is the recommendation; the decision stays with the user. Make the first test small and reversible: a spike, a pilot, a two-week trial with a pass/fail number.

## Next

Before committing, check any remaining unverified fact with `find-evidence`. If the goal itself looks wrong after ranking, go back to `define-goal`. If you're not sure what to run, use `pick-skill`.
