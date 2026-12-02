---
name: infer-writing-style
description: Build the complete fingerprint of a writer's style (the user's own or someone else's) from samples of their writing, in any major language (English, French, Spanish, German, Italian, Portuguese, Dutch, Polish, Russian, Turkish, Arabic, Hindi, Chinese, Japanese, Korean). Measures what can be counted (sentence rhythm, function words, punctuation, pronouns, hedges, openers, formatting, signature phrases), interprets the rest with stylistics (word choice, grammar, figures, cohesion, tone, structure, what they never do) with quoted evidence, keeps registers and languages apart, writes testable do/don't rules and a short voice block, then validates by writing a test passage and re-measuring it. Saves the result under $XDG_DATA_HOME/writing-styles so it can be reused later without re-running the analysis. Use this whenever the user says "learn my writing style", "write like me", "write in my voice", "analyze my style", "how does X write", "style guide from my emails/posts", "voice and tone", "make it sound like me", "ghostwrite", "stylometry", or wants text drafted in a saved style. Use it even when they only paste a few samples and ask to match them.
---

# Infer writing style

A style is what a writer does consistently and differently from others in the same situation. Counts find the habits nobody notices (function words, punctuation, rhythm); reading finds what counts miss (stance, humor, how arguments are built). Use both, and back every claim with a number or a quote.

Two failures. **Averaging**: one blurred profile from emails, essays and tweets, or from two languages; register and language change style more than authorship does, so keep them apart. **Adjective soup**: "witty, concise, warm" is not a fingerprint; "opens with the conclusion, 60% of sentences under 12 words, never uses semicolons" is.

## 0. Reuse first

Run `python3 <skill-dir>/scripts/style.py list`. If the writer and register exist, load `fingerprint.md` from `style.py path <writer> --register <register>` and use it; re-run the analysis only if the user asks or brings new samples.

## 1. Gather samples

- Whose writing, and on what basis: their own, given with consent, or published work. See Boundaries.
- Group samples by **register** (email, essay, social, docs, chat) and **language**. One fingerprint per writer × register × language.
- Size per group: 5,000+ words (7,500+ characters in Chinese or Japanese) for high confidence, 2,000 minimum; below that, say the fingerprint is low confidence. Only text the writer wrote alone: strip quotes, replies, signatures, boilerplate, code.

## 2. Measure

```
python3 <skill-dir>/scripts/style.py measure <files or dirs> [--lang <code>]
```

The language is detected per file; mixed languages trigger a warning, so split them. Metrics are comparable within a language, not across: see `references/dimensions.md` for what each means and the per-language caveats.

## 3. Interpret

Read the samples against `references/dimensions.md`: lexis, grammar, figures, cohesion, tone, stance, structure, and what they **never** do. Every finding gets a quote or a number. Note what varies (by register, audience, mood) instead of averaging it away.

## 4. Write the fingerprint

```
# <Writer> · <register> · <language>
Summary: <5 lines a stranger could imitate from>
Measured: <table of the 8-10 most distinctive metrics, with values>
Dimensions: <each dimension, finding, quoted evidence>
Rules: <8-15 testable do/don't rules, most distinctive first>
Voice: <≤200 words written in their voice, describing how they write>
Exemplars: <3-5 short representative excerpts>
Varies: <how it shifts across registers or audiences>
Confidence: <words measured, registers covered, what's missing>
```

## 5. Validate

Write a ~300-word passage on a topic the samples don't cover, following the fingerprint. Then:

```
python3 <skill-dir>/scripts/style.py compare <metrics.json or writer/register> <test passage>
```

Function-word similarity above 0.9 and few metrics off means the rules hold. Fix the rules behind each metric that's off, rewrite, compare again (two rounds at most). Offer a blind test: the user picks the real paragraph between theirs and yours.

## 6. Save

Show the fingerprint, then save it where the user agrees (default):

```
python3 <skill-dir>/scripts/style.py save "<writer>" <samples> --register <register> --fingerprint fingerprint.md --consent self|given|public-work
```

This stores `metrics.json`, `fingerprint.md` and `meta.json` (source hashes, consent, date) in `$XDG_DATA_HOME/writing-styles/<writer>/<register>/` (default `~/.local/share/`). Samples are copied only with `--keep-samples`. Tell the user the path: any agent or skill can read `fingerprint.md` to write in that voice later.

## Writing with a saved style

Load `fingerprint.md`, follow its rules, then `compare` the draft against the saved metrics before handing it over. If the draft reads machine-written, a humanizer pass helps; re-check the metrics after it.

## Boundaries

- Analyzing anyone's published style and writing "in the style of" is fine. Writing as a real person to deceive (fake messages, reviews, statements attributed to them, academic work presented as theirs) is not; offer a clearly labeled pastiche instead.
- Private writing of someone else needs their consent; record it with `--consent given`.
- Stylometry attributes probabilistically: never present the comparison as proof of authorship.

## Next

To tighten a draft written in the style, `summarize-content`. To check a fact the writer states, `find-evidence`. If you're not sure what to run, use `pick-skill`.
