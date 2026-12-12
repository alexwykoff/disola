import Disola.Source

/-!
# PSD2 (Directive (EU) 2015/2366): consent, notification, payer liability

Corpus item `eu-psd2`. Quotes are checked against the original Official
Journal text (authentic). Each quote also occurs verbatim in the consolidated
version as of 2025-01-17 (checked once by script on 2026-12-11, not in CI). The
rest of each article was compared by eye only.

A directive binds through each member state's transposing law, which this does
not read. Art 74(1) itself lets member states reduce liability further.

Formalized: Art 64 (authorised iff consent; withdrawal of consent for a series),
Art 71(1) 13-month notification limit, Art 73(1) refund deadline (as a number of
business days), Art 74 payer liability.

Not formalized: Art 69 obligations (their breach is a `Determination`), Art 72
burden of proof, Art 73(2) PISP allocation, Art 89.
-/

namespace Disola.EU.PSD2

open Disola

def src_64 : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "Directive 2015/2366 Art 64(1)"
    quote := "a payment transaction is considered to be authorised only if the payer has given consent to execute the payment transaction" }

def src_64_3 : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "Directive 2015/2366 Art 64(3)"
    quote := "Consent to execute a series of payment transactions may also be withdrawn, in which case any future payment transaction shall be considered to be unauthorised." }

def src_71 : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "Directive 2015/2366 Art 71(1)"
    quote := "no later than 13 months after the debit date" }

def src_73 : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "Directive 2015/2366 Art 73(1)"
    quote := "immediately, and in any event no later than by the end of the following business day, after noting or being notified of the transaction" }

def src_74_1 : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "Directive 2015/2366 Art 74(1)"
    quote := "the payer may be obliged to bear the losses relating to any unauthorised payment transactions, up to a maximum of EUR 50" }

def src_74_2 : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "Directive 2015/2366 Art 74(2)"
    quote := "Where the payer’s payment service provider does not require strong customer authentication, the payer shall not bear any financial losses unless the payer has acted fraudulently." }

def src_74_3 : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "Directive 2015/2366 Art 74(3)"
    quote := "The payer shall not bear any financial consequences resulting from use of the lost, stolen or misappropriated payment instrument after notification" }

/-! ## Art 64: authorised iff consent -/

/-- Whether the payer consented to *this* transaction is a `Determination`.
For an AI agent the open question is whether a mandate given to the agent is
consent to every transaction the agent then makes, including ones outside the
mandate. The text of Art 64 does not answer it (contrast Reg E comment
2(m)-2, which does for the US). -/
structure Consent where
  consentToThisTx : Determination Bool
  /-- Part of a series whose consent the payer withdrew before this transaction. -/
  seriesConsentWithdrawnBefore : Bool

def authorised (c : Consent) : Bool :=
  c.consentToThisTx.value && !c.seriesConsentWithdrawnBefore

theorem withdrawn_series_unauthorised (c : Consent) (h : c.seriesConsentWithdrawnBefore = true) :
    authorised c = false := by simp [authorised, h]

/-! ## Art 71(1) and 73(1): deadlines -/

/-- Months after the debit date within which the user must notify (Art 71(1)),
unless the PSP failed to provide the Title III information. -/
def notificationLimitMonths : Nat := 13

/-- **Superseded; kept to show the error.** This first version checked only
the 13-month outer limit. It ignores "without undue delay", which the Court
of Justice held in *Veracash* (below) is a separate condition. -/
def rectificationAvailable (monthsSinceDebit : Nat) (pspFailedTitleIIIInfo : Bool) : Bool :=
  pspFailedTitleIIIInfo || decide (monthsSinceDebit ≤ notificationLimitMonths)

def src_veracash : Source :=
  { corpusId := "eu-cj-2023-665", file := "regulations/eu/case-law/eu-cj-2023-665.xhtml"
    sha256 := "0a2d603863f11db380b5842c73c20cf813133c085948c63c6421446c50593182"
    locator := "CJEU C-665/23 Veracash, judgment of 2025-08-01, operative part 1-2"
    quote := "that payer is – in principle and except where that payer has acted fraudulently – to be deprived of his or her right to obtain actual rectification of that transaction only if he or she delayed in notifying it to his or her payment service provider with intent or gross negligence" }

/-- Art 71(1) as read by *Veracash* (C-665/23, 2025-08-01). The judgment
interprets PSD1 Art 58; PSD2 Art 71(1) has the same two conditions, so
applying it to PSD2 is my inference, not the Court's holding.

* Outside 13 months (and the PSP gave the Title III information): no right.
* Within 13 months, lost/stolen/misappropriated instrument: lost only if the
  delay was intentional or grossly negligent (operative part 2), or fraud.
* Within 13 months, other cases: lost if notification was not "without undue
  delay" (operative part 1, "in principle"). -/
def rectificationVeracash (monthsSinceDebit : Nat) (pspFailedTitleIIIInfo : Bool)
    (lostStolenMisappropriated : Bool) (undueDelay : Determination Bool)
    (delayIntentOrGrossNegligence : Determination Bool) (fraud : Determination Bool) : Bool :=
  if !pspFailedTitleIIIInfo && monthsSinceDebit > notificationLimitMonths then false
  else if fraud.value then false
  else if lostStolenMisappropriated then !(undueDelay.value && delayIntentOrGrossNegligence.value)
  else !undueDelay.value

/-- **The first model overstated the payer's rights.** Notified at month 2,
with undue delay, not a lost/stolen instrument: the 13-month-only model says
rectification is available; *Veracash* says it is not. -/
theorem first_model_overstated :
    rectificationAvailable 2 false = true ∧
    rectificationVeracash 2 false false ⟨true, "x"⟩ ⟨false, "x"⟩ ⟨false, "x"⟩ = false := by decide

/-- For a lost or stolen instrument, mere (non-negligent) delay inside 13
months does not cost the payer the right. -/
theorem lost_stolen_mere_delay_ok :
    rectificationVeracash 6 false true ⟨true, "x"⟩ ⟨false, "x"⟩ ⟨false, "x"⟩ = true := by decide

/-- Latest refund: end of the next business day after noting or notification,
counting business days from 0 = the day of noting. Fraud-suspicion carve-out:
`none`. -/
def refundDeadlineBusinessDays (pspSuspectsFraudAndReported : Bool) : Option Nat :=
  if pspSuspectsFraudAndReported then none else some 1

/-! ## Art 74: payer liability for an unauthorised transaction -/

structure LossFacts where
  payerFraud : Determination Bool
  /-- Breach of Art 69 obligations with intent or gross negligence. -/
  intentOrGrossNegligence : Determination Bool
  /-- Loss from lost, stolen or misappropriated instrument. -/
  lostStolenMisappropriated : Bool
  /-- 74(1)(a): not detectable to the payer before the payment. -/
  notDetectable : Bool
  /-- 74(1)(b): caused by the PSP's employee, agent, branch or outsourcee. -/
  causedByPspSide : Bool
  /-- 74(2): the payer's PSP required strong customer authentication. -/
  pspRequiredSca : Bool
  /-- 74(3) second subpara: PSP provided no means to notify at all times. -/
  pspNoNotificationMeans : Bool
  /-- Loss before / after the payer's notification under Art 69(1)(b). EUR cents. -/
  lossBeforeNotice : Nat
  lossAfterNotice : Nat

/-- Maximum the payer can be made to bear, by my reading of the order of
precedence: fraud overrides everything; 74(2) and 74(3) override gross
negligence; the EUR 50 cap applies only to the lost/stolen/misappropriated
case without the 74(1)(a)/(b) carve-outs. Member-state reductions ignored. -/
def payerMax (f : LossFacts) : Nat :=
  if f.payerFraud.value then f.lossBeforeNotice + f.lossAfterNotice
  else if !f.pspRequiredSca || f.pspNoNotificationMeans then 0
  else if f.intentOrGrossNegligence.value then f.lossBeforeNotice
  else if f.lostStolenMisappropriated && !f.notDetectable && !f.causedByPspSide then
    min 5000 f.lossBeforeNotice
  else 0

/-- Without fraud, nothing after notification is ever charged to the payer. -/
theorem no_fraud_nothing_after_notice (f : LossFacts) (h : f.payerFraud.value = false) :
    payerMax f ≤ f.lossBeforeNotice := by
  unfold payerMax
  rw [ite_eq_right_of_eq_false _ _  (by simp [h])]
  split
  · omega
  · split
    · omega
    · split <;> omega

/-- Without fraud or gross negligence, the payer bears at most EUR 50. -/
theorem ordinary_case_le_50 (f : LossFacts) (h1 : f.payerFraud.value = false)
    (h2 : f.intentOrGrossNegligence.value = false) : payerMax f ≤ 5000 := by
  unfold payerMax
  rw [ite_eq_right_of_eq_false _ _  (by simp [h1])]
  split
  · omega
  · rw [ite_eq_right_of_eq_false _ _  (by simp [h2])]
    split <;> omega

/-- 74(2): if the PSP did not require SCA and the payer was not fraudulent, the
payer bears nothing, even if grossly negligent. -/
theorem no_sca_no_loss (f : LossFacts) (h1 : f.payerFraud.value = false)
    (h2 : f.pspRequiredSca = false) : payerMax f = 0 := by
  simp [payerMax, h1, h2]

end Disola.EU.PSD2
