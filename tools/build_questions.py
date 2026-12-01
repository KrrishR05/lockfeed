"""Compile tools/questions/<category>.txt into assets/q/<category>.json.

Line format (one question per line, '#' starts a topic header):

    d|Question text|*Correct option|Wrong|Wrong|Wrong|Optional explanation

d is difficulty 1-3. Mark the correct option with a leading '*'. Code goes inside
{{ }} in the question, with \n for newlines.

    python tools/build_questions.py
"""
import glob
import hashlib
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "questions")
OUT = os.path.join(ROOT, "assets", "q")
BS = chr(92)  # backslash: source files write newlines in code as a literal backslash-n


def build(path):
    cat = os.path.splitext(os.path.basename(path))[0]
    topic = None
    out, errors, prompts = [], [], set()
    with open(path, encoding="utf-8") as f:
        for n, raw in enumerate(f, 1):
            line = raw.strip()
            if not line:
                continue
            if line.startswith("#"):
                topic = line.lstrip("#").strip()
                continue
            parts = [p.strip() for p in line.split("|")]
            if len(parts) < 4:
                errors.append(f"{cat}:{n}: too few fields")
                continue
            d, q, rest = parts[0], parts[1], parts[2:]
            stars = [i for i, o in enumerate(rest) if o.startswith("*")]
            # Options are fields until the explanation; explanation is the last field
            # only when there are more than 4 option-like fields or it has no star and is long.
            if len(rest) >= 5:
                opts, exp = rest[:-1], rest[-1]
            else:
                opts, exp = rest, ""
            if exp.startswith("*"):
                opts, exp = rest, ""
            stars = [i for i, o in enumerate(opts) if o.startswith("*")]
            if len(stars) != 1:
                errors.append(f"{cat}:{n}: need exactly one * option, got {len(stars)}: {line[:80]}")
                continue
            opts = [o[1:].strip() if i == stars[0] else o for i, o in enumerate(opts)]
            if len(set(opts)) != len(opts) or any(not o for o in opts):
                errors.append(f"{cat}:{n}: duplicate/empty options: {line[:80]}")
                continue
            if d not in ("1", "2", "3"):
                errors.append(f"{cat}:{n}: bad difficulty {d!r}")
                continue
            code = None
            m = re.search(r"\{\{(.*?)\}\}", q)
            if m:
                code = m.group(1).replace(BS + "n", "\n").replace(BS + "t", "    ").rstrip()
                q = (q[: m.start()] + q[m.end():]).strip()
            key = q.lower() + (code or "") + "|".join(sorted(opts))
            if key in prompts:
                errors.append(f"{cat}:{n}: duplicate question: {q[:60]}")
                continue
            prompts.add(key)
            qid = cat + ":" + hashlib.md5(key.encode(), usedforsecurity=False).hexdigest()[:10]
            item = {"id": qid, "q": q.replace(BS + "n", "\n"), "o": opts, "a": stars[0], "d": int(d)}
            if topic:
                item["t"] = topic
            if code:
                item["k"] = code
            if exp:
                item["e"] = exp
            out.append(item)
    return cat, out, errors


def main():
    total, all_errors = 0, []
    os.makedirs(OUT, exist_ok=True)
    for path in sorted(glob.glob(os.path.join(SRC, "*.txt"))):
        cat, items, errors = build(path)
        all_errors += errors
        with open(os.path.join(OUT, cat + ".json"), "w", encoding="utf-8") as f:
            json.dump(items, f, ensure_ascii=False, separators=(",", ":"))
        dist = {k: sum(1 for i in items if i["d"] == k) for k in (1, 2, 3)}
        print(f"{cat:10} {len(items):4}  easy={dist[1]} med={dist[2]} hard={dist[3]}")
        total += len(items)
    print(f"total      {total}")
    for e in all_errors:
        print("ERROR", e, file=sys.stderr)
    sys.exit(1 if all_errors else 0)


if __name__ == "__main__":
    main()
