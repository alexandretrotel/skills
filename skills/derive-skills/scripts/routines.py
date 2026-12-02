#!/usr/bin/env python3
import argparse
import json
import os
import re
import statistics
import sys
from collections import Counter, defaultdict
from datetime import datetime, timedelta, timezone
from pathlib import Path

STOP = set("""a an the and or but if then so to of in on at for with from by is are was were be been it this that these those i me my
we our you your he she they them do does did done can could should would will just please also make sure let lets let's now
again some any all not no yes ok okay hey hi thanks thank want need like get go use using into up out about as what how why
when where which there here its it's i'm don't dont can't cant""".split())
SECRET_RE = re.compile(r"(?i)(sk-[\w-]{10,}|gh[pousr]_\w{20,}|xox[abp]-[\w-]+|AKIA[0-9A-Z]{16}|eyJ[\w-]{10,}\.[\w-]{10,}\.[\w-]+|[\w.+-]+@[\w-]+\.[\w.]+|(?:password|token|secret|api[_-]?key)\s*[:=]\s*\S+)")


def default_sources():
    home = Path.home()
    claude = Path(os.environ.get("CLAUDE_CONFIG_DIR") or home / ".claude")
    codex = Path(os.environ.get("CODEX_HOME") or home / ".codex")
    gemini = home / ".gemini" / "tmp"
    out = []
    out += sorted((claude / "projects").glob("*/*.jsonl"))
    out += sorted((codex / "sessions").glob("**/*.jsonl"))
    out += sorted(gemini.glob("*/logs.json"))
    if not out and (claude / "history.jsonl").exists():
        out.append(claude / "history.jsonl")
    return out


def parse_time(v):
    if v is None:
        return None
    if isinstance(v, (int, float)):
        return datetime.fromtimestamp(v / 1000 if v > 1e11 else v, timezone.utc)
    try:
        return datetime.fromisoformat(str(v).replace("Z", "+00:00"))
    except ValueError:
        return None


def text_of(content):
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        parts = []
        for c in content:
            if isinstance(c, dict) and c.get("type") in ("text", "input_text"):
                parts.append(c.get("text", ""))
            elif isinstance(c, str):
                parts.append(c)
        return "\n".join(parts)
    return ""


def records_from(obj, fallback_project):
    if not isinstance(obj, dict):
        return
    when = parse_time(obj.get("timestamp") or obj.get("ts"))
    project = obj.get("cwd") or obj.get("project") or fallback_project
    if "display" in obj:
        yield when, project, obj["display"]
        return
    if obj.get("type") == "user" and isinstance(obj.get("message"), dict) and not obj.get("isMeta"):
        yield when, project, text_of(obj["message"].get("content"))
        return
    payload = obj.get("payload") if isinstance(obj.get("payload"), dict) else obj
    if payload.get("role") == "user" and payload.get("type") in (None, "message"):
        yield when, project, text_of(payload.get("content"))
        return
    if obj.get("type") == "user" and isinstance(obj.get("message"), str):
        yield when, project, obj["message"]


def clean(text):
    text = re.sub(r"<(system-reminder|command-message|local-command-stdout|local-command-caveat)>.*?</\1>", " ", text, flags=re.S)
    text = re.sub(r"<command-name>(.*?)</command-name>", r"\1", text, flags=re.S)
    text = re.sub(r"<[^>]{1,40}>", " ", text)
    text = SECRET_RE.sub("[redacted]", text)
    return re.sub(r"\s+", " ", text).strip()


def load(paths, since):
    seen = set()
    out = []
    for p in paths:
        p = Path(p)
        project = p.parent.name
        try:
            raw = p.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        objs = []
        if p.suffix == ".json":
            try:
                data = json.loads(raw)
                objs = data if isinstance(data, list) else [data]
            except json.JSONDecodeError:
                pass
        else:
            for line in raw.splitlines():
                try:
                    objs.append(json.loads(line))
                except json.JSONDecodeError:
                    continue
        for o in objs:
            for when, proj, text in records_from(o, project):
                text = clean(text or "")
                if len(text) < 3 or text.startswith(("Caveat:", "[Request interrupted", "This session is being continued")):
                    continue
                if when and since and when < since:
                    continue
                key = (text[:200], when.date() if when else None)
                if key in seen:
                    continue
                seen.add(key)
                out.append({"when": when, "project": Path(str(proj)).name if proj else "?", "text": text})
    return out


def tokens(text):
    return {w for w in re.findall(r"[^\W\d_]+(?:['’][^\W\d_]+)?", text.lower().replace("’", "'")) if len(w) > 2 and w not in STOP}


def cluster(records, threshold):
    groups = []
    for r in records:
        t = tokens(r["text"])
        if not t:
            continue
        best, score = None, 0
        for g in groups:
            s = len(t & g["core"]) / len(t | g["core"])
            if s > score:
                best, score = g, s
        if best and score >= threshold:
            best["items"].append(r)
            best["counts"].update(sorted(t))
            n = len(best["items"])
            best["core"] = {w for w, c in best["counts"].items() if c >= max(1, n / 2)}
        else:
            groups.append({"items": [r], "counts": Counter(sorted(t)), "core": set(t)})
    merged = []
    for g in sorted(groups, key=lambda g: -len(g["items"])):
        top = {w for w, _ in g["counts"].most_common(6)}
        home = next((m for m in merged if len(top & {w for w, _ in m["counts"].most_common(6)}) >= 2), None)
        if home:
            home["items"] += g["items"]
            home["counts"].update(g["counts"])
        else:
            merged.append(g)
    return merged


def cadence(dates):
    days = sorted({d.date() for d in dates if d})
    if len(days) < 2:
        return None
    gaps = [(b - a).days for a, b in zip(days, days[1:])]
    return statistics.median(gaps)


def label(gap):
    if gap is None:
        return "once"
    if gap <= 1.5:
        return "daily"
    if gap <= 4:
        return "several times a week"
    if gap <= 9:
        return "weekly"
    if gap <= 20:
        return "every two weeks"
    if gap <= 45:
        return "monthly"
    return "occasionally"


def main():
    p = argparse.ArgumentParser(prog="routines.py", description="Find recurring requests in agent session history. Reads local files only and prints aggregates; secrets and emails are redacted.")
    p.add_argument("paths", nargs="*", help="history files or directories (default: Claude Code, Codex and Gemini CLI stores)")
    p.add_argument("--since", default="90d", help="window, e.g. 30d, 12w or 'all' (default: 90d)")
    p.add_argument("--min-count", type=int, default=3, help="minimum occurrences for a routine (default: 3)")
    p.add_argument("--similarity", type=float, default=0.35, help="word-overlap threshold to group requests (default: 0.35)")
    p.add_argument("--samples", type=int, default=3, help="example requests shown per routine (default: 3)")
    p.add_argument("--json", action="store_true")
    a = p.parse_args()
    paths = []
    for x in a.paths:
        x = Path(x).expanduser()
        paths += sorted(x.rglob("*.jsonl")) + sorted(x.rglob("logs.json")) if x.is_dir() else [x]
    paths = paths or default_sources()
    if not paths:
        sys.exit("routines.py: no session history found; pass history files, or interview the user instead")
    since = None
    if a.since != "all":
        m = re.fullmatch(r"(\d+)([dw])", a.since)
        if not m:
            sys.exit("routines.py: --since takes e.g. 30d, 12w or all")
        since = datetime.now(timezone.utc) - timedelta(days=int(m.group(1)) * (7 if m.group(2) == "w" else 1))
    records = sorted(load(paths, since), key=lambda r: r["when"] or datetime.min.replace(tzinfo=timezone.utc))
    if not records:
        sys.exit("routines.py: no user requests in that window")
    slash = Counter(m.group(1) for r in records if (m := re.match(r"(/[a-z][\w:-]+)(?:\s|$)", r["text"])))
    groups = [g for g in cluster(records, a.similarity) if len(g["items"]) >= a.min_count]
    routines = []
    for g in groups:
        items = g["items"]
        dates = [i["when"] for i in items if i["when"]]
        gap = cadence(dates)
        days = len({d.date() for d in dates})
        if days < 2:
            continue
        routines.append({
            "keywords": [w for w, _ in g["counts"].most_common(6)],
            "count": len(items), "days": days, "cadence": label(gap), "median_days_between": gap,
            "first": min(dates).date().isoformat() if dates else None, "last": max(dates).date().isoformat() if dates else None,
            "projects": Counter(i["project"] for i in items).most_common(3),
            "weekdays": Counter(d.strftime("%a") for d in dates).most_common(3),
            "examples": list(dict.fromkeys(i["text"][:220] for i in reversed(items)))[:a.samples],
        })
    routines.sort(key=lambda r: (-r["days"], -r["count"]))
    dated = [r["when"] for r in records if r["when"]]
    summary = {
        "requests": len(records), "files": len(paths),
        "from": min(dated).date().isoformat() if dated else None, "to": max(dated).date().isoformat() if dated else None,
        "projects": Counter(r["project"] for r in records).most_common(8),
        "busiest_weekdays": Counter(d.strftime("%a") for d in dated).most_common(7),
        "slash_commands": slash.most_common(10),
        "routines": routines,
    }
    if a.json:
        print(json.dumps(summary, ensure_ascii=False, indent=2))
        return
    print(f"{summary['requests']} requests from {summary['from']} to {summary['to']} in {summary['files']} files")
    print("projects: " + ", ".join(f"{p} ({c})" for p, c in summary["projects"]))
    if slash:
        print("slash commands: " + ", ".join(f"{c} ({n})" for c, n in summary["slash_commands"]))
    print(f"\n{len(routines)} recurring requests (seen on 2+ days, {a.min_count}+ times):")
    for r in routines:
        print(f"\n- {', '.join(r['keywords'])}: {r['count']}x on {r['days']} days, {r['cadence']} ({r['first']} → {r['last']}); "
              + ", ".join(p for p, _ in r["projects"]))
        for e in r["examples"]:
            print(f"    \"{e}\"")


if __name__ == "__main__":
    main()
