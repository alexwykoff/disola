#!/usr/bin/env python3
"""Summarise amendments legislation.gov.uk has recorded but not yet applied to each UK text.

Reads regulations/uk/*.xml (fetch them first: fetch_regulations.py --jur UK) and writes
regulations/uk/unapplied-effects.json. Effect ids are left out on purpose: they are what
GitHub push protection mistakes for Mailgun keys, and they carry no legal content.
"""
import json, os, xml.etree.ElementTree as ET, datetime as dt, collections
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
UK = os.path.join(ROOT, "regulations", "uk")
NS = "{http://www.legislation.gov.uk/namespaces/metadata}"
out = {"source": "legislation.gov.uk CLML metadata (ukm:UnappliedEffects) in the files fetched by fetch_regulations.py",
       "generated_at": dt.datetime.now(dt.timezone.utc).replace(microsecond=0).isoformat(),
       "meaning": "Each row is an amendment legislation.gov.uk has logged against the text but not yet worked into it. Until applied, the revised text may be wrong for the affected provision.",
       "texts": {}}
for fn in sorted(os.listdir(UK)):
    if not fn.endswith(".xml"):
        continue
    root = ET.parse(os.path.join(UK, fn)).getroot()
    rows = []
    for e in root.iter(NS + "UnappliedEffect"):
        a = e.attrib
        rows.append({"type": a.get("Type"), "affected_provisions": a.get("AffectedProvisions"),
                     "affecting": (e.findtext(NS + "AffectingTitle") or "").strip(), "affecting_uri": a.get("AffectingURI"),
                     "affecting_provisions": a.get("AffectingProvisions"), "requires_applied": a.get("RequiresApplied"),
                     "logged": (a.get("Modified") or "")[:10]})
    by = collections.Counter(r["affecting"] for r in rows)
    out["texts"][fn[:-4]] = {"count": len(rows), "by_affecting_act": dict(by.most_common()), "effects": rows}
    print(fn, len(rows))
with open(os.path.join(UK, "unapplied-effects.json"), "w", encoding="utf-8") as f:
    json.dump(out, f, ensure_ascii=False, indent=1)
