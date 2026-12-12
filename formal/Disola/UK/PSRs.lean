import Disola.Source
import Disola.EU.PSD2

/-!
# UK Payment Services Regulations 2017, regulation 77

Corpus item `uk-psrs-2017`, legislation.gov.uk revised version (dc_modified
2026-04-28). **Fetch-on-demand**: not committed, so CI cannot check these
quotes. They were checked locally against the copy fetched on 2026-12-12,
whose SHA-256 matched `lock.json`. The editors list unapplied amendments
against this text (`regulations/uk/unapplied-effects.json`); none was checked
against reg 77.

Formalized: reg 77(1)-(4), the payer's liability for unauthorised payment
transactions. Compared with PSD2 Art 74.
-/

namespace Disola.UK.PSRs

open Disola

def src_77_1 : Source :=
  { corpusId := "uk-psrs-2017", file := "regulations/uk/uk-psrs-2017.xml"
    sha256 := "9ef120575c8c6f1ff1bd3570fe2ee04acbb1debef2375cdfe6feb3174a6506a7"
    locator := "SI 2017/752 reg 77(1)"
    quote := "may require that the payer is liable up to a maximum of £35 for any losses incurred in respect of unauthorised payment transactions" }

def src_77_4d : Source :=
  { corpusId := "uk-psrs-2017", file := "regulations/uk/uk-psrs-2017.xml"
    sha256 := "9ef120575c8c6f1ff1bd3570fe2ee04acbb1debef2375cdfe6feb3174a6506a7"
    locator := "SI 2017/752 reg 77(4)(d)"
    quote := "where the payment instrument has been used in connection with a distance contract (other than an excepted contract)" }

structure LossFacts where
  payerFraud : Determination Bool
  intentOrGrossNegligence : Determination Bool
  lostStolenMisappropriated : Bool
  notDetectable : Bool
  causedByPspSide : Bool
  afterNotification : Bool
  pspNoNotificationMeans : Bool
  /-- 77(4)(c): reg 100 required SCA and the PSP did not require it. -/
  scaRequiredButNotApplied : Bool
  /-- 77(4)(d): used in connection with a distance contract (not excepted). -/
  distanceContract : Determination Bool
  /-- GBP pence. -/
  loss : Nat

/-- Reg 77, my reading of the order: fraud overrides all; 77(4) overrides
gross negligence; the £35 cap is the residual lost/stolen case. -/
def payerMax (f : LossFacts) : Nat :=
  if f.payerFraud.value then f.loss
  else if f.afterNotification || f.pspNoNotificationMeans || f.scaRequiredButNotApplied
          || f.distanceContract.value then 0
  else if f.intentOrGrossNegligence.value then f.loss
  else if f.lostStolenMisappropriated && !f.notDetectable && !f.causedByPspSide then min 3500 f.loss
  else 0

/-- **UK-only rule relevant to agents.** Absent fraud, a payer bears nothing
for unauthorised use in connection with a distance contract, even if grossly
negligent. Most agent purchases are distance contracts; whether a given one
is "excepted" is a determination. PSD2 Art 74 has no such limb. -/
theorem distance_contract_zero (f : LossFacts) (h1 : f.payerFraud.value = false)
    (h2 : f.distanceContract.value = true) : payerMax f = 0 := by
  simp [payerMax, h1, h2]

theorem ordinary_case_le_35 (f : LossFacts) (h1 : f.payerFraud.value = false)
    (h2 : f.intentOrGrossNegligence.value = false) : payerMax f ≤ 3500 := by
  unfold payerMax
  rw [ite_eq_right_of_eq_false _ _ (by simp [h1])]
  split
  · omega
  · rw [ite_eq_right_of_eq_false _ _ (by simp [h2])]
    split <;> omega

/-- Same facts, different law: a grossly negligent payer who notified nothing,
with SCA applied, on a distance purchase. EU: bears the whole loss before
notice. UK: bears nothing. -/
theorem uk_eu_diverge :
    payerMax { payerFraud := ⟨false, "x"⟩, intentOrGrossNegligence := ⟨true, "x"⟩,
               lostStolenMisappropriated := true, notDetectable := false, causedByPspSide := false,
               afterNotification := false, pspNoNotificationMeans := false,
               scaRequiredButNotApplied := false, distanceContract := ⟨true, "x"⟩, loss := 100000 } = 0 ∧
    Disola.EU.PSD2.payerMax
             { payerFraud := ⟨false, "x"⟩, intentOrGrossNegligence := ⟨true, "x"⟩,
               lostStolenMisappropriated := true, notDetectable := false, causedByPspSide := false,
               pspRequiredSca := true, pspNoNotificationMeans := false,
               lossBeforeNotice := 100000, lossAfterNotice := 0 } = 100000 := by decide

/-! ## Regs 79-80: refunds for payee-initiated transactions -/

def src_79_2 : Source :=
  { corpusId := "uk-psrs-2017", file := "regulations/uk/uk-psrs-2017.xml"
    sha256 := "9ef120575c8c6f1ff1bd3570fe2ee04acbb1debef2375cdfe6feb3174a6506a7"
    locator := "SI 2017/752 reg 79(2)"
    quote := "the amount of the payment transaction exceeded the amount that the payer could reasonably have expected taking into account the payer's previous spending pattern" }

def src_80_1 : Source :=
  { corpusId := "uk-psrs-2017", file := "regulations/uk/uk-psrs-2017.xml"
    sha256 := "9ef120575c8c6f1ff1bd3570fe2ee04acbb1debef2375cdfe6feb3174a6506a7"
    locator := "SI 2017/752 reg 80(1)"
    quote := "within 8 weeks from the date on which the funds were debited" }

def src_80_4 : Source :=
  { corpusId := "uk-psrs-2017", file := "regulations/uk/uk-psrs-2017.xml"
    sha256 := "9ef120575c8c6f1ff1bd3570fe2ee04acbb1debef2375cdfe6feb3174a6506a7"
    locator := "SI 2017/752 reg 80(4)"
    quote := "Any refund or justification for refusing a refund must be provided within 10 business days of receiving a request for a refund" }

def src_100_2 : Source :=
  { corpusId := "uk-psrs-2017", file := "regulations/uk/uk-psrs-2017.xml"
    sha256 := "9ef120575c8c6f1ff1bd3570fe2ee04acbb1debef2375cdfe6feb3174a6506a7"
    locator := "SI 2017/752 reg 100(2)"
    quote := "must apply strong customer authentication that includes elements which dynamically link the transaction to a specific amount and a specific payee" }

/-- Reg 79(1)-(2) + 80(1): refund of an *authorised* payee-initiated payment.
"reasonably have expected" is a determination. Weeks since debit. Reg
79(6) contractual carve-out (consent given directly to the PSP plus 4
weeks' notice) is an input. -/
def payeeInitiatedRefund (exactAmountInAuth : Bool) (exceededExpectation : Determination Bool)
    (weeksSinceDebit : Nat) (carveOut79_6 : Bool) : Bool :=
  !exactAmountInAuth && exceededExpectation.value && decide (weeksSinceDebit ≤ 8) && !carveOut79_6

/-- A mandate that lets a payee pull "up to" an amount (not an exact amount)
keeps the payer's 8-week refund right when a pull surprises; a mandate that
fixes the exact amount gives it up. For agents: open-ended pull
authorisations preserve the refund right, exact-amount ones do not. -/
theorem exact_amount_forfeits (e : Determination Bool) (w : Nat) (c : Bool) :
    payeeInitiatedRefund true e w c = false := by
  simp [payeeInitiatedRefund]

theorem nine_weeks_too_late : payeeInitiatedRefund false ⟨true, "x"⟩ 9 false = false := by decide

end Disola.UK.PSRs
