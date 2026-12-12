import Disola.Source

/-!
# CFPB Personal Financial Data Rights (12 CFR Part 1033)

Corpus item `us-cfpb-1033`, eCFR as of 2026-12-09. The CFPB opened a
reconsideration (`us-fr-2025-16139`, advance notice 2025-08-22); the eCFR text
still carries the original compliance dates. Whether those dates are stayed or
moved by litigation or later action is **unverified** here.

Formalized: §1033.421(b)(2)-(3), the one-year maximum duration of an
authorized third party's collection and reauthorization; §1033.121(b) initial
compliance tiers.

Why it matters to disola: it is the closest US rule to a *time-boxed mandate
for an agent acting on a consumer's account*, and it caps the mandate at one
year by law.
-/

namespace Disola.US.CFPB1033

open Disola

def src_421b2 : Source :=
  { corpusId := "us-cfpb-1033", file := "regulations/us/us-cfpb-1033.xml"
    sha256 := "d1b862b5b26b8b391a8a0d2249eee91172d305199adf62ab7b7e1cf0fd30942d"
    locator := "12 CFR 1033.421(b)(2)"
    quote := "the third party will limit the duration of collection of covered data to a maximum period of one year after the consumer's most recent authorization" }

def src_121b2ii : Source :=
  { corpusId := "us-cfpb-1033", file := "regulations/us/us-cfpb-1033.xml"
    sha256 := "d1b862b5b26b8b391a8a0d2249eee91172d305199adf62ab7b7e1cf0fd30942d"
    locator := "12 CFR 1033.121(b)(2)(ii)"
    quote := "Nondepository institutions that did not generate $10 billion or more in total receipts in both calendar year 2023 and calendar year 2024." }

/-! ## One-year authorization -/

/-- Times in days. One year is taken as 365 days; the rule says "one year"
and "anniversary", so a leap year shifts the true boundary by a day. -/
def mayCollect (now lastAuth : Nat) (revoked : Bool) : Bool :=
  !revoked && decide (lastAuth ≤ now) && decide (now ≤ lastAuth + 365)

theorem no_collection_after_a_year (now a : Nat) (h : now > a + 365) :
    mayCollect now a false = false := by
  simp [mayCollect]; omega

theorem reauthorization_resets (now a' : Nat) (h1 : a' ≤ now) (h2 : now ≤ a' + 365) :
    mayCollect now a' false = true := by
  simp [mayCollect]; omega

/-! ## §1033.121(b): compliance tiers -/

/-- Nondepository receipts in 2023 and 2024, in billions (whole). -/
structure Receipts where
  y2023 : Nat
  y2024 : Nat

/-- (b)(1): "at least $10 billion ... in either calendar year 2023 or 2024". -/
def tier1 (r : Receipts) : Bool := decide (r.y2023 ≥ 10) || decide (r.y2024 ≥ 10)

/-- (b)(2)(ii), literal reading: not (≥ $10B in both years). -/
def tier2Literal (r : Receipts) : Bool := !(decide (r.y2023 ≥ 10) && decide (r.y2024 ≥ 10))

/-- (b)(2)(ii), reading that makes the tiers disjoint: ≥ $10B in neither year. -/
def tier2Neither (r : Receipts) : Bool := !(decide (r.y2023 ≥ 10)) && !(decide (r.y2024 ≥ 10))

/-- **Drafting finding.** On the literal reading, a nondepository with
≥ $10B in exactly one year falls in both tier 1 (2026-04-01) and tier 2
(2027-04-01). -/
theorem literal_reading_overlaps :
    tier1 ⟨12, 3⟩ = true ∧ tier2Literal ⟨12, 3⟩ = true := by decide

theorem neither_reading_is_complement (r : Receipts) : tier2Neither r = !tier1 r := by
  simp [tier2Neither, tier1]

end Disola.US.CFPB1033
