import Disola.Source

/-!
# SCA RTS (Delegated Regulation 2018/389) Arts 10, 10a, 13, 14, 15

Consolidated text as of 2023-09-12 (Art 10a inserted by Delegated
Regulation 2022/2360, M1). Art 16 is in `Disola.EU.SCA`; Art 18 TRA too.

The finding that matters for agents: every exemption in Arts 10, 13, 14, 15
(and 16, 18) is permissive for the PSP ("shall be allowed not to apply").
The one mandatory exemption is Art 10a (AIS access): "shall not apply".
So an agent cannot rely on a payment exemption; the account-servicing PSP
decides. Only for read access through an AISP is SCA-skipping a duty, and
even then 10a(3) lets the PSP re-apply SCA on evidenced fraud grounds.
-/

namespace Disola.EU.SCAx

open Disola

def src_10_1 : Source :=
  { corpusId := "eu-sca-rts", file := "regulations/eu/eu-sca-rts.consolidated.xhtml"
    sha256 := "677a8c0df3a02d51665525bacfa17dd41a902230ca34b2391d29203fec31ef55"
    locator := "2018/389 Art 10(1) (consolidated 2023-09-12)"
    quote := "Payment service providers shall be allowed not to apply strong customer authentication, subject to compliance with the requirements laid down in Article 2, where a payment service user is accessing its payment account online directly" }

def src_10a_1 : Source :=
  { corpusId := "eu-sca-rts", file := "regulations/eu/eu-sca-rts.consolidated.xhtml"
    sha256 := "677a8c0df3a02d51665525bacfa17dd41a902230ca34b2391d29203fec31ef55"
    locator := "2018/389 Art 10a(1) (consolidated 2023-09-12)"
    quote := "Payment service providers shall not apply strong customer authentication where a payment service user is accessing its payment account online through an account information service provider" }

def src_10a_2b : Source :=
  { corpusId := "eu-sca-rts", file := "regulations/eu/eu-sca-rts.consolidated.xhtml"
    sha256 := "677a8c0df3a02d51665525bacfa17dd41a902230ca34b2391d29203fec31ef55"
    locator := "2018/389 Art 10a(2)(b) (consolidated 2023-09-12)"
    quote := "more than 180 days have elapsed since the last time the payment service user accessed online the information specified in paragraph 1 through the account information service provider and strong customer authentication was applied" }

def src_13 : Source :=
  { corpusId := "eu-sca-rts", file := "regulations/eu/eu-sca-rts.consolidated.xhtml"
    sha256 := "677a8c0df3a02d51665525bacfa17dd41a902230ca34b2391d29203fec31ef55"
    locator := "2018/389 Art 13(1)"
    quote := "Payment service providers shall apply strong customer authentication where a payer creates or amends a list of trusted beneficiaries through the payer's account servicing payment service provider" }

def src_14 : Source :=
  { corpusId := "eu-sca-rts", file := "regulations/eu/eu-sca-rts.consolidated.xhtml"
    sha256 := "677a8c0df3a02d51665525bacfa17dd41a902230ca34b2391d29203fec31ef55"
    locator := "2018/389 Art 14(1)"
    quote := "creates, amends, or initiates for the first time, a series of recurring transactions with the same amount and with the same payee" }

def src_15 : Source :=
  { corpusId := "eu-sca-rts", file := "regulations/eu/eu-sca-rts.consolidated.xhtml"
    sha256 := "677a8c0df3a02d51665525bacfa17dd41a902230ca34b2391d29203fec31ef55"
    locator := "2018/389 Art 15"
    quote := "the payer and the payee are the same natural or legal person and both payment accounts are held by the same account servicing payment service provider" }

/-- What the PSP may or must do about SCA. -/
inductive Sca where
  | must          -- SCA required
  | mayWaive      -- exemption available at the PSP's option
  | mustWaive     -- PSP may not apply SCA (subject to 10a(3))
  deriving DecidableEq, Repr

/-- Art 10 / 10a: read access to balance or ≤ 90 days of transactions.
`daysSinceLastSca = none` means first access. -/
def readAccess (viaAisp : Bool) (limitedItems : Bool) (daysSinceLastSca : Option Nat)
    (psp10a3Grounds : Determination Bool) : Sca :=
  if !limitedItems then .must else
  match daysSinceLastSca with
  | none => .must
  | some d =>
    if d > 180 then .must
    else if viaAisp then (if psp10a3Grounds.value then .mayWaive else .mustWaive)
    else .mayWaive

/-- Art 14: the series' first initiation (and any amendment) needs SCA; later
ones may be exempted only if amount and payee are the same as the series. -/
def recurring (isFirstOrAmend sameAmount samePayee : Bool) : Sca :=
  if isFirstOrAmend || !sameAmount || !samePayee then .must else .mayWaive

/-- Art 13: payment to a payee on a list the payer created (with SCA, 13(1)). -/
def trustedBeneficiary (payeeOnPayerList : Bool) : Sca :=
  if payeeOnPayerList then .mayWaive else .must

/-- An agent paying variable amounts to the same merchant does not fit Art 14
(amount must be the same); at best Art 13 or Art 18 apply, and both are at
the PSP's option. No payment-side exemption in Arts 13-15 is mandatory. -/
theorem variable_amount_not_recurring : recurring false false true = .must := by decide

theorem payment_exemptions_never_mandatory (a b c : Bool) :
    recurring a b c ≠ .mustWaive ∧ trustedBeneficiary a ≠ .mustWaive := by
  cases a <;> cases b <;> cases c <;> decide

/-- Via an AISP, within 180 days of the last SCA, with no fraud grounds: the
PSP must not apply SCA. Directly (no AISP): only may. -/
theorem aisp_asymmetry :
    readAccess true true (some 30) ⟨false, "x"⟩ = .mustWaive ∧
    readAccess false true (some 30) ⟨false, "x"⟩ = .mayWaive := by decide

theorem day_181_needs_sca (v : Bool) (g : Determination Bool) :
    readAccess v true (some 181) g = .must := by
  cases v <;> simp [readAccess]

end Disola.EU.SCAx
