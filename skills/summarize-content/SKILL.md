---
name: summarize-content
description: Summarize or condense any content (documents, articles, threads, meetings, transcripts, specs, tickets, user stories, PRs, code changes, search results) into the shortest digest that keeps everything the reader needs and drops what they don't. Infers who the reader is and what they'll do with it instead of asking, keeps only what is new and decision-changing, puts the bottom line first, and lays it out for scanning with short sentences, bullets, numbered steps, tables, diagrams or code examples when the medium supports them. Use this whenever the user asks to summarize, condense, shorten, distill, recap, "TL;DR", "make it shorter", "rewrite this to be readable", "too long", "what's the gist", or to tighten a doc, ticket, epic, user story, message or report, even if they don't say "summary".
---

# Summarize content

A summary is worth what it lets the reader skip. Keep only what this reader couldn't predict, infer or rebuild from the code, spec or git; everything else carries zero information for them. People hold about four chunks at once, so fewer items, grouped, most important first.

## 1. Infer the reader, don't ask

From who asked, the destination (Slack, Notion, PR, email, terminal) and the conversation: who reads it, what they'll do (decide, act, review, catch up), what they already know.

Spec, ticket, user story or design doc: the reader is the **reviewer**. Keep the contract: purpose, components, how they connect, inputs and outputs, specs followed, open work. Drop settled decisions, review order, risks and done tasks: the work encodes them. An open decision stays, as an open question.

Ask only when two plausible readers need very different summaries and the stakes are real (a client, a shared doc), once, with your guess as default. If the guess shaped the result, end with "Written for: …".

## 2. Keep, point or drop

List every distinct claim, number, decision, owner, date and open question, then judge each for this reader:

| Verdict | What qualifies | Where |
|---|---|---|
| **Keep** | New to them, found nowhere else, changes what they decide or do. Includes caveats, negations and exceptions without which the summary is wrong. | Main text |
| **Point** | Needed someday but owned by another source (code, schema, PR, parent epic, linked doc) | One link or line naming it, never a copy |
| **Drop** | Known, obvious, re-derivable, background, hedging, settled, finished work, examples of a point already made | Nowhere |

Test: if this line vanished, would the reader act differently? No → point or drop. Each fact gets **one home**, across sections too.

## 3. Write

- **Bottom line first**, in one or two sentences; then supporting points by importance, not source order; then open questions.
- **One idea per sentence**, ~15–20 words. Front-load each line with its key word, number or name. Numbers over adjectives. One term per concept.
- **No meta, no filler** ("This document discusses…"). Uncertainty in one word ("likely", "unconfirmed").
- **Budget: at most 5 items per section, ~25 words each.** Over budget: merge, turn parallel items into a table, then drop the weakest.
- **Shape**: lists for parallel items, numbers for steps, tables for options compared, a `Topic | Choice | Why` table for decisions a reader missed, Mermaid or ASCII for flows, a minimal code example for an API change. Only what the medium renders (Slack: no tables or headings; email: no tables).

## 4. Edited in place (ticket, spec, epic)

Follow the document's own structure and house format; apply the budget per section. **Delete what you drop; never fold it into toggles or appendices** (history is the backup). Report the cuts grouped by reason so the owner can veto, and flag contradictions between sections.

## 5. Check before handing over

- Every claim is in the source; nothing overstated.
- Numbers, names, dates, owners and **negations** survived exactly ("not" is the word most often lost).
- Count: ≤ 5 items per section, ≤ ~25 words per item, each fact once. Redo any section over budget.

## Next

If the summary feeds a decision, `think-first-principles` can test it. If a claim in the source looks wrong, check it with `find-evidence`. To write it in someone's voice, `infer-writing-style`.
