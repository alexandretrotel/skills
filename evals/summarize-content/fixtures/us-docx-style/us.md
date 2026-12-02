# Extract the workspace style from the .docx OOXML spec

**Epic:** Word export · **Type:** Backend · **Status:** Ready for review · **Ships with:** US "Export the mémoire to Word"

## Why

Today every workspace exports its documents with the same generic Word template. Customers upload their own house template (a .docx with their fonts, heading styles, numbering and margins) during onboarding, but we only store the file; nothing reads it. The result is that every exported document has to be restyled by hand before it can be sent, which takes our customers between 30 minutes and two hours per document according to the interviews we ran for the epic.

The goal of this US is to read the uploaded .docx, extract the style information that matters for our export (fonts, sizes, colors, spacing, heading levels, numbering, page setup, page breaks), and store it as a validated `WorkspaceStyle` object. The Word export US then uses this object to generate documents that look like the customer's own. This US does not generate anything; it only extracts and stores.

We chose to read the OOXML directly instead of converting the file through LibreOffice or a third-party API because conversion loses exactly the information we need (style inheritance, numbering definitions, theme fonts) and because we do not want customer documents to leave our infrastructure. The .docx format is a zip of XML parts described by the ECMA-376 spec, so the information is all there; the work is in resolving it correctly.

Some information cannot be read from the styles alone. Many customer templates type heading numbers by hand ("1.2 Methodology") instead of using Word numbering, and some put page breaks before headings manually. For those cases we use an LLM to infer the intent from the body of the document, but LLM values are checked by code before they are stored, and they are marked as inferred so that a later re-extraction or a manual edit can tell them apart from values read from the spec.

## Acceptance criteria

1. Given a valid .docx uploaded as a workspace template, when extraction runs, then a `WorkspaceStyle` is stored for the workspace and validates against the Zod schema.
2. The extracted style includes the default paragraph font family, size and color, read from `styles.xml` doc defaults and the `Normal` style, with theme fonts resolved through `theme1.xml`.
3. The extracted style includes heading levels 1 to 6 with font, size, bold, italic, color, spacing before and after, and keep-with-next.
4. Toggle properties (bold, italic, caps, small caps, strike) are resolved with the XOR rule across the style chain, so a heading based on a bold style that sets bold again ends up not bold.
5. All sizes are stored in points and all spacing and indents in points, converted from twips and half-points; no raw OOXML unit is stored.
6. Heading numbering defined with Word numbering (`numPr`) is extracted with its format (decimal, upper letter, roman), its level text (for example `%1.%2`) and its indents.
7. When headings in the body carry typed numbers ("1.", "1.2", "A.") and no Word numbering, extraction infers a numbering definition and stores it as real numbering, marked `inferred: true`.
8. Page breaks before headings are extracted per heading level, whether they come from `pageBreakBefore` in the style or from manual breaks in the body; inferred ones are marked `inferred: true`.
9. If the template does not define a style we need (for example `Heading 4`), the value falls back to Word's default style for that name, marked `source: "word-default"`.
10. Page setup (size, orientation, margins, header and footer distance) is extracted from the last `sectPr` of the body.
11. Every value produced by the LLM is checked by code (allowed values, ranges, consistency with the body) before it is stored; a value that fails the check is dropped and a warning is recorded.
12. External references (linked templates, `attachedTemplate`, remote images, linked styles from another file) are not followed; each one becomes a warning in the extraction result.
13. Re-extracting the same file can only change inferred fields; values read from the spec are identical between two runs on the same file.
14. An encrypted or password-protected file fails with a clear message ("This file is password-protected. Remove the password in Word and upload it again.") and no partial style is stored.
15. A file that is not a valid .docx (corrupted zip, missing `word/document.xml`, .doc renamed to .docx) fails with a clear message and no partial style is stored.
16. Extraction of a 50-page template completes in under 10 seconds at p95, LLM call included.
17. The extraction result is visible to CS in the admin panel: the stored style, its warnings, and which fields are inferred or Word defaults.

## Tech design

### Approach

Extraction is a pure function from the .docx bytes to a `WorkspaceStyle` plus a list of warnings, wrapped in a job that stores the result. It runs in four stages: unzip and parse the parts, resolve styles into effective values, read the body to collect what styles do not say, and ask the LLM only for what remains ambiguous. Each stage is deterministic except the LLM stage, and the LLM stage can only fill fields that are marked as inferable in the schema.

The job is triggered when a workspace admin uploads or replaces a template. It reads the file from object storage, computes its SHA-256, and compares it with the hash stored on the current `WorkspaceStyle`, if any. When the hash is the same, the job keeps every `spec` and `word-default` value as it is and only refreshes `inferred` values; when the hash differs, it replaces the whole style. Failures (encrypted file, invalid file, schema validation error) are stored on the upload record with the user-facing message, and the previous style, if any, stays active. The job has a 30-second hard timeout and is retried once on infrastructure errors only, never on validation errors.

We parse with `fast-xml-parser` in preserve-order mode, because element order matters in OOXML (run properties, numbering levels). We do not use `docx` or `mammoth`: the first writes documents and the second flattens styles into HTML, which is exactly the information loss we are trying to avoid.

### Specs

The relevant parts of ECMA-376 (5th edition, Part 1) are:

- §17.7 Styles: style definitions, `basedOn` chains, doc defaults, latent styles.
- §17.7.3 Toggle properties: the XOR rule for bold, italic, caps, small caps, strike, double strike, emboss, imprint, outline, shadow, vanish.
- §17.9 Numbering: abstract numbering, numbering instances, level overrides.
- §17.6 Sections: page size, margins, orientation.
- §20.1.4 Theme fonts: major and minor fonts per script.
- §17.18 Simple types: units (twips for spacing and indents, half-points for font sizes, eighths of a point for borders).

### Layers

| Layer | Source | What it gives | Priority |
|---|---|---|---|
| Word defaults | Built-in table in our code | Values Word uses when a style is missing | 1 (lowest) |
| Doc defaults | `styles.xml` `w:docDefaults` | Base paragraph and run properties | 2 |
| Theme | `theme/theme1.xml` | Major and minor fonts, theme colors | resolves references in 2–5 |
| Style chain | `styles.xml` `w:style` with `basedOn` | Per-style properties, resolved root to leaf | 3 |
| Numbering | `numbering.xml` | Number format, level text, indents | 4 |
| Body | `document.xml` | Direct formatting, manual breaks, typed numbers, section properties | 5 (highest, only for fields the body can set) |

### Reading the body

The body is read once, paragraph by paragraph. For each paragraph we record its style id, its direct paragraph properties, whether it starts with a typed number (regex on the first run's text, before any tab), whether it is preceded by a manual page break (`w:br w:type="page"` in the previous paragraph or a `pageBreakBefore` in direct formatting), and whether it carries `numPr`. We ignore tables, text boxes, headers and footers for this US. We stop after 2,000 paragraphs; templates are rarely longer and the signal is in the first headings.

Heading levels are taken from the paragraph's resolved style, following `basedOn` until we reach a built-in heading style or an `outlineLvl` property, so a custom style like `Titre Client 1` based on `Heading 1` counts as level 1. Paragraphs with an `outlineLvl` but no heading style are counted too, since some templates define headings that way. Empty paragraphs are skipped, except that a manual break inside an empty paragraph still counts as a break before the next non-empty one, which is how most people insert page breaks by hand.

From these records we compute, per heading level: how many headings use Word numbering, how many have typed numbers and with which pattern, and how many are preceded by a page break. These statistics feed both the deterministic rules and the LLM prompt.

### Resolver

```mermaid
flowchart TD
  A[.docx bytes] --> B{Encrypted or invalid?}
  B -- yes --> X[Fail with clear message]
  B -- no --> C[Parse parts: styles, numbering, theme, document]
  C --> D[Resolve style chains with XOR toggles]
  D --> E[Apply theme fonts and colors]
  E --> F[Attach numbering to heading styles]
  F --> G[Read body: typed numbers, breaks, sectPr]
  G --> H{Ambiguous fields left?}
  H -- no --> K[Fill missing styles with fallbacks]
  H -- yes --> I[LLM infers numbering and breaks]
  I --> J[Validate inferred values]
  J --> K
  K --> L[Validate with Zod and store]
```

## Decisions

- **Toggle properties use the XOR rule.** For bold, italic, caps, small caps and strike, ECMA-376 says that a toggle property set in a style flips the value inherited from its `basedOn` parent instead of overriding it. We implement the XOR across the style chain exactly as §17.7.3 describes, and direct formatting in a run is an override, not a toggle. Getting this wrong makes headings in templates built on bold base styles come out non-bold, which was the most visible bug in the prototype.

- **Units are converted once, at parse time.** OOXML stores spacing and indents in twips (1/20 of a point) and font sizes in half-points. We convert everything to points as soon as a value is read, with a single `toPoints(value, unit)` helper, and the schema only accepts points. This keeps the export US from having to know about OOXML units and removes a whole class of off-by-twenty bugs.

- **Namespaces are matched by URI, not by prefix.** Most files use `w:` for the main namespace, but files saved by some tools (Google Docs export, older LibreOffice versions) use other prefixes. We resolve prefixes from the root element declarations and compare namespace URIs, including the strict OOXML URIs, so a file with `ns0:p` instead of `w:p` reads the same way.

- **Indents come from numbering when a heading is numbered.** When a heading style has `numPr`, its left and hanging indents come from the numbering level, not from the style, unless the style sets them explicitly after the numbering reference. This matches what Word displays. We store the effective indent on the heading level so the export does not have to recompute the precedence between numbering and style indents.

- **Typed heading numbers become real numbering.** If headings carry typed numbers ("1.2 Scope") and no `numPr`, we infer a numbering definition (format and level text per level) and store it as real Word numbering, marked inferred. The export then generates proper numbered headings instead of copying typed text, which would break as soon as the user adds a section. Typed numbers are stripped from the heading text in the exported documents, not in the template.

- **Page breaks are stored per heading level.** Customers often want every level 1 heading on a new page and nothing else. We store a boolean `pageBreakBefore` per heading level, from the style when it is set there, otherwise from the body when at least 80% of headings of that level are preceded by a manual break. Between 20% and 80% the field is ambiguous and goes to the LLM.

- **Missing styles fall back to Word default styles.** Templates rarely define every heading level. When a style we need is absent, we use the values Word itself would use for that built-in style (for example `Heading 3`: Calibri Light 12 pt, color 1F3763), from a table generated once from a blank Word document and checked into the repo. Each fallback is marked `source: "word-default"` so CS can see which values the customer never set.

- **Latent styles are not treated as defined.** `w:latentStyles` lists built-in styles with their UI visibility, not their formatting. A heading that appears only in latent styles is considered missing and gets the Word default. Reading latent styles as definitions was a source of empty heading styles in the prototype.

- **External references become warnings.** We never fetch anything referenced by the file: attached templates, linked styles, remote images, `INCLUDETEXT` fields. Each reference becomes a warning with its target, so CS can tell the customer that part of their template lives in another file. Following references would mean network calls from the extraction job and a data exfiltration risk from a user-uploaded file.

- **The LLM only sees statistics and heading text.** We send the per-level statistics and the text of the first 40 headings, never the full body, and we ask for a JSON answer matching a narrow schema (numbering format per level, page break per level). This keeps the prompt under 3,000 tokens, avoids sending customer content we do not need, and makes the answer checkable.

- **LLM values are checked by code.** An LLM answer is accepted only if it parses against the schema, if the numbering format it proposes matches the typed numbers actually found in the body for at least 80% of headings at that level, and if a page break it proposes is consistent with the observed ratio. Anything else is dropped with a warning and the field keeps its deterministic value or Word default.

- **Inferred fields are the only ones that can change on re-extraction.** Every field carries a `source`: `spec`, `word-default` or `inferred`. Re-extracting the same file must give identical `spec` and `word-default` values; only `inferred` values may differ, because the LLM is not deterministic. We test this by extracting each fixture twice and diffing.

- **Encrypted files fail early with a clear message.** A password-protected .docx is not a zip but an OLE compound file with an `EncryptionInfo` stream. We detect the OLE signature before unzipping and fail with a message telling the user to remove the password in Word. We do not try to decrypt, and we store nothing.

- **Section properties come from the last section only.** A template may have several sections (cover page, body). We read page setup from the final `sectPr`, which governs the main body in practice, and record a warning when earlier sections differ in size or orientation. Multi-section export is out of scope for the Word export US.

- **This US ships with the Word export US.** The extracted style is useless without the export that consumes it, and the schema will change during the export work. We keep both US behind the same feature flag and release them together; this US is not deployed alone, even if it is merged first.

## Schema

```ts
import { z } from "zod";

const Source = z.enum(["spec", "word-default", "inferred"]);

const Sourced = <T extends z.ZodTypeAny>(value: T) =>
  z.object({ value, source: Source });

const RunStyle = z.object({
  fontFamily: Sourced(z.string().min(1)),
  fontSizePt: Sourced(z.number().min(4).max(96)),
  color: Sourced(z.string().regex(/^[0-9A-F]{6}$/)),
  bold: Sourced(z.boolean()),
  italic: Sourced(z.boolean()),
  caps: Sourced(z.boolean()),
});

const ParagraphStyle = z.object({
  spaceBeforePt: Sourced(z.number().min(0).max(200)),
  spaceAfterPt: Sourced(z.number().min(0).max(200)),
  lineSpacing: Sourced(z.number().min(0.5).max(5)),
  indentLeftPt: Sourced(z.number().min(-200).max(400)),
  indentHangingPt: Sourced(z.number().min(0).max(400)),
  keepWithNext: Sourced(z.boolean()),
});

const NumberingLevel = z.object({
  format: z.enum(["decimal", "upperLetter", "lowerLetter", "upperRoman", "lowerRoman", "none"]),
  levelText: z.string().max(40),
  source: Source,
});

const HeadingLevel = z.object({
  level: z.number().int().min(1).max(6),
  run: RunStyle,
  paragraph: ParagraphStyle,
  numbering: NumberingLevel.nullable(),
  pageBreakBefore: Sourced(z.boolean()),
});

export const WorkspaceStyle = z.object({
  version: z.literal(1),
  extractedAt: z.string().datetime(),
  fileSha256: z.string().length(64),
  body: z.object({ run: RunStyle, paragraph: ParagraphStyle }),
  headings: z.array(HeadingLevel).length(6),
  page: z.object({
    widthPt: z.number().positive(),
    heightPt: z.number().positive(),
    orientation: z.enum(["portrait", "landscape"]),
    marginsPt: z.object({ top: z.number(), right: z.number(), bottom: z.number(), left: z.number() }),
  }),
  warnings: z.array(z.object({ code: z.string(), message: z.string(), target: z.string().optional() })),
});
```

## TODO

1. Add `fast-xml-parser` and configure preserve-order parsing.
2. Detect OLE compound files (encrypted) before unzipping and fail with the clear message.
3. Detect invalid zips and missing `word/document.xml`; fail with the clear message.
4. Build the namespace resolver that maps prefixes to URIs, including strict OOXML.
5. Write `toPoints` for twips, half-points and eighths of a point.
6. Parse `styles.xml`: doc defaults, styles, `basedOn`, latent styles.
7. Implement style chain resolution with cycle detection.
8. Implement the XOR rule for toggle properties.
9. Parse `theme1.xml` and resolve theme fonts and colors.
10. Parse `numbering.xml`: abstract numbering, instances, level overrides.
11. Attach numbering to heading styles and compute effective indents.
12. Read `sectPr` for page setup; warn on differing earlier sections.
13. Write the body reader with the 2,000-paragraph cap.
14. Compute the per-level statistics from the paragraph records.
15. Apply the deterministic 80% thresholds.
16. Generate the fallback table from a blank document and check it in.
17. Apply fallbacks for missing styles and mark their source.
18. Write the LLM prompt with statistics and the first 40 headings.
19. Write the validation module for inferred values and the warnings for dropped ones.
20. Collect external references as warnings.
21. Write the Zod schema and validate before storing.
22. Store the style with the file hash; overwrite only inferred fields when the hash matches.
23. Show the stored style, warnings and sources in the admin panel.
24. Build the fixture set (15 real customer templates, anonymized, plus edge cases).
25. Add the double-extraction test and the p95 timing test.

## Review order

1. The Zod schema, since the export US depends on it.
2. The encrypted and invalid file detection.
3. The namespace resolver and `toPoints`.
4. The style chain resolution and the XOR rule.
5. Theme resolution.
6. Numbering parsing and the indent precedence.
7. The body reader and per-level statistics.
8. The LLM prompt and the validation of its answer.
9. The fallback table and source marking.
10. Storage, the re-extraction rule and the admin panel view.

## Risks

1. **XOR rule misapplied.** Headings come out with the wrong weight; mitigated by fixtures built on bold base styles.
2. **Typed heading numbering misread.** A heading starting with a year ("2024 results") is taken as a number; mitigated by requiring a consistent pattern across a level.
3. **Page breaks over-detected.** A template with a cover page and a table of contents shows breaks before the first headings that are not part of the style; mitigated by the 80% threshold and by ignoring breaks before the first heading.
4. **Word default styles drift.** Word changed its default heading fonts in recent versions (Calibri Light to Aptos); we pin the table to one version and note it in the admin panel.
5. **LLM latency.** The LLM call can push extraction past 10 seconds; mitigated by the narrow prompt and a 6-second timeout after which inferred fields are skipped.
6. **Inferred values stored unvalidated.** A future change writes the LLM answer straight to storage; mitigated by making the storage layer reject `inferred` values without a validation marker.
7. **Strict OOXML files.** Files saved in strict mode use different namespace URIs; mitigated by the namespace resolver and a strict fixture.
8. **Large or malicious files.** Zip bombs or huge XML parts; mitigated by a 20 MB upload limit, a 100 MB decompressed limit and a part size limit.
9. **Schema churn.** The export US needs fields we did not anticipate; mitigated by shipping both together and versioning the schema.
10. **Encrypted file detection misses a variant.** Some tools use agile encryption with a different stream layout; mitigated by checking the OLE signature rather than the stream name.

## Implementation notes

1. Keep the extraction function pure and synchronous except for the LLM call, so it can be tested without a database.
2. The XOR rule applies only to the style chain; direct run formatting overrides and must not be XORed.
3. Twips divide by 20, half-points by 2, eighths of a point by 8; round to one decimal after conversion.
4. Theme font references (`asciiTheme="majorHAnsi"`) must be resolved before XOR resolution finishes, or fallback fonts leak in.
5. When a style sets `numPr` with `numId="0"`, it removes numbering inherited from its parent; treat it as no numbering.
6. Stop `basedOn` resolution at a depth of 20 and record a warning; some generated files contain cycles or absurdly long chains, and Word itself silently stops.
7. Ignore `w:rPrChange` and `w:pPrChange`: they hold the properties before a tracked change, not the current ones, and reading them gives old formatting.
8. Map the color value `auto` to `000000` for text and record nothing; it is the normal value in most templates, not a missing one.
9. LLM values are checked by code in a separate module with its own tests; the LLM module never writes to the stored style directly.
10. Store the SHA-256 of the file so re-extraction can tell when only inferred fields may change and when the file itself changed.
