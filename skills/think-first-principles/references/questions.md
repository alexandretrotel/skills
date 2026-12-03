# Question bank and examples

## Questions per step

### Goal

- What would the user or customer notice if this were solved?
- If we had this tomorrow, what would we do with it? (exposes the goal behind the goal)
- What's the number that says we're done?
- Example rewrite: "Hire a designer" becomes "ship screens users understand without a walkthrough".

### Assumptions

- What are we taking as given that we never decided?
- Which numbers here came from "that's how long it takes"?
- What would a newcomer with no history find strange?
- Which parts were designed for a context we're no longer in (scale, team size, tech, regulation)?

### Sorting

- What's the evidence, and is it from our situation or someone else's?
- What breaks, concretely, if we drop this?
- Is the limit in the world or in our process?
- Why did someone put this fence here? Does that reason still hold?
- Who decided, and why?
- What if the opposite were true?

### Theoretical best

- What are the irreducible inputs (materials, data, decisions, people) and what does each cost at market rate?
- What would this take if every step ran at the speed of its slowest physical limit?
- Ratio of today's cost to the floor? (Above ~3×, convention is probably doing the work.)

### Rebuild

- If we started a company today to solve only this, what would it build?
- What if one resource were free, and another 10× more expensive?
- Can we remove a step entirely rather than speed it up? The best part is no part.

### Reality check

- Who has tried this, and what stopped them?
- What does this make worse for someone else?
- What's the smallest version we could run this week?

## Worked examples (short)

**Engineering: "CI takes 40 minutes, we need bigger runners."**
Goal: a developer knows within 5 minutes whether their change broke something. Assumption "every PR runs the full suite" is a convention. Truth: the PR touched 3 packages; their tests take 90 s on one core. Floor ≈ 2 min including install with a warm cache. Rebuilt: affected-only tests + cached deps; full suite nightly and on merge. Test first: run affected-only on last 50 PRs, count misses the full suite caught.

**Product: "Onboarding needs a better tutorial."**
Goal: new users reach first value (first report sent) in one session. Assumption "users need to learn the tool first" is a convention. Truth: 70% drop at the empty-state screen. Rebuilt: pre-fill with a sample report from their own data; remove the tutorial. Test first: A/B the pre-filled empty state for a week.

**Cost: "Our infra bill is $40k/month, that's normal at our size."**
Goal: serve current traffic at stated latency. Truth: 2 TB of data, 300 req/s peak. Floor: a few large instances and object storage ≈ $4k. Gap 10×: idle staging copies and over-provisioned managed services. Test first: tag spend by service for one week.

**Personal: "Should I do an MBA to switch into product?"**
Goal: get hired as a PM. Assumption "MBA is the path" is a convention for some companies, a constraint for few. Truth: hiring managers screen on shipped work. Rebuilt: ship a side product, or move internally. Test first: ask five target hiring managers what they screen on.
