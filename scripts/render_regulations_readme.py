#!/usr/bin/env python3
"""Regenerate the status table at the end of regulations/README.md from manifest.json and lock.json."""
import json, os
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
R = os.path.join(ROOT, "regulations")
m = json.load(open(os.path.join(R, "manifest.json"), encoding="utf-8"))
l = json.load(open(os.path.join(R, "lock.json"), encoding="utf-8"))


def d8(s):
    return f"{s[:4]}-{s[4:6]}-{s[6:8]}"


def version(v):
    if v.get("provenance"):
        c = v.get("upstream_claims", {})
        return f"{v['repo']}@{v['commit'][:7]}; upstream says retrieved {c.get('retrieval_date')}"
    if v.get("celex"):
        c = v.get("consolidated_celex")
        if not c:
            return "original OJ only (no consolidation listed)"
        if "consolidated_error" in v:
            return f"original OJ; latest consolidation listed {d8(c[-8:])} (base version, no English file served)"
        return f"original OJ + consolidated to {d8(c[-8:])}"
    if v.get("ecfr_up_to_date_as_of"):
        return f"eCFR as of {v['ecfr_up_to_date_as_of']}"
    if v.get("publication_date"):
        return f"{v.get('type')}, published {v['publication_date']}, {v.get('citation')}"
    if v.get("valid_date"):
        return f"valid {v['valid_date']}" + ("; unapplied effects outstanding" if v.get("status_note") or v.get("unapplied_effects_outstanding") else "")
    if v.get("amendment_enforcement_date"):
        return f"in force version {v['amendment_enforcement_date']}"
    if v.get("consolidation_date"):
        return f"consolidated {v['consolidation_date']} ({', '.join(v['languages'])})"
    if v.get("version_en"):
        return f"version {d8(v['version_en'])} (EN, zh-Hant)"
    if v.get("package"):
        return "enrolled public law"
    return ""


rows = []
for it in m["items"]:
    e = l.get(it["id"], {})
    st = {"fetched": "fetched", "index-only": "link only", "failed": "**not retrieved**"}.get(e.get("status"), "not run")
    if it.get("provenance") == "third-party-unverified" and e.get("status") == "fetched":
        st = "**third-party copy, unverified**"
    if it["jurisdiction"] == "UK" and e.get("status") == "fetched":
        st = "fetch on demand"
    rows.append(f"| {it['jurisdiction']} | [{it['title']}]({it['official_url']}) | {it['citation']} | {st} | {version(e.get('version', {}))} | {it['licence']} |")
p = os.path.join(R, "README.md")
s = open(p, encoding="utf-8").read()
head = s.split("| Jur. | Item |")[0]
open(p, "w", encoding="utf-8").write(head + "| Jur. | Item | Citation | Status | Version | Licence |\n|---|---|---|---|---|---|\n" + "\n".join(rows) + "\n")
print(len(rows), "rows")
