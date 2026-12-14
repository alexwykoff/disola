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
    third_party = {f["path"] for v in lock.values() for f in v.get("files", [])
                   if "third-party" in str((v.get("version") or {}).get("provenance", ""))}
    lock_sha = {f["path"]: f["sha256"] for v in lock.values() for f in v.get("files", [])}
    texts, failures, skipped, n = {}, [], [], 0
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
            if path.startswith("regulations/third-party/") or path in third_party:
                failures.append(f"{where}: {path} is a third-party unverified copy; "
                                "anchors must cite an official source"); continue
            quote = quote.replace('\\"', '"')
            full = os.path.join(ROOT, path)
            if not os.path.exists(full):
                if path.startswith("regulations/uk/") and lock_sha.get(path) == sha:
                    skipped.append(f"{where}: {path} is fetch-on-demand and not present; "
                                   "run scripts/fetch_regulations.py --jur UK to check it")
                    continue
                failures.append(f"{where}: {path} not found"); continue
            actual = hashlib.sha256(open(full, "rb").read()).hexdigest()
            if actual != sha:
                failures.append(f"{where}: sha256 in Lean {sha[:12]} != file {actual[:12]}")
            if lock_sha.get(path) != actual:
                failures.append(f"{where}: sha256 in lock.json {str(lock_sha.get(path))[:12]} != file {actual[:12]}")
            if path not in texts:
                texts[path] = norm(open(full, encoding="utf-8").read())
            q = norm(quote)
            # Fallback for CJK texts, where markup boundaries split sentences:
            # compare with all whitespace removed.
            if q not in texts[path] and re.sub(r"\s", "", q) not in re.sub(r"\s", "", texts[path]):
                failures.append(f"{where}: quote not found in {path}: {quote[:80]}...")
    for f in skipped:
        print("SKIP", f)
    for f in failures:
        print("FAIL", f)
    print(f"{n} source anchors, {n - len(skipped) - len(failures)} verified, "
          f"{len(skipped)} skipped (file not present), {len(failures)} failures")
    sys.exit(1 if failures or n == 0 else 0)

if __name__ == "__main__":
    main()
