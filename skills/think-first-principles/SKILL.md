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

At most 500 words, one line per table cell, numbers over adjectives.

```text
**Short answer:** <recommendation in one sentence>
**Test first:** <cheapest experiment, runnable in days>

Goal: <outcome without the current means, and how it is measured>

| Assumption | Type | Why it exists | Verdict |
(conventions first, then constraints, then laws)

Best possible: <number> vs today <number>, gap <x>, <arithmetic in one line>
(If the gap is under about 2x, write "Today's approach is near-optimal." and stop here.)

| Option | Drops | Cost / effort | Main risk |
(2 or 3 rows, plus the baseline if it survived)

**Pick:** <option>, because <the one fact that decides it>
**Would change my mind:** <fact>
```

For a narrow question ("challenge this one assumption"), skip the template and answer in under 300 words: verdict, what the thing provides, which part is convention, a cheaper replacement, the cheapest test.
