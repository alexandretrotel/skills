---
name: summarize-content
description: Summarize or condense any content (documents, threads, meetings, transcripts, specs, tickets, PRs, code changes, search results) for its reader. Use this whenever the user asks to summarize, condense, shorten, distill, recap, "TL;DR", "make it shorter", "too long", "what's the gist", or to tighten a doc, ticket, spec, message or report, even if they don't say "summary".
---

# Summarize content

Keep only what this reader couldn't predict, infer or rebuild from the code, spec or git.

## Never

- Never ask who the reader is. Infer it from who asked, the destination and the conversation. Ask once only when two readers need very different summaries and the stakes are real, with your guess as default.
- Never copy what another source owns (code, schema, PR, linked doc). Point to it in one line.
- Never keep settled decisions, done work, review order or risks in a spec or ticket summary. The work encodes them. An open decision stays, as an open question.
- Never state a fact twice, even across sections.
- Never fold cuts into toggles or appendices. Delete them; history is the backup. When editing in place, list the cuts grouped by reason so the owner can veto.
- Never write meta or filler ("This document discusses…").
- Never exceed 5 items per section or about 25 words per item. Over budget: merge, turn parallel items into a table, then drop the weakest.
- Never use what the medium doesn't render (Slack: no tables or headings; email: no tables).

## Check

- Numbers, names, dates, owners and negations survived exactly. "Not" is the word most often lost.
- Nothing is overstated or missing from the source.
