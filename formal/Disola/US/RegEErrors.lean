import Disola.Source

/-!
# Reg E error resolution (12 CFR 1005.11)

(a)(1) what is an "error", (b)(1)(i) the 60-day notice window, (c)(1)-(3)
investigation deadlines and the provisional-credit condition for the
longer period.

Units: (c)(1) and (c)(2)(i) count business days; (c)(2) "45 days" and
(c)(3)(ii) "90 days" are calendar days. The model keeps them separate and
does not convert (business days are not modelled). Whether Reg E reaches a
given stablecoin wallet at all is assumed, as in `Disola.US.RegE`.
-/

namespace Disola.US.RegEErrors

open Disola

def src_a1ii : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.11(a)(1)(i)-(ii)"
    quote := "An unauthorized electronic fund transfer; (ii) An incorrect electronic fund transfer to or from the consumer's account" }

def src_b1i : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.11(b)(1)(i)"
    quote := "Is received by the institution no later than 60 days after the institution sends the periodic statement" }

def src_c1 : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.11(c)(1)"
    quote := "shall determine whether an error occurred within 10 business days of receiving a notice of error" }

def src_c2 : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.11(c)(2)(i)"
    quote := "Provisionally credits the consumer's account in the amount of the alleged error (including interest where applicable) within 10 business days of receiving the error notice." }

def src_c2_50 : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.11(c)(2)(i), second sentence"
    quote := "the institution may withhold a maximum of $50 from the amount credited" }

def src_c3ii : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.11(c)(3)(ii)"
    quote := "The applicable time is 90 days in place of 45 days under paragraph (c)(2) of this section" }

/-! ## What counts as an error -/

/-- Only the two kinds that matter for an agent's transfer. `unauthorized`
comes from `Disola.US.RegE.unauthorized` (an agent given access is not
unauthorized until the bank is told). "incorrect" is a determination: the
regulation does not say whether a transfer the agent was authorized to make
but that the consumer did not intend (wrong amount, wrong merchant) is
"incorrect". -/
def isError (unauthorized : Bool) (incorrect : Determination Bool) : Bool :=
  unauthorized || incorrect.value

/-- The whole consumer remedy for an over-spending agent that was given
access turns on the "incorrect" determination: `unauthorized` is false
by 1005.2(m)(1), so if "incorrect" is decided against the consumer there
is no error to resolve at all. -/
theorem agent_overspend_hinges_on_incorrect :
    isError false ⟨false, "bank"⟩ = false ∧ isError false ⟨true, "bank"⟩ = true := by decide

/-! ## Timeliness of notice -/

/-- Calendar days from the statement being sent to the notice being received. -/
def noticeTimely (daysAfterStatement : Nat) : Bool := decide (daysAfterStatement ≤ 60)

/-! ## Investigation deadlines -/

structure Case where
  /-- Transfer within 30 days after the first deposit to the account. -/
  newAccount : Bool
  /-- Not initiated within a state, or a POS debit card transaction. -/
  foreignOrPos : Bool
  /-- Business days from notice to provisional credit; `none` = never. -/
  provisionalCreditBD : Option Nat

/-- Business-day limit for (c)(1), and for the provisional credit in (c)(2)(i). -/
def bdLimit (c : Case) : Nat := if c.newAccount then 20 else 10

/-- Did the institution earn the longer period? Only by provisional credit
within the business-day limit. -/
def extended (c : Case) : Bool :=
  match c.provisionalCreditBD with
  | some d => decide (d ≤ bdLimit c)
  | none => false

/-- Calendar-day limit when extended. -/
def calLimit (c : Case) : Nat := if c.newAccount || c.foreignOrPos then 90 else 45

/-- Was the determination on time? `bd` and `cal` are the business-day and
calendar-day counts from notice to determination (both inputs). -/
def determinationTimely (c : Case) (bd cal : Nat) : Bool :=
  decide (bd ≤ bdLimit c) || (extended c && decide (cal ≤ calLimit c))

/-- No provisional credit, no extra time: a determination after 10 business
days is late however close to 45 calendar days it is. -/
theorem no_credit_no_extension (cal : Nat) :
    determinationTimely ⟨false, false, none⟩ 11 cal = false := by
  simp [determinationTimely, bdLimit, extended]

theorem pos_debit_ninety : determinationTimely ⟨false, true, some 5⟩ 60 90 = true := by decide

theorem late_credit_too_late : determinationTimely ⟨false, false, some 11⟩ 30 40 = false := by decide

/-- (c)(2)(i): withholding up to $50 only if the institution has a reasonable
basis to believe the transfer was unauthorized (a determination) and has
met 1005.6(a). Cents. -/
def maxWithheld (reasonableBasisUnauthorized : Determination Bool) (met6a : Bool) : Nat :=
  if reasonableBasisUnauthorized.value && met6a then 5000 else 0

end Disola.US.RegEErrors
