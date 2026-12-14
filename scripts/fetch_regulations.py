#!/usr/bin/env python3
"""Fetch the regulatory corpus listed in regulations/manifest.json.

Writes each text under regulations/<jurisdiction>/ and records provenance
(source URL, retrieval time, version or in-force date, sha256, bytes) in
regulations/lock.json. Items whose licence does not permit redistribution, or
whose kind is "index", are never downloaded.

Usage: python3 scripts/fetch_regulations.py [--only ID[,ID...]] [--jur US,UK,...]
Requires curl on PATH (it honours HTTPS_PROXY and the system CA bundle).
"""
import argparse, base64, datetime as dt, hashlib, json, os, re, subprocess, sys, tempfile, zipfile
from urllib.parse import quote

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
REG = os.path.join(ROOT, "regulations")
CACHE = os.path.join(tempfile.gettempdir(), "disola-regulations-cache")
UA = "disola-regulatory-corpus/0.1 (research; low volume)"


def curl(url, out=None, headers=(), compressed=True, timeout=300, cookies=None):
    cmd = ["curl", "-sS", "-L", "--max-redirs", "5", "-m", str(timeout), "-A", UA, "-w", "%{http_code} %{url_effective} %{content_type}"]
    if cookies:
        cmd += ["-c", cookies, "-b", cookies]
    if compressed:
        cmd.append("--compressed")
    for h in headers:
        cmd += ["-H", h]
    fd = None
    if out is None:
        fd, out = tempfile.mkstemp()
        os.close(fd)
    cmd += ["-o", out, url]
    r = subprocess.run(cmd, capture_output=True, text=True)
    meta = (r.stdout or "").split(" ", 2) + ["", "", ""]
    code = int(meta[0]) if meta[0].isdigit() else 0
    if r.returncode != 0 or code >= 400 or code == 0:
        raise RuntimeError(f"GET {url} failed: curl={r.returncode} http={code} {r.stderr.strip()[:200]}")
    if fd is not None:
        with open(out, "rb") as f:
            data = f.read()
        os.unlink(out)
        return code, meta[1], meta[2], data
    return code, meta[1], meta[2], None


def get(url, retries=3, **kw):
    for n in range(retries):
        try:
            code, final, ctype, data = curl(url, **kw)
            break
        except RuntimeError as e:
            if "http=503" not in str(e) and "http=429" not in str(e) or n == retries - 1:
                raise
            import time; time.sleep(20 * (n + 1))
    if code in (202, 204) or not data:
        raise RuntimeError(f"GET {url}: HTTP {code} with empty body (likely a bot challenge)")
    # govinfo answers a missing document with HTTP 200 and an HTML "Page Not
    # Found" page; treat that as a failure, not as the document.
    if b"Page Not Found | GovInfo" in data[:2000]:
        raise RuntimeError(f"GET {url}: govinfo 'Page Not Found' page served with HTTP {code}")
    return final, ctype, data


def save(item, name, data, url, ctype):
    d = os.path.join(REG, item.get("dir", item["jurisdiction"].lower()))
    os.makedirs(d, exist_ok=True)
    p = os.path.join(d, name)
    with open(p, "wb") as f:
        f.write(data)
    return {"path": os.path.relpath(p, ROOT), "url": url, "content_type": ctype.split(";")[0],
            "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest()}


# ---------------------------------------------------------------- fetchers
_ecfr_dates = {}

def f_ecfr(it):
    p = it["params"]
    if not _ecfr_dates:
        _, _, data = get("https://www.ecfr.gov/api/versioner/v1/titles.json")
        for t in json.loads(data)["titles"]:
            _ecfr_dates[t["number"]] = t.get("up_to_date_as_of") or t["latest_issue_date"]
    date = _ecfr_dates[p["title"]]
    q = f"part={p['part']}" if "part" in p else f"section={p['section']}"
    url = f"https://www.ecfr.gov/api/versioner/v1/full/{date}/title-{p['title']}.xml?{q}"
    final, ctype, data = get(url)
    return [save(it, it["id"] + ".xml", data, url, ctype)], {"ecfr_up_to_date_as_of": date}


def f_govinfo(it):
    pkg = it["params"]["package"]
    files = []
    for kind, ext in (("uslm", "xml"), ("pdf", "pdf")):
        url = f"https://www.govinfo.gov/content/pkg/{pkg}/{kind}/{pkg}.{ext}"
        final, ctype, data = get(url)
        files.append(save(it, f"{it['id']}.{ext}", data, url, ctype))
    return files, {"package": pkg}


def f_fr(it):
    dn = it["params"]["document_number"]
    api = f"https://www.federalregister.gov/api/v1/documents/{dn}.json"
    _, _, data = get(api)
    m = json.loads(data)
    # federalregister.gov serves document text behind a bot check, so take the
    # same document from GPO's govinfo, the official publisher of the Register.
    # govinfo has no per-document XML at content/pkg/FR-<date>/xml/<dn>.xml (it
    # returns a 200 "Page Not Found" page); the per-document text is at html/.
    url = f"https://www.govinfo.gov/content/pkg/FR-{m['publication_date']}/html/{dn}.htm"
    final, ctype, x = get(url)
    files = [save(it, it["id"] + ".htm", x, url, ctype)]
    ver = {k: m.get(k) for k in ("type", "publication_date", "effective_on", "citation", "title", "comments_close_on")}
    ver["agencies"] = [a.get("name") for a in m.get("agencies", [])]
    return files, ver


def f_ukleg(it):
    url = f"https://www.legislation.gov.uk/{it['params']['path']}/data.xml"
    final, ctype, data = get(url)
    s = data[:200000].decode("utf-8", "replace")
    ver = {}
    for k, rx in (("dc_modified", r"<dc:modified>([^<]+)"), ("restrict_start_date", r'RestrictStartDate="([^"]+)"'),
                  ("made_date", r'<ukm:Made Date="([^"]+)"'), ("valid_date", r'<dct:valid>([^<]+)'),
                  ("unapplied_effects_outstanding", r'<ukm:UnappliedEffect\b')):
        m = re.search(rx, s)
        if m:
            ver[k] = m.group(1) if m.groups() else True
    return [save(it, it["id"] + ".xml", data, url, ctype)], ver


CELLAR_SPARQL = "https://publications.europa.eu/webapi/rdf/sparql"

def latest_consolidated(celex):
    """Newest consolidated CELEX (0YYYY...-YYYYMMDD) dated on or before today, or None."""
    base = "0" + celex[1:]
    q = ("PREFIX cdm: <http://publications.europa.eu/ontology/cdm#> SELECT ?c WHERE { ?w cdm:resource_legal_id_celex ?c . "
         f'FILTER(STRSTARTS(STR(?c), "{base}-")) }}')
    _, _, data = get(CELLAR_SPARQL + "?query=" + quote(q), headers=["Accept: application/sparql-results+json"])
    today = dt.date.today().strftime("%Y%m%d")
    cs = sorted(b["c"]["value"] for b in json.loads(data)["results"]["bindings"])
    cs = [c for c in cs if c.rsplit("-", 1)[-1] <= today]
    return cs[-1] if cs else None


def f_cellar(it):
    err = None
    for lang in ("eng", "fra"):  # French is the CJEU's working language; recent judgments may lack English
        for accept in ("application/xhtml+xml", "text/html", "application/pdf"):
            try:
                files, ver = _cellar_one(it, it["params"]["celex"], it["id"] + ("" if lang == "eng" else ".fra"), accept, lang)
                ver["language"] = lang
                break
            except RuntimeError as e:
                err = e
        else:
            continue
        break
    else:
        raise err
    if it["params"].get("no_consolidation"):
        return files, ver
    cons = latest_consolidated(it["params"]["celex"])
    if cons:
        ver["consolidated_celex"] = cons
        ver["consolidated_as_of"] = cons.rsplit("-", 1)[-1]
        err = None
        for accept in ("application/xhtml+xml", "text/html", "application/pdf"):
            try:
                cf, _ = _cellar_one(it, cons, it["id"] + ".consolidated", accept)
                files += cf
                break
            except RuntimeError as e:
                err = e
        else:
            ver["consolidated_error"] = f"no English manifestation served by Cellar ({str(err)[:80]})"
    else:
        ver["consolidated_celex"] = None
    return files, ver


def _cellar_one(it, celex, stem, accept="application/xhtml+xml", lang="eng"):
    url = f"https://publications.europa.eu/resource/celex/{celex}"
    hdr = ["Accept: " + accept, "Accept-Language: " + lang]
    # Cellar answers with a 303 to an http:// URL; follow it by hand over https.
    r = subprocess.run(["curl", "-sS", "-m", "60", "-A", UA, "-o", "/dev/null", "-D", "-", "-H", hdr[0], "-H", hdr[1], url],
                       capture_output=True, text=True)
    loc = re.search(r"(?im)^location:\s*(\S+)", r.stdout)
    if not loc:
        raise RuntimeError(f"Cellar gave no redirect for {celex}: {r.stdout[:200]}")
    target = loc.group(1).replace("http://", "https://", 1)
    final, ctype, data = get(target, headers=hdr)
    ext = "xhtml" if "xhtml" in ctype else "pdf" if "pdf" in ctype else "html"
    return [save(it, f"{stem}.{ext}", data, target, ctype)], {"celex": celex, "cellar_manifestation": target,
                                                                "version": "original Official Journal text (authentic)"}


def f_egov(it):
    lid = it["params"]["law_id"]
    api = f"https://laws.e-gov.go.jp/api/2/law_data/{lid}?law_full_text_format=xml"
    _, _, data = get(api)
    m = json.loads(data)
    xml = base64.b64decode(m["law_full_text"])
    rv = m["revision_info"]
    ver = {k: rv.get(k) for k in ("law_revision_id", "amendment_enforcement_date", "amendment_law_num", "current_revision_status", "updated")}
    return [save(it, it["id"] + ".xml", xml, api, "application/xml")], ver


FEDLEX_Q = """PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
SELECT ?d ?lang ?url WHERE {{
 ?c jolux:isMemberOf <https://fedlex.data.admin.ch/eli/{eli}> ; jolux:dateApplicability ?d ; jolux:isRealizedBy ?e .
 ?e jolux:language ?lang ; jolux:isEmbodiedBy ?m . ?m jolux:isExemplifiedBy ?url .
 FILTER(?d <= "{today}"^^<http://www.w3.org/2001/XMLSchema#date>)
 FILTER(CONTAINS(STR(?url), "/xml/"))
}} ORDER BY DESC(?d)"""

def f_fedlex(it):
    eli = it["params"]["eli"]
    today = dt.date.today().isoformat()
    q = FEDLEX_Q.format(eli=eli, today=today)
    url = "https://fedlex.data.admin.ch/sparqlendpoint?query=" + quote(q)
    _, _, data = get(url, headers=["Accept: application/sparql-results+json"])
    rows = json.loads(data)["results"]["bindings"]
    if not rows:
        raise RuntimeError(f"no consolidated XML found for {eli}")
    latest = rows[0]["d"]["value"]
    pick = {}
    for r in rows:
        if r["d"]["value"] != latest:
            break
        pick[r["lang"]["value"].rsplit("/", 1)[-1]] = r["url"]["value"]
    files = []
    for lang in ("ENG", "DEU", "FRA"):
        if lang in pick:
            final, ctype, x = get(pick[lang])
            files.append(save(it, f"{it['id']}.{lang.lower()}.xml", x, pick[lang], ctype))
    return files, {"consolidation_date": latest, "languages": sorted(k for k in pick if k in ("ENG", "DEU", "FRA"))}


HK_ZIPS = {"301": "hkel_c_leg_cap_301_cap_600", "601": "hkel_c_leg_cap_601_cap_end"}

def f_hkzip(it):
    cap, z = it["params"]["cap"], it["params"]["zip"]
    os.makedirs(CACHE, exist_ok=True)
    files, ver = [], {}
    for lang in ("en", "zh-Hant"):
        url = f"https://resource.data.one.gov.hk/doj/data/{HK_ZIPS[z]}_{lang}.zip"
        local = os.path.join(CACHE, os.path.basename(url))
        if not os.path.exists(local):
            curl(url, out=local, compressed=False, timeout=900)
        with zipfile.ZipFile(local) as zf:
            tag = lang
            names = [n for n in zf.namelist() if re.match(rf"cap_{cap}_{tag}_c[\\/]cap_{cap}_\d+_{tag}_c\.xml$", n)]
            if not names:
                names = [n for n in zf.namelist() if re.match(rf"cap_{cap}_[A-Za-z-]+_c[\\/]cap_{cap}_\d+_", n)]
            if not names:
                raise RuntimeError(f"cap {cap} not found in {url}")
            n = sorted(names)[-1]
            ver[f"version_{lang}"] = re.search(r"_(\d{8})\d*_", n).group(1)
            files.append(save(it, f"{it['id']}.{lang}.xml", zf.read(n), url + "#" + n, "application/xml"))
    return files, ver


def f_url(it):
    p = it["params"]
    ext = p.get("ext", "bin")
    if "urls" in p:  # several pages of one item, e.g. the subchapters of a state code article
        files = []
        for name, url in p["urls"].items():
            final, ctype, data = get(url)
            files.append(save(it, f"{it['id']}.{name}.{ext}", data, final, ctype))
        return files, {}
    final, ctype, data = get(p["url"])
    return [save(it, f"{it['id']}.{ext}", data, final, ctype)], {}


def f_jlt(it):
    """Japanese Law Translation (MOJ). The site only serves pages to a session that
    has opened its home page first (it sets a 'top_passed' cookie), so open it,
    then read the law's page to find the current bilingual .txt download."""
    base = "https://www.japaneselawtranslation.go.jp"
    jar = os.path.join(tempfile.gettempdir(), "disola-jlt-cookies")
    get(base + "/en/", cookies=jar)
    view = f"{base}/en/laws/view/{it['params']['law_id']}"
    _, _, page = get(view, cookies=jar)
    m = re.search(rb'/en/laws/download/\d+/13/([^"]+?\.txt)', page)
    if not m:
        raise RuntimeError(f"{view}: no bilingual .txt download link found")
    url = base + m.group(0).decode()
    final, ctype, data = get(url, cookies=jar)
    if not data.lstrip(b"\xef\xbb\xbf")[:1] or b"<html" in data[:500].lower():
        raise RuntimeError(f"{url}: got HTML, not the text download")
    # file name encodes the version, e.g. ..._r4A61 = amendments up to Act No. 61 of Reiwa 4 (2022)
    return [save(it, it["id"] + ".en-ja.txt", data, url, ctype)], {"jlt_file": m.group(1).decode(), "view": view}


def f_sso(it):
    url = "https://sso.agc.gov.sg/" + it["params"]["path"]
    sgt = (dt.datetime.now(dt.timezone.utc) + dt.timedelta(hours=8)).hour
    if not 5 <= sgt < 7:
        raise RuntimeError(f"skipped: SSO terms allow automated extraction only 05:00-07:00 SGT (now {sgt:02d}h SGT)")
    final, ctype, data = get(url)
    return [save(it, it["id"] + ".html", data, final, ctype)], {}


def f_thirdparty(it):
    """Unverified copy from a third-party Git repository, pinned to a commit.
    Never treat these as official: they await comparison with the official source."""
    p = it["params"]
    files = []
    for path in p["files"]:
        url = f"https://raw.githubusercontent.com/{p['repo']}/{p['commit']}/{path}"
        _, ctype, data = get(url, compressed=False)
        name = it["id"] + "." + os.path.basename(path)
        files.append(save(it, name, data, url, ctype))
    return files, {"provenance": "third-party, unverified", "repo": p["repo"], "commit": p["commit"],
                   "upstream_claims": p.get("upstream_claims", {})}


FETCH = {"thirdparty": f_thirdparty, "ecfr": f_ecfr, "govinfo": f_govinfo, "fr": f_fr, "ukleg": f_ukleg, "cellar": f_cellar,
         "egov": f_egov, "fedlex": f_fedlex, "hkzip": f_hkzip, "url": f_url, "sso": f_sso, "jlt": f_jlt}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only")
    ap.add_argument("--jur")
    ap.add_argument("--missing", action="store_true", help="only items not yet fetched or indexed")
    ap.add_argument("--workers", type=int, default=4)
    a = ap.parse_args()
    man = json.load(open(os.path.join(REG, "manifest.json"), encoding="utf-8"))
    lock_p = os.path.join(REG, "lock.json")
    lock = json.load(open(lock_p, encoding="utf-8")) if os.path.exists(lock_p) else {}
    only = set(a.only.split(",")) if a.only else None
    jur = set(a.jur.upper().split(",")) if a.jur else None
    todo = []
    for it in man["items"]:
        if only and it["id"] not in only:
            continue
        if jur and it["jurisdiction"] not in jur:
            continue
        if a.missing and lock.get(it["id"], {}).get("status") in ("fetched", "index-only"):
            continue
        todo.append(it)

    def run(it):
        now = dt.datetime.now(dt.timezone.utc).replace(microsecond=0).isoformat()
        if it["kind"] == "index" or not it.get("redistribute"):
            return it["id"], {"status": "index-only", "checked_at": now,
                              "reason": "link only: " + man["licences"].get(it["licence"], it["licence"])}, None
        try:
            files, ver = FETCH[it["kind"]](it)
            return it["id"], {"status": "fetched", "retrieved_at": now, "version": ver, "files": files}, None
        except Exception as e:  # record the failure honestly, keep any earlier good copy
            prev = lock.get(it["id"], {})
            entry = {"status": "failed", "attempted_at": now, "error": str(e)[:400]}
            if prev.get("status") == "fetched":
                entry["last_good"] = {k: prev[k] for k in ("retrieved_at", "version", "files")}
            return it["id"], entry, e

    from concurrent.futures import ThreadPoolExecutor
    results = {}
    ok = fail = 0
    with ThreadPoolExecutor(max_workers=a.workers) as ex:
        for iid, entry, err in ex.map(run, todo):
            results[iid] = entry
            if entry["status"] == "fetched":
                ok += 1
                print("ok  ", iid, file=sys.stderr)
            elif err is not None:
                fail += 1
                print("FAIL", iid, err, file=sys.stderr)
    # merge into the lock as it is on disk now, so parallel runs don't clobber each other
    lock = json.load(open(lock_p, encoding="utf-8")) if os.path.exists(lock_p) else {}
    lock.update(results)
    with open(lock_p, "w", encoding="utf-8") as f:
        json.dump(dict(sorted(lock.items())), f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"fetched {ok}, failed {fail}", file=sys.stderr)


if __name__ == "__main__":
    main()
