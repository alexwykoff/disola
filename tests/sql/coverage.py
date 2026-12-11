"""SQL outcome and function coverage for the Supabase migrations.

Postgres has no built-in PL/pgSQL line coverage, and installing plpgsql_check
is not possible in every environment, so this measures two things instead:
  * outcome coverage: every decision the functions can return (each rejection
    reason code, each raised exception, and the accepted path) must appear in
    the test output;
  * function coverage: every function in public must have been called at least
    once (pg_stat_user_functions with track_functions = all).
Usage: python3 tests/sql/coverage.py <psql args...>   (env: MIN_COVERAGE, default 70)
"""
import glob, json, os, re, subprocess, sys

psql = ["psql", "-X", "-q"] + sys.argv[1:]
src = "".join(open(f).read() for f in sorted(glob.glob("supabase/migrations/*.sql")))
reasons = sorted(set(re.findall(r"array_append\(v_reasons, '([a-z_]+)'\)", src)))
errors = sorted(set(re.findall(r"raise exception '([^']+)'", src)))
funcs = sorted(set(re.findall(r"create (?:or replace )?function public\.(\w+)", src)))
outcomes = ["accepted"] + reasons + errors

run = lambda *a: subprocess.run(psql + list(a), capture_output=True, text=True)
out = ""
for f in ["supabase/tests/scenario.sql", "supabase/tests/coverage.sql"]:
    r = run("-c", "set track_functions = 'all'", "-f", f, "-c", "select pg_stat_force_next_flush()")
    out += r.stdout + r.stderr
called = set(run("-At", "-c", "select funcname from pg_stat_user_functions where schemaname='public' and calls > 0").stdout.split())

hit_o = [o for o in outcomes if o in out]
hit_f = [f for f in funcs if f in called]
total = len(outcomes) + len(funcs)
pct = round(100 * (len(hit_o) + len(hit_f)) / total, 1)
report = {
    "outcomes": {"covered": len(hit_o), "total": len(outcomes), "missing": [o for o in outcomes if o not in hit_o]},
    "functions": {"covered": len(hit_f), "total": len(funcs), "missing": [f for f in funcs if f not in hit_f]},
    "percent": pct,
}
print(json.dumps(report, indent=2))
minimum = float(os.environ.get("MIN_COVERAGE", "70"))
if pct < minimum:
    print(f"SQL coverage {pct}% is below {minimum}%"); sys.exit(1)
