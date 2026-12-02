# Dimensions

What to look for, and why it identifies a writer. Measured = `style.py measure` counts it; read = judge it from the samples, with quotes.

## Measured

| Metric | Why it matters |
|---|---|
| Function words per 1k | The strongest authorship signal (Mosteller & Wallace 1964; Burrows's Delta 2002): used unconsciously, stable across topics. `compare` uses their cosine similarity |
| Sentence length mean, sd, p10/p90, share short/long | Rhythm; sd and the tails matter more than the mean |
| Paragraph sentences, single-sentence share | Visual pacing |
| Punctuation per 1k | Habits like dashes, semicolons, parentheses, ellipses, guillemets or `「」` are distinctive and easy to copy wrong |
| Pronouns per 1k | Involvement (I/you) vs. distance (it/they); Biber's involved ↔ informational dimension |
| Hedges, boosters per 1k | Stance: cautious vs. assertive |
| Questions, exclamations share | Dialogue with the reader, energy |
| Conjunction openers, top openers | "And", "But", "So" at sentence start; recurring first words |
| Apostrophes per 1k | Contractions in English, elisions in French or Italian: informality |
| Vocabulary MATTR | Lexical variety, length-independent (window 500) |
| Readability | Language-specific formula (Flesch, Kandel-Moles, Fernández Huerta, Amstad, Flesch-Vacca, Martins, Douma, Oborneva); none for languages without a standard syllable-based formula |
| Markdown per 1k | Bullets, headings, bold, links, emoji, hashtags, @mentions. Short lines count as sentences, so posts and chat measure line by line |
| Signature phrases | Repeated 3-5-grams: catchphrases, but also topic words, so filter by hand |

## Read (Leech & Short's checklist, plus tone and structure)

- **Lexis**: plain vs. latinate, jargon, slang, concrete vs. abstract, favorite words, words they avoid, register mixing.
- **Grammar**: sentence types (fragments, questions, imperatives), clause chaining vs. subordination, active vs. passive, nominalization, where the main verb comes.
- **Figures**: metaphor, irony, understatement, repetition, lists of three, wordplay, rhetorical questions.
- **Cohesion**: how paragraphs connect (explicit connectors, repetition, abrupt cuts), how they refer back.
- **Tone** (NN/g's four dimensions): funny ↔ serious, formal ↔ casual, respectful ↔ irreverent, enthusiastic ↔ matter-of-fact.
- **Stance and persuasion**: how sure they sound, how they handle disagreement, use of evidence vs. anecdote.
- **Structure**: openings (conclusion first? hook? context?), closings (call to action, question, nothing), argument shape, examples (how many, from where), headings.
- **Never does**: the absences are as identifying as the habits (no exclamation marks, never addresses the reader, no emoji).

## Languages

- Compare a writer only with themselves in the same language. A bilingual writer gets one fingerprint per language; their cross-language habits (punctuation, structure, tone) go in "Varies".
- Chinese and Japanese are measured in characters, not words; sentence-length thresholds and confidence sizes scale accordingly. Function words there are particles and are counted as substrings, so treat them as approximate.
- Pro-drop languages (Spanish, Italian, Portuguese, Polish, Japanese, Korean, Arabic, Chinese in part) omit subject pronouns: low pronoun rates are normal, and only explicit pronouns are counted.
- Korean, Turkish and Arabic attach particles and pronouns to words; word-level counts miss them. Lean more on reading and on punctuation and rhythm.
- Hedge and booster lists are short per language: read the samples for the writer's own hedges and add them to the rules.
- Punctuation conventions differ (French spaces before `;:!?`, Spanish `¿¡`, German `„“`, CJK full-width marks). A writer's deviation from the convention is the signal, not the convention itself.

## Sample size

Under ~500 words attribution mostly fails; 2,000 gives a usable signal; 5,000+ is reliable (Eder 2015). Register shifts style more than authorship does (Biber), so mixing registers reduces accuracy more than having less text.
