import html
import re
import sys
import urllib.request
from pathlib import Path

ESSAYS = ["ds", "startupideas", "hwh", "useful", "greatwork"]
out = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
out.mkdir(parents=True, exist_ok=True)
for name in ESSAYS:
    raw = urllib.request.urlopen(f"https://paulgraham.com/{name}.html", timeout=30).read().decode("utf-8", "replace")
    blocks = re.findall(r'<font size="?2"? face="?verdana"?>(.*?)</td>', raw, re.DOTALL | re.IGNORECASE)
    body = max(blocks, key=len) if blocks else raw
    body = re.sub(r"<br\s*/?>\s*<br\s*/?>", "\n\n", body, flags=re.IGNORECASE)
    text = html.unescape(re.sub(r"<[^>]+>", "", body))
    text = re.split(r"\n\n\s*(?:Notes|Thanks to)\b", text)[0]
    paras = [re.sub(r"\s+", " ", p).strip() for p in text.split("\n\n")]
    paras = [p for p in paras if p and not p.startswith("Want to start a startup?") and not re.fullmatch(r"[A-Z][a-z]+ \d{4}", p)]
    (out / f"{name}.txt").write_text("\n\n".join(paras) + "\n", encoding="utf-8")
    print(out / f"{name}.txt")
