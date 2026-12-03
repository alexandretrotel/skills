# Primary sources by domain

The primary source is whoever owns the fact: the one who sets it, publishes it, or would be held to it. Aggregators, blogs and Q&A sites are for finding a primary source, not for citing.

| Domain | Primary source | Cheapest reading |
|---|---|---|
| Library / framework API | Installed package, then its versioned docs and repo | local grep; `llms.txt`; `.md` pages; raw files at the installed tag |
| CLI / dev tool | The binary's `--help`, then the tool's docs | `--help` piped to `grep` |
| Cloud service / SaaS API | Vendor API reference, OpenAPI spec, changelog | OpenAPI JSON + `jq`; vendor `llms.txt` (Cloudflare, Vercel, Stripe, Anthropic… publish them) |
| Release dates, versions | Registry (npm, PyPI, crates.io), GitHub releases | `npm view pkg time --json`, `gh release list`, `https://pypi.org/pypi/<pkg>/json` |
| End-of-life / support windows | Vendor lifecycle page; endoflife.date as an index | `https://endoflife.date/api/<product>.json` |
| Web platform features | Specs (WHATWG, W3C), MDN, browser release notes | MDN raw markdown on GitHub (`mdn/content`) |
| Protocols, formats | RFCs (IETF), spec bodies | `https://www.rfc-editor.org/rfc/rfcNNNN.txt` (plain text) |
| Security advisories | Vendor advisory, GitHub Security Advisories, NVD/CVE | `gh api /advisories?ecosystem=npm&affects=<pkg>` |
| Law and regulation | Official journal / legislation database of that country (e.g. Légifrance, legislation.gov.uk, eur-lex for EU) | search for the article number; read that article only |
| Tax rates, public rules | Tax authority or official public-service site (e.g. impots.gouv.fr, service-public.fr, irs.gov, gov.uk) | the specific page, not a news summary |
| Statistics | National statistics office, central bank, Eurostat, World Bank | their CSV/JSON APIs over charts |
| Prices, plans, limits | Vendor's own pricing / limits page, dated | note the date you read it; prices change |
| Product specs | Manufacturer's spec sheet or datasheet | PDF text, grep for the field |
| Company facts | Company filings (SEC EDGAR, national registry), investor relations, official newsroom | filings over press coverage |
| Science / medicine | Peer-reviewed paper, systematic review, official health agency guidance | abstract and results, not press releases |
| People's titles, roles | The organization's own site or the person's own profile | |

## Notes

- **Date everything that can change.** `"As of <today's date>, per <source>"` for prices, rates, limits, versions.
- **Jurisdiction and edition matter.** A rate or rule is true for a country, a year, an edition of a standard. State which.
- **Today's date** is in your context; compare it to when the fact was last true. Anything after your training cutoff needs checking.
- **Primary site blocks automated fetches** (403, Cloudflare check): don't try to get around the bot check. Look for the same fact in another official form: a PDF form or notice from that authority, its open-data API or dataset, a raw/plain-text version, or another official site of the same body. In one test, French tax rates came from the official VAT return form PDF when the HTML pages refused.
- **No primary source reachable**: answer from the best secondary source, name it, and say it's unconfirmed.
