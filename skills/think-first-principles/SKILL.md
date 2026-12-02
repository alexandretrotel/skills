---
name: think-first-principles
description: Reason about a problem from first principles instead of by analogy. States the real goal, lists the assumptions hiding in the current approach, sorts each into physical law, real constraint or mere convention, breaks the problem down to what is actually true, estimates the theoretical best with numbers, then rebuilds two or three solutions from those truths and picks one with the cheapest test to run first. Works for engineering, architecture, product, pricing, cost, process, career and personal decisions. Use this whenever the user says "first principles", "from scratch", "rethink", "question our assumptions", "why do we even do X", "is there a fundamentally better way", "everyone does it this way but", "10x not 10%", or is stuck on a problem whose cost, speed or design everyone treats as fixed. Use it even if they only ask to challenge one assumption or sanity-check a plan that copies how others do it.
---

# First principles

Reasoning by analogy ("we do it like X does", "that's how it's always been done") is fast and usually fine. It fails when the copied solution carries constraints that no longer apply, or when the goal changed. First-principles thinking strips a problem down to what is actually true, then rebuilds from there.

Two ways to get this wrong. **Fake first principles**: relabeling opinions or industry habits as "fundamentals", or decomposing a bit and then rebuilding the same thing. **Reckless first principles**: tearing down a convention without learning why it exists (Chesterton's fence), or reinventing what analogy already solved well. The point is a better answer, not a contrarian one: if the conventional solution survives scrutiny, say so.

## When the problem is vague

If you can't tell the goal, the stakes or the hard constraints, ask up to three questions in one message. Otherwise proceed and state your assumptions inline; the user can correct them.

## Method

### 1. State the goal, not the solution

Rewrite the request as the outcome wanted, without naming any current means. "We need a faster Postgres" becomes "users see search results in under 200 ms". "Hire a designer" becomes "ship screens users understand without a walkthrough". Name how success is measured. If the stated goal is itself a means, ask "why?" until you reach something the user values for its own sake, and stop there.

### 2. Surface the assumptions

List what the current or obvious approach takes for granted: tools, steps, costs, timelines, who does what, what users want, what "everyone knows". Look in particular for inherited numbers ("a release takes two weeks"), unchosen defaults, and solutions borrowed from a different context (bigger company, older tech, other market).

### 3. Sort each assumption

| Type | Meaning | Treatment |
|---|---|---|
| **Law** | Physics, math, logic, hard limits of people or hardware | Keep. Build on it. |
| **Constraint** | Real but changeable at a cost: law, contracts, budget, deadlines, existing users, team skills | Keep, but price it. What would removing it cost? |
| **Convention** | Habit, preference, "best practice", how a competitor does it | Challenge. Keep only if it earns its place. |

For each, ask: what's the evidence? Would it still hold if we started today? Who decided, and why? What if the opposite were true? Before dropping a convention, find the reason it exists; if the reason still applies, it's a constraint, not a convention.

Stop decomposing when you hit a law or a number you can measure. Going deeper than that adds no leverage.

### 4. Find the theoretical best

Estimate what the outcome would cost or take if only laws and priced constraints applied: the raw-material cost of the part, the bytes that actually need to move, the minimum number of people who must touch a decision, the latency set by the speed of light and disk. Do the arithmetic; show the numbers and where they come from. The gap between today and this floor is the size of the opportunity. A small gap means the current approach is near-optimal: say so and stop.

### 5. Rebuild from the truths

Using only the laws and constraints you kept, construct two or three solutions. Make at least one deliberately ignore how it's done today. For each: how it reaches the goal, which kept constraint it's most exposed to, and rough cost or effort. Include the conventional approach as a baseline when it survived step 3.

### 6. Reality-check and decide

For the leading option: what are the second-order effects? Why hasn't it been done already (often a good answer exists: find it)? What's the riskiest assumption left, and what's the cheapest experiment that would test it in days, not months? Recommend one option.

## Output

Use this structure. Open with a one-line answer so the reader gets the verdict before the reasoning. Keep the whole thing short, around 400–700 words: one line per table cell, only the 5–8 assumptions that carry the decision, and numbers instead of adjectives. The structure is what makes the reasoning checkable; length doesn't.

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

For a narrow request ("challenge this one assumption", "is this plan just copying X?"), skip the template and answer in under ~300 words: the verdict first, what the thing actually protects against or provides (its reasons to exist), which of those apply here and which are convention, a cheaper replacement if there is one, the cheapest test, and an offer of the full pass. No goal section, no big table.

`references/questions.md` has a question bank per step and worked examples across domains. Read it when you're stuck on a step or the domain is unfamiliar.

## Next

Before acting on the recommendation, check the two or three facts it rests on with the `find-evidence` skill. If the answer is to build a tool, use `design-cli`. If you're not sure what to run, use `pick-skill`.
