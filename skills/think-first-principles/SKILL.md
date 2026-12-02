---
name: think-first-principles
description: Reason about a problem from first principles instead of by analogy. States the real goal, lists the assumptions hiding in the current approach, sorts each into physical law, real constraint or mere convention, breaks the problem down to what is actually true, estimates the theoretical best with numbers, then rebuilds two or three solutions from those truths and picks one with the cheapest test to run first. Works for engineering, architecture, product, pricing, cost, process, career and personal decisions. Use this whenever the user says "first principles", "from scratch", "rethink", "question our assumptions", "why do we even do X", "is there a fundamentally better way", "everyone does it this way but", "10x not 10%", or is stuck on a problem whose cost, speed or design everyone treats as fixed. Use it even if they only ask to challenge one assumption or sanity-check a plan that copies how others do it.
---

# First principles

Reasoning by analogy ("we do it like X does") is fast and usually fine. It fails when the copied solution carries constraints that no longer apply, or the goal changed. First principles strips a problem to what is actually true, then rebuilds.

Two failure modes:
- **Fake**: relabeling opinions or industry habits as "fundamentals", or decomposing a bit then rebuilding the same thing.
- **Reckless**: tearing down a convention without learning why it exists (Chesterton's fence), or reinventing what analogy already solved well.

The aim is a better answer, not a contrarian one: if the conventional solution survives scrutiny, say so.

**Vague problem?** If you can't tell the goal, the stakes or the hard constraints, ask up to three questions in one message. Otherwise proceed and state assumptions inline for the user to correct.

## Method

### 1. State the goal, not the solution

Rewrite the request as the outcome wanted, naming no current means: "we need a faster Postgres" becomes "users see search results in under 200 ms". Name how success is measured. If the goal is itself a means, ask "why?" until you reach something the user values for its own sake, and stop there.

### 2. Surface the assumptions

List what the obvious approach takes for granted: tools, steps, costs, timelines, who does what, what users want, what "everyone knows". Look especially for inherited numbers ("a release takes two weeks"), unchosen defaults, and solutions borrowed from another context (bigger company, older tech, other market).

### 3. Sort each assumption

| Type | Meaning | Treatment |
|---|---|---|
| **Law** | Physics, math, logic, hard limits of people or hardware | Keep. Build on it. |
| **Constraint** | Real but changeable at a cost: law, contracts, budget, deadlines, existing users, team skills | Keep, but price it. What would removing it cost? |
| **Convention** | Habit, preference, "best practice", how a competitor does it | Challenge. Keep only if it earns its place. |

Ask of each: what's the evidence? Would it hold if we started today? Before dropping a convention, find why it exists; if that reason still applies, it's a constraint. Stop decomposing at a law or a measurable number; deeper adds no leverage.

### 4. Find the theoretical best

Estimate the cost or time if only laws and priced constraints applied (raw-material cost, bytes that must move, minimum people who must touch a decision, latency set by light and disk). Show the arithmetic and sources. The gap to today is the opportunity; if it's small, the current approach is near-optimal: say so and stop.

### 5. Rebuild from the truths

From the kept laws and constraints only, build two or three solutions, at least one deliberately ignoring how it's done today. For each: how it reaches the goal, the kept constraint it's most exposed to, rough cost or effort. Include the conventional approach as baseline if it survived step 3.

### 6. Reality-check and decide

For the leading option: second-order effects? Why hasn't it been done (often there's a good answer: find it)? Riskiest remaining assumption, and the cheapest experiment to test it in days, not months? Recommend one option.

## Output

Open with a one-line answer. Keep it around 400–700 words: one line per table cell, only the 5–8 assumptions that carry the decision, numbers instead of adjectives. The structure makes the reasoning checkable; length doesn't.

```
**Short answer:** <the recommendation in one sentence>

## Goal
<outcome, how it's measured>

## Assumptions
| Assumption | Type | Evidence / why it exists | Verdict |
|---|---|---|---|

## What's actually true
- <laws and kept constraints, with numbers>

## Theoretical best
<estimate with arithmetic> vs today <number>: gap <×>

## Options rebuilt from scratch
1. **<name>**: how it works · exposed to · cost
2. ...

## Recommendation
<option>, because <one or two sentences>.
Test first: <cheapest experiment, what result would confirm or kill it>.
Would change my mind: <the fact that would flip this>.
```

**Narrow request** ("challenge this one assumption", "is this plan just copying X?"): skip the template; answer in under ~300 words. Give, in order: the verdict, what the thing protects against or provides (its reasons to exist), which of those apply here and which are convention, a cheaper replacement if any, the cheapest test, and an offer of the full pass. No goal section, no big table. Count the words before sending; over 300, cut.

When stuck on a step or the domain is unfamiliar, read `references/questions.md` (question bank per step, worked examples across domains).

## Next

Before acting on the recommendation, check the two or three facts it rests on with the `find-evidence` skill. If you don't know what options already exist, map them with `discover-solutions` first. If the answer is to build a tool, use `design-cli`. If you're not sure what to run, use `pick-skill`.
