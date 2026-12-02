---
name: summarize-content
description: Summarize or condense any content (documents, articles, threads, meetings, transcripts, specs, tickets, user stories, PRs, code changes, search results) into the shortest digest that keeps everything the reader needs and drops what they don't. Infers who the reader is and what they'll do with it instead of asking, keeps only what is new and decision-changing, puts the bottom line first, and lays it out for scanning with short sentences, bullets, numbered steps, tables, diagrams or code examples when the medium supports them. Use this whenever the user asks to summarize, condense, shorten, distill, recap, "TL;DR", "make it shorter", "rewrite this to be readable", "too long", "what's the gist", or to tighten a doc, ticket, epic, user story, message or report, even if they don't say "summary".
---

# Summarize content

A summary is worth what it lets the reader skip.

- **Keep the surprise.** In Shannon's terms a sentence carries information only if the reader couldn't predict it or re-derive it. What they know, can infer, read two lines above, or can rebuild from the code, the spec or git (themselves or with an agent) carries zero bits for them. One deliberate redundancy is fine: the bottom line once at the top, since readers skim.
- **Compress, don't hide.** A summary is a lossy code: the fewest bits that let the reader decide as well as with the source. A toggle or appendix stores redundancy instead of removing it: the reader still pays for it, and the copy drifts. Deciding what matters is the job; hiding skips it.
- **Fit working memory.** People hold about four chunks at once; past that, content gets dropped however short. Fewer items, grouped, most important first.

"Important" depends on the reader and what they'll do, so step 1 matters most.

## 1. Infer the reader and their goal

Work out, without asking:
- **Who reads it** (the user, their team, a manager, a client, an agent): from who asked, the destination (Slack, Notion, PR, email, terminal), the tone, and what the conversation covered.
- **What they'll do**: decide, act, review, catch up, or stay informed.
- **What they already know**: what the conversation, project or role makes obvious goes unsaid.

Spec, ticket, user story or design doc: the default reader is the **reviewer**. Keep the contract: what it's for, the components, how they connect, inputs and outputs, the specs it follows, and the open work. Settled decisions, review order, risks and done tasks are results: the code or the shipped work encodes them and the reader can re-derive them, so drop them. A decision still open is an open question; keep it as one.

Ask only when two plausible readers need very different summaries and the stakes are real (it goes to a client, it replaces a shared doc). Then ask once, your guess as the default:

> I'll write this for the engineering team deciding whether to ship. Say if it's for someone else; otherwise I'll go ahead.

Otherwise proceed; if the guess shaped the result a lot, end with one line ("Written for: the team, to decide on shipping"). Never ask a list of questions up front.

## 2. Extract, then score

1. List every distinct claim, fact, number, decision, owner, date and open question. Claims, not sentences: one paragraph may hold three; three paragraphs may hold one.
2. Give each a verdict for this reader:

   | Verdict | What qualifies | Where it goes |
   |---|---|---|
   | **Keep** | New to them, found nowhere else, and changes what they decide, do or believe. Includes caveats, negations, limits and exceptions, even small, without which the summary would be wrong. | Main text, short |
   | **Point** | True and needed someday, but another source owns it: code, schema, tests, a cited spec, the PR, git history, a parent epic or linked doc. | One link or one line naming that source; never a copy (context repeating the epic becomes one line linking it) |
   | **Drop** | Known, obvious, re-derivable from the result, background, history, hedging, settled decisions, finished work (delete it, don't tick it), or an example of a point already made. | Nowhere |

   Test each item: if this line vanished, would the reader decide or act differently? No → point or drop. "Keep it as one short line" is not a safe default: twenty short lines read as badly as twenty long ones.
3. Merge duplicates, **across sections too**. Every fact gets one home: a rule repeated in goal, acceptance criteria, decisions, TODO and risks is stated once where the reader looks; cut the rest.

Stop when the next item wouldn't change the reader's understanding or action. Length follows from that, not a ratio; most summaries land at 5–15% of the source, and a short source may need one line.

## 3. Order for the reader

1. Bottom line: conclusion, decision or answer in one or two sentences. Many readers stop there.
2. Supporting points, most important first, not in source order.
3. Details and context.
4. Briefly: open questions and what you deliberately left out.

## 4. Write for scanning

- **One idea per sentence**, 15–20 words; split past ~25. Active voice, concrete subject.
- **Front-load every line** with its key word, number or name; readers scan the left edge.
- **Concrete over abstract**: numbers, names, dates, examples. "3× faster", not "much faster".
- **One term per concept**; synonyms read as new things.
- **Paragraphs of one to three sentences**, line breaks between ideas.
- **No meta, no filler**: not "This document discusses…", not "It's worth noting that…".
- **Uncertainty in one word** ("likely", "unconfirmed", "estimated"); don't drop it or hedge every line.
- **Budget per section: at most 5 items, each at most ~25 words.** Over budget, in order: merge items sharing a subject, turn parallel items into a table, then drop or point the weakest (step 2). A bullet needing two sentences of explanation is usually a table row or a detail to drop.

## 5. Pick the shape

Use structure only when it shows the content's shape faster than prose, and only what the medium renders.

| Content | Shape |
|---|---|
| Three or more parallel items | Bullet list |
| Steps, a sequence, a ranking | Numbered list |
| Options compared on the same attributes | Table |
| Decisions made in a thread or meeting the reader missed | Table: `Topic \| Choice \| Why`, one row each (not for a spec: there they're settled and dropped) |
| A flow, dependencies, a lifecycle, who talks to whom | Diagram (Mermaid where it renders: GitHub, Notion, many markdown viewers; plain ASCII otherwise) |
| An API, a config, a behavior change in code | Minimal code example, before/after if it's a change |
| A single point | One sentence; no list of one |

| Medium | What renders |
|---|---|
| Terminal, chat, GitHub, Notion | Full markdown, tables, code blocks; Mermaid on GitHub and Notion |
| Slack | Bold, lists, code blocks; no tables or headings. A few lines. |
| Email, plain text | Short paragraphs, simple dashes; no tables or diagrams |

**Document edited in place** (ticket, spec, epic): follow its own structure and house format if it has one; summarize within its sections instead of imposing this shape. Each section still gets the step 4 budget. Delete what you drop, don't fold it into toggles: page history or git is the backup. Report the cuts grouped by reason ("restates the schema", "done work") so the owner can veto, and flag contradictions between sections.

Default shape when nothing else fits:

```
<bottom line: one or two sentences>

- <key point, most important first>
- <key point>
- <key point>

Open: <what's undecided or uncertain>
```

## 6. Check before handing it over

- Every claim is in the source: nothing invented or overstated, no conclusion the source doesn't reach.
- Numbers, names, dates, owners and negations survived exactly. "Not" is the word most often lost.
- Nothing dropped would change the reader's decision, and nothing is hidden in a toggle or appendix instead of decided.
- **Count**: items per section ≤ 5, words per item ≤ ~25, each fact stated once. Redo any section over budget.
- It reads in one pass: no sentence needs re-reading, no term is undefined for this reader.

## Next

If the summary feeds a decision, `think-first-principles` can test it. If a number or claim in the source looks wrong, check it with `find-evidence` before passing it on. To write it in someone's voice, `infer-writing-style`. If you're not sure what to run, use `pick-skill`.
