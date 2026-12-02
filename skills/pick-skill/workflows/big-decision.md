# Big decision

Gets a decision right when everyone treats the answer as obvious: reason from what's actually true, then check the facts the answer rests on.

## When to use it

Architecture, tooling, pricing, hiring, process: any choice that's expensive to reverse. The example is choosing a hosting setup; it works the same for non-code decisions.

## Steps

### 1. Reason from first principles

With [think-first-principles](../../think-first-principles/).

```
/think-first-principles we're 4 people and about to move to kubernetes because that's what serious startups do, sanity check?
```

What you get: the real goal, assumptions sorted into law, constraint or convention, a theoretical best with numbers, rebuilt options and a recommendation with a cheap test.

### 2. Check the load-bearing facts

With [find-evidence](../../find-evidence/). Pick the two or three facts the recommendation depends on (prices, limits, versions, rules) and check them at the source.

```
/find-evidence check current pricing and limits for the two hosting options you recommended
```

What you get: each fact confirmed or corrected, with a source and a date.

### 3. Revisit

If a checked fact moved, rerun the recommendation with the corrected numbers. Otherwise run the cheap test from step 1.
