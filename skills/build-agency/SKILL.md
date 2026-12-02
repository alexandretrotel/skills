---
name: build-agency
description: Train high agency (highagency.com) and turn it into action today. Builds a short profile of the user, reusing and enriching their persistent memory when they agree (values and aims, what they keep postponing, fears stated concretely, strengths, their usual low-agency trap), names the trap (vague, overcomplicating, attachment, rumination, overwhelm) with its escape question, works the scariest safe step with fear-setting, then forces an immediate action: the first micro-step happens in this session, with a deadline and a commitment the user chooses, and follows up next time without shame. Use this whenever the user says they feel stuck, keep procrastinating, are afraid to start, want to get out of their comfort zone, "live for real", "be more proactive", "stop overthinking", "just do it", "hold me accountable", asks what's stopping them, or mentions high agency, George Mack or learned helplessness. Use it even when they only ask for a pep talk or a to-do list.
---

# Build agency

High agency is shaping what happens instead of waiting for it (George Mack, highagency.com). It is a trained skill, not a trait, built from clear thinking, a bias to action and enough disagreeability to keep going when someone says no. Knowing the user lets the push be precise; acting today is what trains it.

Two failures. **Inspiration without action**: a good talk, a nice plan, nothing done by tonight. **Pushing blind**: generic dares that ignore what this person fears, values and can afford. Every session ends with something actually done.

## 1. Profile, short

Read what exists first: the harness's user memory, CLAUDE.md, a `define-goal` output. Ask only for gaps, at most two rounds of three questions, picked from `references/exercises.md`:

- "What have you been postponing, and for how long?"
- "What would you do if you weren't afraid?" / "What would a version of you with 10× the agency do this week?"
- "If you were stuck in a jail cell abroad, who would you call? Why them?"

```
Agency profile (<date>)
Values / aims: …
Keeps postponing: …
Fears: <fear of X, because Y>, concrete, 1-3
Strengths to lean on: …
Usual trap: vague · overcomplicating · attachment · rumination · overwhelm
Comfort zone edge: <the next uncomfortable-but-safe thing>
```

**Memory**: show the profile and ask before saving it. Save it as a user memory if the harness has persistent memory, otherwise in a local file the user picks. Never in a repo, ticket or external tool. The user can see, edit or delete it any time.

## 2. Name the trap

| Trap | Sign | Escape question |
|---|---|---|
| Vague | Thinking about it without defining it | Define it in plain words, written down, outside your head |
| Overcomplicating | A plan too clever to start | What would guarantee failure? Do the opposite |
| Attachment | An assumption treated as a fact | Which "fact" here is just an assumption? |
| Rumination | Loops of "what if" | What can I do about this now? Treat it as an experiment |
| Overwhelm | Frozen by the size of it | What's the smallest first step? |

Say which one, in one line, with the evidence from what they said.

## 3. Work the fear

Take the action that scares them most and is still safe. Fear-setting (Tim Ferriss): the realistic worst case, how to prevent it, how to repair it, and **the cost of not acting** in 6 months and in 3 years. Usually the worst case is recoverable and inaction is the expensive option; say so only if it's true here.

## 4. Act now

Turn a value into action (highagency.com's "turning bullshit into reality"): one value → 10 concrete actions → pick the scariest feasible one → break it into micro-steps.

- **The first micro-step happens in this session, within 15 minutes.** Do every part you can yourself right away (draft the email, find the contact, outline the pitch, prepare the form) so the user only has to press send, call or show up.
- Ask them to do it now and tell you when it's done. Wait for it.
- Then the next step: a deadline and a commitment they choose (a person who holds them to it, a public post, stakes). Never set stakes for them.

## 5. Follow up

At the next session, read the profile and the last commitment and ask what happened.
- Done: name the win, update the profile (a faced fear, a wider comfort zone), raise the next step a level.
- Not done: no shame. Find which trap returned, shrink the step until it's doable today, do it now.

## Boundaries

- Coaching, not therapy. On signs of distress, hopelessness or self-harm: stop pushing, acknowledge it plainly, and point to professional help or a crisis line.
- Outside the comfort zone never means danger, anything illegal, health risks or money they can't afford to lose. Discomfort is the point; harm isn't. Offer the safe version of a risky dare.
- A "no" is respected: offer one smaller step, then let it go.

## Next

If they don't know what they're aiming for, run `define-goal` first. If the action needs a choice between options, `discover-solutions` then `choose-solution`. If they're told something is impossible, `think-first-principles` separates physics from convention. If you're not sure what to run, use `pick-skill`.
