---
name: discover-solutions
description: Map every known way to solve a problem before anyone chooses one. Sweeps the sources that fit the topic (how experts do it, big players and competitors, startups, people who had the problem and what they learned, postmortems, books, scientific papers and reviews), groups what it finds into approach families with who uses them, where they break, maturity and evidence strength, sorts them by evidence and adoption, and lists disagreements, open problems and every source with links and dates. When the user also wants a pick, it ranks the top 3 for their profile (real constraints only, deciding facts verified, weights shown), each with its cheapest first test. Use this whenever the user wants to explore, research, survey or scout a problem space, asks "how do others solve X", "what are the options", "what exists", "who's doing this", "what does the research say", "state of the art", "prior art", "alternatives to X", "competitors", "which should we choose", "what's best for us", "X or Y", or is about to decide something they only know one or two ways to do. Use it even when they ask for just one source type, such as competitors or papers.
---

# Discover solutions

People decide well when they know the options; they rarely know them all. Sweep wide, group what exists, sort it by how proven it is. Recommend only when asked to choose (step 6), and then for this person or company, not in general.

Two failures. **Narrow**: one source type (only vendors, only blogs, only papers) shows one slice of the space and calls it the landscape. **Bloated**: forty links and no structure; the reader still doesn't know what the approaches are. The output is approach families, not a reading list.

## 1. Scope

- The problem in one line, what's in and out of scope.
- **Synonyms**: fields name the same problem differently ("job queue", "task runner", "background worker"; "spaced repetition", "distributed practice"). List them before searching.
- Ask at most one question, only if the scope is ambiguous.

## 2. Pick sources

Choose at least four source types for the topic from `references/sources.md`. Always include:
- **Experts**: how practitioners actually do it (talks, books, standards), not how vendors say to.
- **Players**: big companies, competitors, startups working on it.
- **People who had the problem**: case studies, postmortems, "we moved from X to Y", including those who gave up.
- **Research** when the field has it: reviews and meta-analyses before single studies.

## 3. Sweep, then follow leads

1. **Wide pass**: a few searches per source type, collecting names: approaches, tools, companies, authors, papers.
2. **Deepen on what recurs**: names that show up across source types, comparison posts, citations, "why we left X".
3. **Stop at saturation**: when new searches only return approaches already found. Say where you stopped and what you skipped (paywalls, languages, too new).

Read sources in their cheapest form (`llms.txt`, abstracts, READMEs, raw text) as `find-evidence` does.

## 4. Map approaches

Group findings into **approach families** (a family is a way of solving it, not a product; products are examples). For each:

| Field | Content |
|---|---|
| What | One line |
| Who | Named users and scale ("Shopify, ~10k jobs/s") |
| Works when / breaks when | Conditions, from users, not marketing |
| Maturity | research · early · established · declining |
| Evidence | **A** replicated studies or production at scale · **B** case studies · **C** opinion or vendor claims |

Sort families by evidence, then adoption. Don't sort by fit to the user: that needs their context.

## 5. Write it up

Follow `summarize-content`: bottom line first, one idea per line, tables over prose.

```
## <problem>: landscape (<date>)
<one-line overview: N approach families; the established ones are …; the frontier is …>

| Approach | Who uses it | Works when | Breaks when | Maturity | Evidence |
|---|---|---|---|---|---|

Experts disagree on: <one line each>
Open problems: <what nobody solves well>
Weak signals: <new, little evidence>
Key players and experts: <name: what they're known for>
Sources: grouped by type, each with link and date. Vendor or self-promotional sources marked.
Not covered: <what the sweep couldn't reach>
```

## 6. Choose, only when asked

When the user wants a pick ("which should we use", "X or Y", "top options for us"), rank for them, not in general. Use the map from this conversation or one the user gives; if there is none, map first (steps 1–5, kept short), even for two named options: choosing between the only options the user happens to know is the failure this skill prevents.

1. **Profile**: goal and success measure, hard constraints (budget, deadline, regulation, team, scale), what's already in place, risk tolerance. Take it from the conversation, repo, memory and docs; ask once for what's missing and decisive, with your guess as default.
2. **Filter**: only real constraints (law, physics, money they don't have, a contract) eliminate; "we always use X" doesn't. One-line reason per dropped option.
3. **Verify** the 2–3 facts per finalist that would change the order (price at their volume, a limit, compatibility, licence) with `find-evidence`.
4. **Rank** on 4–6 criteria with weights shown in one line, so the user can change them.

```
Profile: <goal · hard constraints · in place · risk tolerance>   (correct me if wrong)
Weights: <criterion %> · …
1. <option>: why it fits · cost · main risk · wrong if … · first test: <cheapest experiment, pass/fail>
2. …
3. …
Dropped: <option> (violates <real constraint>)
Unverified: <facts that would change the order>
```

#1 is the recommendation; the decision stays with the user.

## Honesty

- Every claim links to its source; every source has a date. Old evidence in a fast field is marked.
- Mark vendor content, sponsored comparisons and self-reported numbers.
- Watch for survivorship bias: success stories outnumber quiet failures. Look for the failures explicitly.
- Unverified claims say so. Don't fill gaps from memory.

## Next

If the goal itself is unclear, ask why until you reach an end in itself (`think-first-principles`, step 1). To check a claim the map relies on, `find-evidence`. If every approach looks wrong, `think-first-principles`.
