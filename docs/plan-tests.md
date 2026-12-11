# Test coverage plan (target: at least 70% per area)

"70%" is measured separately per kind of code; there is no blended number.

| Area | Tool | Measure | Gate in CI |
|---|---|---|---|
| `contracts/MandateVault.sol` | Hardhat + solidity-coverage (solc-js 0.8.28) | statements, branches, functions, lines (Istanbul) | each >= 70% (`scripts/check-contract-coverage.js`) |
| SQL functions in `supabase/migrations/` | `tests/sql/coverage.py` | outcome coverage (every rejection reason, raised exception, accepted path seen in test output) plus function coverage (`pg_stat_user_functions`) | combined >= 70% |
| Page scripts in `web/*/index.html` | Playwright + Chromium V8 block coverage, RPCs answered by a local Postgres | non-whitespace characters of inline scripts executed | >= 70% |

Why not PL/pgSQL line coverage: it needs the `plpgsql_check` extension, which is not in the stock Postgres image and could not be installed in this environment. Outcome + function coverage is the substitute, and it is weaker: it proves each decision was reached, not every statement.

Known gaps:
- `_audit_immutable` shows as an uncalled function because its only job is to raise, and Postgres does not count function stats for aborted transactions. Its outcome ("audit_log is append-only") is covered.
- Outcome matching is a substring match on psql output.
- The landing page has no script; it is only checked to load.
- `deploy.mjs` and `compile.js` (testnet scripts) are not covered.
