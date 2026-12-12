import Disola.Source

/-!
# OFAC Reporting, Procedures and Penalties Regulations (31 CFR Part 501)

Corpus item `us-ofac-procedures`, eCFR as of 2026-12-09.

Formalized: §501.601 10-year recordkeeping; §501.603(b)(1)(i) 10-business-day
blocking report and (b)(2) annual report; §501.604(c) 10-business-day
rejected-transaction report; and the split between blocking and rejecting.

Not formalized: *when* property must be blocked rather than rejected. That
turns on whether a sanctions target has an "interest" in the property, under
each program's own part (e.g. Part 510, 589), none of which is in the corpus.
It is a `Determination` here.
-/

namespace Disola.US.OFAC

open Disola

def src_601 : Source :=
  { corpusId := "us-ofac-procedures", file := "regulations/us/us-ofac-procedures.xml"
    sha256 := "47a825c6322df192d29e29be35d641c28e47ad1f6bf177b68fa80a1d5484aa33"
    locator := "31 CFR 501.601"
    quote := "such record shall be available for examination for at least 10 years after the date of such transaction" }

def src_603 : Source :=
  { corpusId := "us-ofac-procedures", file := "regulations/us/us-ofac-procedures.xml"
    sha256 := "47a825c6322df192d29e29be35d641c28e47ad1f6bf177b68fa80a1d5484aa33"
    locator := "31 CFR 501.603(b)(1)(i)"
    quote := "Reports shall be filed within 10 business days from the date that property becomes blocked." }

def src_603_annual : Source :=
  { corpusId := "us-ofac-procedures", file := "regulations/us/us-ofac-procedures.xml"
    sha256 := "47a825c6322df192d29e29be35d641c28e47ad1f6bf177b68fa80a1d5484aa33"
    locator := "31 CFR 501.603(b)(2)(i)"
    quote := "A report on all blocked property held as of June 30 of the current year shall be filed annually by September 30." }

def src_604 : Source :=
  { corpusId := "us-ofac-procedures", file := "regulations/us/us-ofac-procedures.xml"
    sha256 := "47a825c6322df192d29e29be35d641c28e47ad1f6bf177b68fa80a1d5484aa33"
    locator := "31 CFR 501.604(a)(1)"
    quote := "that rejects a transaction that is not blocked under the provisions of this chapter, but where processing or engaging in the transaction would nonetheless violate a provision contained in this chapter, shall submit a report" }

def recordYears : Nat := 10

/-- What a US person must do with a payment that touches sanctions. -/
inductive Action where
  | proceed | block | reject
  deriving DecidableEq, Repr

structure Facts where
  /-- Processing would violate a sanctions provision. -/
  prohibited : Determination Bool
  /-- A blocked person has an interest in the property (program-specific). -/
  targetHasInterest : Determination Bool

def required (f : Facts) : Action :=
  if f.targetHasInterest.value then .block
  else if f.prohibited.value then .reject
  else .proceed

/-- Reports and their deadlines, in business days after the event (the
annual report is a calendar date and is not represented here). -/
def reportDeadlineBusinessDays : Action → Option Nat
  | .block => some 10
  | .reject => some 10
  | .proceed => none

/-- **For disola:** an enforcement layer that can only *refuse* a payment
(revert, mark rejected) cannot produce the required action whenever a
sanctions target has an interest in the funds. Whether a principal's funds
on their way to a blocked payee are such property is program law, not in the
corpus, so this is conditional. -/
theorem reject_only_insufficient (f : Facts) (h : f.targetHasInterest.value = true) :
    required f ≠ .reject ∧ required f ≠ .proceed := by
  simp [required, h]

/-- Either way, refusing or blocking starts a 10-business-day report clock. -/
theorem every_refusal_reported (f : Facts) (h : required f ≠ .proceed) :
    reportDeadlineBusinessDays (required f) = some 10 := by
  unfold required at *
  split
  · rfl
  · split
    · rfl
    · rename_i h1 h2; simp [h1, h2] at h

end Disola.US.OFAC
