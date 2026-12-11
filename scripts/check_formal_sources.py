#!/usr/bin/env python3
"""Check every `Source` anchor in formal/Disola/**/*.lean against the corpus.

For each anchor: the cited file exists, its SHA-256 equals the one written in
the Lean file and the one in regulations/lock.json, and the quote occurs in the
file's text (markup stripped, entities decoded, whitespace collapsed).

This proves a quote is really in the cited version. It does not prove the Lean
definition beside it means the same thing.
"""
import glob, hashlib, html, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FIELD = r'{}\s*:=\s*"((?:[^"\\]|\\.)*)"'

def norm(s):
    s = re.sub(r"<[^>]+>", " ", s)
    s = html.unescape(s)
    s = s.replace(" ", " ")
    return re.sub(r"\s+", " ", s).strip()

def main():
    lock = json.load(open(os.path.join(ROOT, "regulations", "lock.json")))
    lock_sha = {f["path"]: f["sha256"] for v in lock.values() for f in v.get("files", [])}
    texts, failures, n = {}, [], 0
    for lean in sorted(glob.glob(os.path.join(ROOT, "formal", "Disola", "**", "*.lean"), recursive=True)):
        src = open(lean, encoding="utf-8").read()
        for m in re.finditer(r"def (\w+) : Source :=\s*\{(.*?)\}", src, re.S):
            name, body = m.group(1), m.group(2)
            get = lambda k: (re.search(FIELD.format(k), body) or [None, None])[1]
            path, sha, quote, loc = get("file"), get("sha256"), get("quote"), get("locator")
            where = f"{os.path.relpath(lean, ROOT)}:{name} ({loc})"
            n += 1
            if not all([path, sha, quote]):
                failures.append(f"{where}: missing file, sha256 or quote"); continue
            quote = quote.replace('\\"', '"')
            full = os.path.join(ROOT, path)
            if not os.path.exists(full):
                failures.append(f"{where}: {path} not found (UK texts are fetch-on-demand)"); continue
            actual = hashlib.sha256(open(full, "rb").read()).hexdigest()
            if actual != sha:
                failures.append(f"{where}: sha256 in Lean {sha[:12]} != file {actual[:12]}")
            if lock_sha.get(path) != actual:
                failures.append(f"{where}: sha256 in lock.json {str(lock_sha.get(path))[:12]} != file {actual[:12]}")
            if path not in texts:
                texts[path] = norm(open(full, encoding="utf-8").read())
            if norm(quote) not in texts[path]:
                failures.append(f"{where}: quote not found in {path}: {quote[:80]}...")
    for f in failures:
        print("FAIL", f)
    print(f"{n} source anchors checked, {len(failures)} failures")
    sys.exit(1 if failures or n == 0 else 0)

if __name__ == "__main__":
    main()
