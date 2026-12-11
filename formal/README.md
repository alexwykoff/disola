# Formal models of selected rules (Lean 4)

A first slice of the regulation corpus in `regulations/`, written as Lean 4
definitions with machine-checked theorems about them, plus a model of
`contracts/MandateVault.sol`. Started 2026-12-11.

**This is not legal advice and not an authoritative statement of any law.**
Every definition is my reading of the text. No lawyer has reviewed any of it.

## Build

```
cd formal
lake build          # needs elan; lean-toolchain pins Lean v4.36.0
python3 ../scripts/check_formal_sources.py
```

Core Lean only, no Mathlib. Builds in about a second. CI runs both steps (`lean`
job in `.github/workflows/ci.yml`) and fails on any `sorry`, `axiom` or
`native_decide`. The checked theorems use only Lean's standard axioms
(`propext`, `Quot.sound`) or none.

## What "proved" means here

There are three layers. Only the first two are machine-checked.

1. **Quote → corpus.** Each clause carries a `Source` with a verbatim quote,
   the file and its SHA-256. `scripts/check_formal_sources.py` checks that the
   hash matches the file and `regulations/lock.json` and that the quote occurs
   in the text. 17 anchors, 0 failures as of this commit.
2. **Theorems → definitions.** Lean checks every theorem against the
   definitions. That is real proof, but only *about the model*.
3. **Definition → law. Not checked by anything.** Whether `unauthorized`
   actually means what §1005.2(m) means is my interpretation. This is the weak
   point. Open-textured
   terms ("actual authority", "gross negligence", "adequate measures",
   "reasonable period") are never computed. They come in as
   `Determination` inputs that a person must decide.

## What is covered

| Module | Source (corpus id, version) | Formalized | Main theorems |
|---|---|---|---|
| `US/RegE.lean` | `us-reg-e`, eCFR as of 2026-12-09 | §1005.2(m) "unauthorized EFT" and exclusions; comment 2(m)-2; §1005.6(b)(1)-(3),(6) liability caps | furnished-and-not-notified ⇒ never "unauthorized"; $50 / $500 caps; **no fixed cap once the 60-day statement rule is missed**; state/contract cap respected |
| `US/TravelRule.lean` | `us-bsa-general`, eCFR as of 2026-12-09 | 31 CFR 1010.410(f)(1) fields, $3,000 threshold; 1010.430(d) 5-year retention | below $3,000 nothing required; boundary at exactly $3,000.00 |
| `EU/TFR.lean` | `eu-tfr`, OJ original (authentic) | Reg 2023/1113 Art 14(1)-(2), 14(5) | info at any amount; EUR 1,000 is "exceeding", so exactly 1,000.00 does not trigger; **EU/US gap: a 1-cent transfer needs originator info in the EU model and nothing in the US model** |
| `EU/PSD2.lean` | `eu-psd2`, OJ original; quotes also in consolidated 2025-01-17 | Art 64 consent, 71(1) 13 months, 73(1) refund deadline, 74 payer liability | without fraud, nothing after notice; without fraud or gross negligence ≤ EUR 50; no SCA ⇒ payer bears nothing |
| `EU/SCALowValue.lean` | `eu-sca-rts`, OJ original; quote also in consolidated 2023-09-12 | Delegated Reg 2018/389 Art 16 | **the "(a) and (b) or (c)" text has two readings that give different answers** (EUR 10,000 first payment is exempt under one); EUR 30 ceiling under the other |
| `Contract/MandateVault.lean` | `contracts/MandateVault.sol` (hand translation) | `pay`, `revoke` | successful pay ⇒ agent, approved payee, ≤ per-tx limit, not revoked; `spentInPeriod ≤ periodLimit` preserved; revoke blocks all pays; **tumbling window: 2× the period limit in 2 seconds**; **contract accepts a trace the SQL sliding-window rule rejects** |

## Findings worth acting on

These are consequences of the models. Each depends on the interpretation and
assumptions stated in its module.

1. **MandateVault's period limit is a tumbling window, not "rolling" as its
   comment says.** An agent can spend `periodLimit` just before the window
   ends and `periodLimit` again just after. The Supabase rule is a true
   sliding window, so the two enforcement layers disagree. Proved on a
   concrete trace (`contract_trace_violates_sql_rule`).
2. **Under Reg E, an agent the consumer furnished with access never makes an
   "unauthorized" transfer until the consumer notifies the financial
   institution.** Comment 2(m)-2: the consumer "is fully liable" when the
   person exceeds the authority given. An on-chain `revoke()` is not that
   notice. Only matters if Reg E applies to the flow at all; the corpus thread
   found the CFPB withdrew its proposal to extend Reg E to stablecoin wallets.
3. **The EU text has no equivalent answer.** PSD2 Art 64 makes "authorised"
   turn on consent to *this* transaction, and says nothing on whether a
   mandate given to an agent is consent to out-of-mandate transactions. That
   is left as a `Determination`, not resolved.
4. **US and EU travel-rule triggers differ in threshold and in boundary
   (≥ $3,000 vs > EUR 1,000 for the self-hosted check vs no threshold for
   CASP info).** One switch cannot serve both.
5. **SCA Art 16 is ambiguous as written.** I used (a) ∧ ((b) ∨ (c)); I did not
   verify which reading supervisors take.

## What is left out, and why

- **Everything else in the corpus** (~185 items). This is a start, chosen for
  what bears directly on disola and is rule-shaped.
- **MiCA, GENIUS Act definitions and reserve rules.** Definitions such as
  "payment stablecoin" are classification tests with open terms; worth doing
  next as `Determination`-heavy predicates, but not first.
- **UK texts.** Fetch-on-demand, not committed, so quotes could not be anchored
  in CI.
- **Singapore.** No primary text in the corpus.
- **Standards-based rules** (best execution, "reasonable" supervision, FINRA
  3110, SEC 15c3-5 "reasonably designed"): little to formalize beyond naming
  the judgment.
- **Member-state transpositions of PSD2.** A directive binds through national
  law, which this does not read.
- **Valuation.** Every threshold assumes the caller supplies the fiat value of
  a token transfer.

## Unverified

- That the SQL migration and `MandateVault.sol` correspond to the Lean models:
  hand translation, not extracted.
- Which SCA Art 16 reading the EBA takes.
- That FinCEN treats stablecoin transfers as "transmittals of funds" under
  1010.410 (FinCEN guidance is link-only in the corpus).
- That the CI `lean` job passes on GitHub: it was written here but has not run
  yet. `lake build` and the anchor check were run locally with Lean 4.36.0.
