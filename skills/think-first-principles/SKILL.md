---
name: think-first-principles
description: Rebuild a problem from what is actually true instead of copying how it is usually done, then recommend one option and the cheapest test. Run it when the user asks for first principles, to rethink something, or to question assumptions.
disable-model-invocation: true
---

# First principles

Strip the problem to what is true, then rebuild. If the usual solution survives, say so.

## Steps

1. **Goal**: restate the outcome without naming the current means ("faster Postgres" becomes "search results in under 200 ms") and how it is measured.
2. **Assumptions**: list the 5 to 8 that carry the decision: tools, steps, inherited numbers, unchosen defaults, habits borrowed from another context.
3. **Sort each one**: law (physics, math, hard limits: keep), constraint (real but changeable at a price: keep and price it), convention (habit or "best practice": keep only if it earns its place). Before dropping a convention, find why it exists; if that reason still applies, it is a constraint.
4. **Theoretical best**: estimate cost or time if only laws and priced constraints applied, with the arithmetic. A small gap to today means the current approach is near-optimal: say so and stop.
5. **Rebuild**: two or three options from the kept truths only, one ignoring how it is done today, plus the conventional baseline if it survived.
6. **Decide**: one recommendation, the cheapest test to run in days, and the fact that would change your mind.

## Never

- Never relabel a habit or opinion as a fundamental.
- Never drop a convention without knowing why it exists.
- Never give a theoretical best without numbers.
- Never end without one recommendation and one test.

## Output

Open with a one-line answer, then about 400 to 700 words: one line per table cell, numbers over adjectives.

```text
**Short answer:** <recommendation in one sentence>

## Goal
## Assumptions
| Assumption | Type | Evidence / why it exists | Verdict |
## What's actually true
## Theoretical best
## Options rebuilt from scratch
## Recommendation
Test first: <cheapest experiment>
Would change my mind: <fact>
```

For a narrow question ("challenge this one assumption"), skip the template and answer in under 300 words: verdict, what the thing provides, which part is convention, a cheaper replacement, the cheapest test.
