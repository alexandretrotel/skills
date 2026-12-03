#!/usr/bin/env python3
import argparse
import hashlib
import json
import math
import os
import re
import shutil
import statistics
import sys
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

LANGS = json.loads(
    (Path(__file__).resolve().parent / "languages.json").read_text(encoding="utf-8")
)
PUNCT = {
    "comma": ",",
    "semicolon": ";",
    "colon": ":",
    "em_dash": "—",
    "double_hyphen": "--",
    "en_dash": "–",
    "parenthesis": "(",
    "exclamation": "!",
    "question": "?",
    "ellipsis": "…",
    "triple_dot": "...",
    "straight_quote": '"',
    "curly_quote": "“",
    "guillemet": "«",
    "inverted_question": "¿",
    "inverted_exclamation": "¡",
    "cjk_full_stop": "。",
    "cjk_comma": "，",
    "ideographic_comma": "、",
    "cjk_quote": "「",
}
CJK_CHARS = "぀-ヿ㐀-䶿一-鿿豈-﫿"
WORD_RE = re.compile(r"[^\W\d_]+(?:['’][^\W\d_]+)*", re.UNICODE)
CJK_TOKEN_RE = re.compile(f"[{CJK_CHARS}]|[^\\W\\d_{CJK_CHARS}]+", re.UNICODE)
EMOJI_RE = re.compile("[\U0001f300-\U0001faff☀-➿]")
SENT_END_RE = re.compile(r"(?<=[.!?…؟।])[\"”’»)\]」』]*\s+|(?<=[。！？])[」』”）]*")
CODE_RE = re.compile(r"```.*?```", re.DOTALL)
SCRIPTS = {
    "kana": re.compile(r"[぀-ヿ]"),
    "han": re.compile(r"[㐀-䶿一-鿿]"),
    "hangul": re.compile(r"[가-힯]"),
    "arabic": re.compile(r"[؀-ۿ]"),
    "devanagari": re.compile(r"[ऀ-ॿ]"),
    "cyrillic": re.compile(r"[Ѐ-ӿ]"),
    "letters": re.compile(r"[^\W\d_]"),
}


def words_of(spec):
    return spec.split() if spec else []


def phrases_of(spec):
    parts = (spec or "").split("|")
    return parts[0].split() + [p.strip() for p in parts[1:] if p.strip()]


def detect_language(text):
    n = {k: len(r.findall(text)) for k, r in SCRIPTS.items()}
    letters = max(1, n["letters"])
    if n["kana"] / letters > 0.05:
        return "ja"
    if n["han"] / letters > 0.3:
        return "zh"
    for script, code in (
        ("hangul", "ko"),
        ("arabic", "ar"),
        ("devanagari", "hi"),
        ("cyrillic", "ru"),
    ):
        if n[script] / letters > 0.3:
            return code
    tokens = Counter(w.lower() for w in WORD_RE.findall(text[:200000]))
    total = max(1, sum(tokens.values()))
    scores = {
        code: sum(tokens[w] for w in set(words_of(l["function_words"]))) / total
        for code, l in LANGS.items()
        if code not in ("zh", "ja", "ko", "ar", "hi", "ru")
    }
    return max(scores, key=lambda c: scores[c])


def data_root():
    return (
        Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local" / "share")
        / "writing-styles"
    )


def slug(s):
    return re.sub(r"[^\w.-]+", "-", s.lower()).strip("-") or "unnamed"


def read_texts(paths):
    files = []
    for p in paths:
        p = Path(p)
        if p.is_dir():
            files += sorted(
                f
                for f in p.rglob("*")
                if f.is_file()
                and f.suffix.lower() in {".txt", ".md", ".markdown", ".eml", ""}
            )
        elif p.is_file():
            files.append(p)
        else:
            sys.exit(f"style.py: no such file or directory: {p}")
    if not files:
        sys.exit("style.py: no text files found")
    return [(f, f.read_text(encoding="utf-8", errors="replace")) for f in files]


def syllables(word, vowels, silent_e):
    groups = re.findall(f"[{vowels}]+", word)
    n = len(groups) - (
        1
        if silent_e
        and word.endswith("e")
        and len(groups) > 1
        and not word.endswith("le")
        else 0
    )
    return max(1, n)


def mattr(tokens, window=500):
    if len(tokens) <= window:
        return len(set(tokens)) / max(1, len(tokens))
    counts = Counter(tokens[:window])
    acc = len(counts)
    for i in range(window, len(tokens)):
        out = tokens[i - window]
        counts[out] -= 1
        if counts[out] == 0:
            del counts[out]
        counts[tokens[i]] += 1
        acc += len(counts)
    return acc / (len(tokens) - window + 1) / window


def pct(values, q):
    if not values:
        return 0
    s = sorted(values)
    return s[min(len(s) - 1, int(q * (len(s) - 1) + 0.5))]


def per_k(n, units):
    return round(1000 * n / max(1, units), 2)


def join_wrapped(paragraph):
    lines = [l.strip() for l in paragraph.splitlines() if l.strip()]
    if not lines:
        return []
    out = [lines[0]]
    for line in lines[1:]:
        if len(out[-1]) >= 60 and line[0].islower():
            out[-1] += " " + line
        else:
            out.append(line)
    return out


def split_sentences(paragraph):
    out = []
    for line in join_wrapped(paragraph):
        start = len(out)
        for piece in SENT_END_RE.split(line):
            piece = piece.strip()
            if not piece:
                continue
            if len(out) > start and piece[0].islower():
                out[-1] += " " + piece
            else:
                out.append(piece)
    return out


def resolve_language(texts, forced):
    if forced:
        if forced not in LANGS:
            sys.exit(
                f"style.py: unsupported language '{forced}'; supported: {', '.join(LANGS)}"
            )
        return forced, False
    per_file = [detect_language(t) for _, t in texts]
    counts = Counter(per_file)
    code = counts.most_common(1)[0][0]
    if len(counts) > 1:
        others = ", ".join(
            f"{f.name}={c}" for (f, _), c in zip(texts, per_file) if c != code
        )
        print(
            f"style.py: mixed languages, measuring as {code}; other files: {others}. Measure each language separately.",
            file=sys.stderr,
        )
    return code, True


def measure(texts, forced=None):
    code, detected = resolve_language(texts, forced)
    L = LANGS[code]
    cjk = code in ("zh", "ja")
    body = CODE_RE.sub(" ", "\n\n".join(t for _, t in texts))
    lines = body.splitlines()
    md = {
        "bullet_lines": sum(1 for l in lines if re.match(r"\s*([-*+•]|\d+[.)])\s+", l)),
        "headings": sum(1 for l in lines if re.match(r"\s*#{1,6}\s", l)),
        "bold": len(re.findall(r"\*\*[^*]+\*\*|__[^_]+__", body)),
        "links": len(re.findall(r"\[[^\]]+\]\([^)]+\)|https?://\S+", body)),
        "emoji": len(EMOJI_RE.findall(body)),
        "hashtags": len(re.findall(r"(?<![\w&])#[^\W\d_][\w-]*", body)),
        "mentions": len(re.findall(r"(?<![\w.])@[A-Za-z0-9_]{2,}", body)),
    }
    prose = "\n".join(re.sub(r"^\s*([-*+•]|\d+[.)]|#{1,6})\s+", "", l) for l in lines)
    if cjk:

        def tok(s):
            return [t.lower() for t in CJK_TOKEN_RE.findall(s)]
    else:

        def tok(s):
            return [w.lower().replace("’", "'") for w in WORD_RE.findall(s)]

    paragraphs = [p for p in re.split(r"\n\s*\n", prose) if tok(p)]
    para_sents = [[s for s in split_sentences(p) if tok(s)] for p in paragraphs]
    sentences = [s for ps in para_sents for s in ps]
    sent_tokens = [tok(s) for s in sentences]
    sent_lens = [len(t) for t in sent_tokens]
    tokens = tok(prose)
    n = len(tokens)
    counts = Counter(tokens)
    flat_text = re.sub(r"\s+", "", prose.lower())
    spaced = " " + " ".join(tokens) + " "

    def occurrences(items):
        if cjk:
            return sum(flat_text.count(x) for x in items)
        return sum(spaced.count(f" {x} ") if " " in x else counts[x] for x in items)

    pron_items = {w: k for k, v in L["pronouns"].items() for w in words_of(v)}
    if cjk:
        found = Counter(
            re.findall(
                "|".join(map(re.escape, sorted(pron_items, key=len, reverse=True))),
                flat_text,
            )
        )
        pron = {k: sum(found[w] for w in words_of(v)) for k, v in L["pronouns"].items()}
    else:
        pron = {k: occurrences(words_of(v)) for k, v in L["pronouns"].items()}

    fwords = list(dict.fromkeys(words_of(L["function_words"])))
    fw = {w: per_k(occurrences([w]), n) for w in fwords}
    fw = {w: v for w, v in fw.items() if v}
    opener_words = words_of(L["conjunction_openers"])
    if cjk:
        first = [s[:2] for s in sentences]
        conj = sum(1 for s in sentences if s.startswith(tuple(opener_words)))
    else:
        first = [t[0] for t in sent_tokens]
        conj = sum(1 for f in first if f in opener_words)
    fwset = set(fwords)
    joiner = "" if cjk else " "
    grams = Counter()
    for size in (3, 4, 5):
        for i in range(len(tokens) - size + 1):
            g = tokens[i : i + size]
            keep = (
                sum(1 for x in g if x not in fwset) >= 2
                if cjk
                else (g[0] not in fwset or g[-1] not in fwset)
            )
            if keep:
                grams[joiner.join(g)] += 1
    kept = []
    for g, c in grams.most_common(300):
        if c < 3:
            break
        if not any(g in k for k, _ in kept):
            kept.append((g, c))
        if len(kept) == 15:
            break
    readability = None
    if L.get("readability") and L.get("vowels") and n and sentences:
        r = L["readability"]
        syl = sum(syllables(w, L["vowels"], code == "en") for w in tokens)
        readability = {
            "formula": r["name"],
            "score": round(
                r["base"] - r["asl"] * n / len(sentences) - r["asw"] * syl / n, 1
            ),
        }
    unit = "characters" if cjk else "words"
    high, medium = (7500, 3000) if cjk else (5000, 2000)
    short, long_ = (12, 50) if cjk else (8, 30)
    end = '"”’)]」』）'
    ns = max(1, len(sentences))
    return {
        "language": {"code": code, "name": L["name"], "detected": detected},
        "corpus": {
            "files": len(texts),
            "unit": unit,
            "words": n,
            "sentences": len(sentences),
            "paragraphs": len(paragraphs),
            "confidence": "high" if n >= high else "medium" if n >= medium else "low",
        },
        "sentence_length": {
            "unit": unit,
            "mean": round(statistics.mean(sent_lens), 1) if sent_lens else 0,
            "sd": round(statistics.pstdev(sent_lens), 1) if sent_lens else 0,
            "p10": pct(sent_lens, 0.1),
            "median": pct(sent_lens, 0.5),
            "p90": pct(sent_lens, 0.9),
            "share_short": round(sum(1 for x in sent_lens if x < short) / ns, 3),
            "share_long": round(sum(1 for x in sent_lens if x > long_) / ns, 3),
        },
        "paragraph_sentences": {
            "mean": round(statistics.mean([len(p) for p in para_sents]), 1)
            if para_sents
            else 0,
            "share_single_sentence": round(
                sum(1 for p in para_sents if len(p) == 1) / max(1, len(para_sents)), 3
            ),
        },
        "word_length_mean": None
        if cjk
        else round(sum(len(w) for w in tokens) / max(1, n), 2),
        "vocabulary_mattr": round(mattr(tokens), 3),
        "readability": readability,
        "punctuation_per_1k_words": {
            k: per_k(prose.count(v), n) for k, v in PUNCT.items()
        },
        "apostrophes_per_1k_words": None
        if cjk
        else per_k(sum(1 for w in tokens if "'" in w), n),
        "pronouns_per_1k_words": {k: per_k(v, n) for k, v in pron.items()},
        "hedges_per_1k_words": per_k(occurrences(phrases_of(L["hedges"])), n),
        "boosters_per_1k_words": per_k(occurrences(phrases_of(L["boosters"])), n),
        "questions_share": round(
            sum(1 for s in sentences if s.rstrip(end).endswith(("?", "？", "؟"))) / ns,
            3,
        ),
        "exclamations_share": round(
            sum(1 for s in sentences if s.rstrip(end).endswith(("!", "！"))) / ns, 3
        ),
        "openers": {
            "conjunction_share": round(conj / ns, 3),
            "top": Counter(first).most_common(10),
        },
        "function_words_per_1k": dict(sorted(fw.items(), key=lambda kv: -kv[1])[:40]),
        "markdown_per_1k_words": {k: per_k(v, n) for k, v in md.items()},
        "signature_phrases": kept,
    }


def flat(d, prefix=""):
    out = {}
    for k, v in d.items():
        key = f"{prefix}{k}"
        if isinstance(v, dict) and k != "function_words_per_1k":
            out.update(flat(v, key + "."))
        elif isinstance(v, (int, float)) and not isinstance(v, bool):
            out[key] = v
    return out


def cosine(a, b):
    keys = set(a) | set(b)
    dot = sum(a.get(k, 0) * b.get(k, 0) for k in keys)
    na = math.sqrt(sum(v * v for v in a.values()))
    nb = math.sqrt(sum(v * v for v in b.values()))
    return round(dot / (na * nb), 3) if na and nb else 0


def compare(ref, new, threshold):
    fr, fn = flat(ref), flat(new)
    rows = []
    for k in sorted(fr):
        if k.startswith(("corpus.", "language.")) or k not in fn:
            continue
        a, b = fr[k], fn[k]
        scale = max(abs(a), 1.0 if "per_1k" in k else 0.05)
        rel = (b - a) / scale
        rows.append(
            {
                "metric": k,
                "reference": a,
                "candidate": b,
                "relative_diff": round(rel, 2),
                "off": abs(rel) > threshold,
            }
        )
    return {
        "language": {
            "reference": ref.get("language", {}).get("code"),
            "candidate": new["language"]["code"],
        },
        "function_word_similarity": cosine(
            ref["function_words_per_1k"], new["function_words_per_1k"]
        ),
        "punctuation_similarity": cosine(
            ref["punctuation_per_1k_words"], new["punctuation_per_1k_words"]
        ),
        "metrics_off": sum(1 for r in rows if r["off"]),
        "metrics_compared": len(rows),
        "rows": rows,
    }


def load_ref(spec):
    p = Path(spec)
    if p.is_file():
        return json.loads(p.read_text(encoding="utf-8"))
    parts = spec.split("/")
    d = data_root() / slug(parts[0]) / slug(parts[1] if len(parts) > 1 else "default")
    if not (d / "metrics.json").is_file():
        sys.exit(
            f"style.py: no saved style '{spec}' (looked in {d}); run 'style.py list'"
        )
    return json.loads((d / "metrics.json").read_text(encoding="utf-8"))


def cmd_measure(a):
    print(
        json.dumps(measure(read_texts(a.paths), a.lang), ensure_ascii=False, indent=2)
    )


def cmd_compare(a):
    ref = load_ref(a.reference)
    res = compare(ref, measure(read_texts(a.paths), a.lang), a.threshold)
    if a.json:
        print(json.dumps(res, ensure_ascii=False, indent=2))
        return
    if res["language"]["reference"] != res["language"]["candidate"]:
        print(
            f"warning: {res['language']['candidate']} text against a {res['language']['reference']} reference; only punctuation and rhythm compare",
            file=sys.stderr,
        )
    print(
        f"function-word similarity: {res['function_word_similarity']}  (same writer and register is usually > 0.9)"
    )
    print(f"punctuation similarity:   {res['punctuation_similarity']}")
    print(
        f"metrics off by more than {int(a.threshold * 100)}%: {res['metrics_off']} of {res['metrics_compared']}"
    )
    for r in res["rows"]:
        if r["off"]:
            print(
                f"  {r['metric']}: reference {r['reference']} vs candidate {r['candidate']} ({r['relative_diff']:+.0%})"
            )


def cmd_save(a):
    texts = read_texts(a.paths)
    m = measure(texts, a.lang)
    root = data_root()
    d = root / slug(a.writer) / slug(a.register)
    d.mkdir(parents=True, exist_ok=True)
    os.chmod(root, 0o700)
    (d / "metrics.json").write_text(
        json.dumps(m, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    if a.fingerprint:
        shutil.copyfile(a.fingerprint, d / "fingerprint.md")
    meta = {
        "writer": a.writer,
        "register": a.register,
        "language": m["language"]["code"],
        "saved_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "size": m["corpus"]["words"],
        "unit": m["corpus"]["unit"],
        "confidence": m["corpus"]["confidence"],
        "consent": a.consent,
        "sources": [
            {"name": f.name, "sha256": hashlib.sha256(t.encode()).hexdigest()[:16]}
            for f, t in texts
        ],
    }
    (d / "meta.json").write_text(
        json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    if a.keep_samples:
        s = d / "samples"
        s.mkdir(exist_ok=True)
        for f, t in texts:
            (s / f.name).write_text(t, encoding="utf-8")
    print(d)


def cmd_list(a):
    root = data_root()
    found = sorted(root.glob("*/*/meta.json")) if root.exists() else []
    if not found:
        print(f"no saved styles in {root}", file=sys.stderr)
        return
    for m in found:
        meta = json.loads(m.read_text(encoding="utf-8"))
        kind = (
            "fingerprint" if (m.parent / "fingerprint.md").exists() else "metrics only"
        )
        print(
            f"{m.parent.parent.name}/{m.parent.name}\t{meta['language']}\t{meta['size']} {meta['unit']}\t{meta['confidence']}\t{meta['saved_at'][:10]}\t{kind}"
        )


def cmd_path(a):
    print(data_root() / slug(a.writer) / slug(a.register) if a.writer else data_root())


def main():
    p = argparse.ArgumentParser(
        prog="style.py",
        description="Measure, compare and store writing-style fingerprints, "
        "under $XDG_DATA_HOME/writing-styles/<writer>/<register>/. Languages: "
        + ", ".join(LANGS)
        + ".",
    )
    sub = p.add_subparsers(dest="cmd", required=True)
    lang = argparse.ArgumentParser(add_help=False)
    lang.add_argument("--lang", help="language code (default: detected per file)")
    m = sub.add_parser(
        "measure",
        parents=[lang],
        help="print the metrics of text files or directories as JSON",
    )
    m.add_argument("paths", nargs="+")
    m.set_defaults(func=cmd_measure)
    c = sub.add_parser(
        "compare",
        parents=[lang],
        help="compare texts against a reference: a metrics.json or a saved writer[/register]",
    )
    c.add_argument("reference")
    c.add_argument("paths", nargs="+")
    c.add_argument(
        "--threshold",
        type=float,
        default=0.25,
        help="relative difference that counts as off (default 0.25)",
    )
    c.add_argument("--json", action="store_true")
    c.set_defaults(func=cmd_compare)
    s = sub.add_parser(
        "save",
        parents=[lang],
        help="save metrics, the fingerprint and source hashes for reuse",
    )
    s.add_argument("writer")
    s.add_argument("paths", nargs="+")
    s.add_argument(
        "--register",
        default="default",
        help="e.g. email, essay, social; add the language when a writer uses several, e.g. email-fr",
    )
    s.add_argument(
        "--fingerprint", help="fingerprint.md to store alongside the metrics"
    )
    s.add_argument(
        "--consent",
        default="self",
        choices=["self", "given", "public-work"],
        help="whose writing and on what basis",
    )
    s.add_argument(
        "--keep-samples",
        action="store_true",
        help="also copy the source texts (off by default)",
    )
    s.set_defaults(func=cmd_save)
    sub.add_parser("list", help="list saved styles").set_defaults(func=cmd_list)
    pa = sub.add_parser(
        "path", help="print the storage directory, or a writer/register's"
    )
    pa.add_argument("writer", nargs="?")
    pa.add_argument("--register", default="default")
    pa.set_defaults(func=cmd_path)
    a = p.parse_args()
    a.func(a)


if __name__ == "__main__":
    main()
