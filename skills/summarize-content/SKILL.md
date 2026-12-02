---
name: summarize-content
description: Summarize or condense any content (documents, articles, threads, meetings, transcripts, specs, tickets, user stories, PRs, code changes, search results) into the shortest digest that keeps everything the reader needs and drops what they don't. Infers who the reader is and what they'll do with it instead of asking, keeps only what is new and decision-changing, puts the bottom line first, and lays it out for scanning with short sentences, bullets, numbered steps, tables, diagrams or code examples when the medium supports them. Use this whenever the user asks to summarize, condense, shorten, distill, recap, "TL;DR", "make it shorter", "rewrite this to be readable", "too long", "what's the gist", or to tighten a doc, ticket, epic, user story, message or report, even if they don't say "summary".
---

# Summarize content

A summary is worth what it lets the reader skip. Two ideas drive every decision here.

**Keep the surprise.** In Shannon's terms, a sentence carries information only if the reader couldn't have predicted it. What they already know, can infer, or read two lines above is worth nothing: cut it. A little deliberate redundancy is fine (the bottom line stated once at the top), because readers skim and get interrupted.

**Fit the reader's working memory.** People hold about four chunks at once. Past that, more content gets dropped, however short. So: fewer items, grouped, most important first, each one easy to take in at a glance.

"Important" is not a property of the text. It depends on the reader and what they'll do with it. That's why step 1 matters most.

## 1. Infer the reader and their goal

Work out, without asking:
- **Who reads it**: the user themself, their team, a manager, a client, an agent. Look at who asked, where it's going (Slack, Notion, a PR, an email, the terminal), the language and tone of the request, and what the conversation has already covered.
- **What they'll do with it**: decide, act, review, catch up, or just stay informed.
- **What they already know**: anything the conversation, the project or their role makes obvious doesn't need saying.

Ask only when two plausible readers would need very different summaries and the stakes are real (it goes to a client, it replaces a shared doc). Then ask once, with your guess as the default:

> I'll write this for the engineering team deciding whether to ship. Say if it's for someone else; otherwise I'll go ahead.

Otherwise proceed, and if the guess shaped the result a lot, state it in one line at the end ("Written for: the team, to decide on shipping"). Never ask a list of questions up front.

## 2. Extract, then score

1. List every distinct claim, fact, number, decision, owner, date and open question in the source. Claims, not sentences: one paragraph may hold three claims, three paragraphs may hold one.
2. Score each for this reader:
   - **New** to them? Already known or obvious → drop.
   - **Changes what they do or believe**? Background, history, hedging, examples of a point already made → drop or shrink.
   - **Would the summary be wrong or misleading without it**? Caveats, negations, limits, exceptions → keep, even if small.
3. Merge duplicates. If the source says the same thing three ways, keep the clearest one.

Stop adding items when the next one wouldn't change the reader's understanding or action. Length follows from that, not from a ratio; most summaries land at 5–15% of the source, and a short source may need only one line.

## 3. Order for the reader

Bottom line first: the conclusion, decision or answer, in one or two sentences. Many readers stop there.

Then the supporting points, most important first, not in the source's order. Details and context last, for those who want them. Open questions and what you deliberately left out at the end, briefly.

## 4. Write for scanning

- **One idea per sentence.** Aim for 15–20 words; split anything past ~25. Active voice, concrete subject.
- **Front-load every line** with its key word, number or name; readers scan the left edge.
- **Concrete over abstract**: numbers, names, dates, examples. "3× faster" beats "much faster".
- **One term per concept.** Don't alternate synonyms; the reader wonders if it's a new thing.
- **Line breaks between ideas.** Short paragraphs of one to three sentences.
- **No meta and no filler**: not "This document discusses…", not "It's worth noting that…". Just say it.
- **Keep uncertainty in one word** ("likely", "unconfirmed", "estimated") rather than dropping it or hedging every line.

## 5. Pick the shape that carries the content

Use structure when it shows the content's shape faster than prose, and only what the medium renders:

| Content | Shape |
|---|---|
| Three or more parallel items | Bullet list |
| Steps, a sequence, a ranking | Numbered list |
| Options compared on the same attributes | Table |
| A flow, dependencies, a lifecycle, who talks to whom | Diagram (Mermaid where it renders: GitHub, Notion, many markdown viewers; plain ASCII otherwise) |
| An API, a config, a behavior change in code | A minimal code example, before/after if it's a change |
| A single point | One sentence; no list of one |

Know the medium:
- **Terminal / chat / GitHub / Notion**: full markdown, tables, code blocks; Mermaid on GitHub and Notion.
- **Slack**: bold, lists and code blocks, but no tables or headings; keep it to a few lines.
- **Email or plain text**: short paragraphs and simple dashes; no tables or diagrams.
- **A document being edited in place** (a ticket, a spec, an epic): follow that document's own structure and house format if it has one; summarize within its sections rather than imposing this one.

A default shape when nothing else fits:

```
<bottom line: one or two sentences>

- <key point, most important first>
- <key point>
- <key point>

Open: <what's undecided or uncertain>
```

## 6. Check before handing it over

- Every claim in the summary is in the source. Nothing invented, nothing overstated, no conclusion the source doesn't reach.
- Numbers, names, dates, owners and negations survived exactly. "Not" is the word most often lost.
- Nothing you dropped would change the reader's decision. If unsure, keep it as one short line.
- It reads in one pass: no sentence needs re-reading, no term is undefined for this reader.

When rewriting something in place (a doc, a ticket), keep everything the owner would expect to find, even if short, and don't remove other people's content unless asked.

## Next

If the summary feeds a decision, `think-first-principles` can test it. If a number or claim in the source looks wrong, check it with `find-evidence` before passing it on. If you're not sure what to run, use `pick-skill`.
