---
name: define-goal
description: Help a person or a company find out what they actually want before solving anything, and turn it into a goal they can act on. Uses short guided introspection (why-laddering, what they did vs. what they say, what success looks and feels like, what they'd refuse) to surface the underlying need, including goals the person holds without being aware of them (Adler's teleology), then writes it as a SMART goal with success measures, constraints, non-goals and the tensions found. Works for personal, career and company goals. Use this whenever the user is unsure what they want, says "I don't know what I want", "help me set a goal", "what should I aim for", "define success", "OKRs", "SMART goal", "is this really my goal", has a vague aim ("grow", "be healthier", "scale", "make it better"), or is about to choose between solutions without saying what they're for. Use it even when they only ask to make an existing goal SMART.
---

# Define goal

Most bad decisions start from a goal nobody examined. People state a means as a goal ("use Kubernetes", "get promoted"), copy someone else's goal, or chase one that serves a purpose they haven't noticed. Alfred Adler's point: behavior is aimed at goals, often outside awareness. Find the purpose first, then make it measurable.

Two failures. **Taking the first answer**: the stated goal is usually a means one or two levels down. **Therapy theater**: twenty probing questions when the user wanted a crisp goal. Introspection is unreliable on its own (Nisbett & Wilson, 1977), so check what they say against what they do.

## 1. Who and what

- Whose goal: a person, a team or a company. For a company, the goal is the owners' or leaders' goal; say whose.
- The stated goal in their words, and what prompted it now.
- Read what's already known (conversation, memory, CLAUDE.md, company docs) before asking anything.

## 2. Introspect, briefly

Ask in rounds of two or three questions, three rounds at most. Offer your current reading each round so they correct it rather than invent from scratch.

| Probe | Question | Reveals |
|---|---|---|
| Why-ladder | "If you had that, what would it give you?" Repeat until the answer is an end in itself | Means vs. end |
| Revealed vs. stated | "What have you actually spent time and money on lately?" For a company: where budget and headcount go | Unconscious or real priorities |
| Picture of success | "A year from now it worked: what's different, what do you see?" | Measures, timeframe |
| Refusals | "What would you refuse to trade for it?" | Constraints, values |
| Purpose check | "Who is this goal for? Would you still want it if nobody knew?" | Borrowed or status goals |

When stated and revealed priorities differ, name the gap without judging ("you say growth, but the last six months went to polish"). Either can be the real goal; the user decides which.

## 3. Write the goal

Make it SMART (Doran, 1981): **Specific, Measurable, Achievable, Relevant, Time-bound.** Specific, hard goals beat "do your best" (Locke & Latham), but only for the right goal.

```
Underlying need: <the end the ladder reached, one line>
Goal: <SMART statement>
Success measures: <1-3 numbers or observable signs, with today's baseline if known>
Constraints: <what can't be traded: time, money, health, values, existing commitments>
Non-goals: <what this is explicitly not about>
Tensions: <stated vs. revealed gaps, conflicting goals, and which one the user chose>
Review: <when to check progress>
```

Keep it to one goal, two at most. Several goals that pull against each other get a priority order, not equal weight.

## Boundaries

- This is reflection, not therapy. If the conversation touches distress, grief or mental health, acknowledge it plainly and suggest a professional; don't probe further.
- The user owns the goal. Offer readings, never assign a purpose.

## Next

To start acting on it today, run `build-agency`. To see what ways exist to reach the goal, run `discover-solutions`; to pick among them for this person or company, `choose-solution`. If the goal rests on an assumption worth questioning, `think-first-principles`. If you're not sure what to run, use `pick-skill`.
