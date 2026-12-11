#!/usr/bin/env python3
"""Index national measures transposing EU directives, from the Publications Office Cellar.

Writes regulations/eu/national/<celex>.json: one row per national implementing measure
(member state, date, title in the national language, CELEX of the measure). Texts of the
national laws are not fetched: they live on 27 national gazettes, none on the allowlist.
Usage: python3 scripts/eu_national_measures.py 32015L2366 [...]
"""
import datetime as dt, json, os, subprocess, sys
from urllib.parse import quote
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "regulations", "eu", "national")
Q = """PREFIX cdm: <http://publications.europa.eu/ontology/cdm#>
SELECT ?celex (SAMPLE(?d) AS ?date) (SAMPLE(?t) AS ?title) WHERE {{
 ?w cdm:resource_legal_id_celex ?celex . FILTER(STRSTARTS(STR(?celex), "7{core}"))
 OPTIONAL {{ ?w cdm:work_date_document ?d }}
 OPTIONAL {{ ?e cdm:expression_belongs_to_work ?w ; cdm:expression_title ?t }}
}} GROUP BY ?celex ORDER BY ?celex"""

for celex in sys.argv[1:]:
    core = celex[1:]
    url = "https://publications.europa.eu/webapi/rdf/sparql?query=" + quote(Q.format(core=core))
    r = subprocess.run(["curl", "-sS", "--compressed", "-m", "180", "-H", "Accept: application/sparql-results+json", url],
                       capture_output=True, text=True, check=True)
    rows = []
    for b in json.loads(r.stdout)["results"]["bindings"]:
        c = b["celex"]["value"]
        rows.append({"member_state": c[len(core) + 1:len(core) + 4], "celex": c,
                     "date": b.get("date", {}).get("value"), "title": b.get("title", {}).get("value")})
    os.makedirs(OUT, exist_ok=True)
    doc = {"directive_celex": celex, "source": "Publications Office Cellar SPARQL (publications.europa.eu/webapi/rdf/sparql)",
           "retrieved_at": dt.datetime.now(dt.timezone.utc).replace(microsecond=0).isoformat(),
           "eur_lex_page": f"https://eur-lex.europa.eu/legal-content/EN/NIM/?uri=CELEX:{celex}",
           "licence": "Commission Decision 2011/833/EU (metadata)",
           "caveat": "Member states notify measures themselves; the list can be incomplete, and a listed measure may since have been amended or repealed.",
           "member_states": sorted({x["member_state"] for x in rows}), "measures": rows}
    with open(os.path.join(OUT, celex + ".json"), "w", encoding="utf-8") as f:
        json.dump(doc, f, ensure_ascii=False, indent=1)
    print(celex, len(rows), "measures,", len(doc["member_states"]), "states", file=sys.stderr)
