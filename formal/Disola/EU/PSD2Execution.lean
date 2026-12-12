import Disola.Source

/-!
# PSD2: evidence, credentials, execution time, wrong identifiers

Directive (EU) 2015/2366 Arts 69(2), 70(1)(e), 72, 83(1), 88(1)-(2), 89(1).
Remainders of `eu-psd2` not covered by `Disola.EU.PSD2`. A directive: the
binding text is national law, which is not in the corpus; this models the
directive's text.
-/

namespace Disola.EU.PSD2Execution

open Disola

def src_69_2 : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "PSD2 Art 69(2)"
    quote := "take all reasonable steps to keep its personalised security credentials safe" }

def src_70_1e : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "PSD2 Art 70(1)(e)"
    quote := "prevent all use of the payment instrument once notification pursuant to point (b) of Article 69(1) has been made" }

def src_72_1 : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "PSD2 Art 72(1), second sentence"
    quote := "the burden shall be on the payment initiation service provider to prove that within its sphere of competence, the payment transaction was authenticated, accurately recorded and not affected by a technical breakdown" }

def src_72_2 : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "PSD2 Art 72(2)"
    quote := "shall in itself not necessarily be sufficient to prove either that the payment transaction was authorised by the payer or that the payer acted fraudulently or failed with intent or gross negligence" }

def src_83_1 : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "PSD2 Art 83(1)"
    quote := "will be credited to the payee’s payment service provider’s account by the end of the following business day" }

def src_88 : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "PSD2 Art 88(1)"
    quote := "If a payment order is executed in accordance with the unique identifier, the payment order shall be deemed to have been executed correctly with regard to the payee specified by the unique identifier." }

/-! ## Art 72: who must prove what -/

inductive Prover where
  | payerPsp | pisp | payer
  deriving DecidableEq, Repr

/-- When the payer denies authorisation: the PSP proves authentication; if a
PISP initiated, the PISP proves it within its sphere. Never the payer. -/
def burden (viaPisp : Bool) : List Prover :=
  if viaPisp then [.payerPsp, .pisp] else [.payerPsp]

theorem payer_never_bears_burden (b : Bool) : Prover.payer ∉ burden b := by
  cases b <;> simp [burden]

/-- Art 72(2): what the PSP's evidence must show to defeat a denial. A log
entry of instrument use is one input; by itself it does not establish
authorisation or gross negligence. Modelled as: the recorded use is never
the only true input that yields "proved". -/
def provedAuthorised (recordedUse : Bool) (supportingEvidence : Determination Bool) : Bool :=
  recordedUse && supportingEvidence.value

theorem log_alone_insufficient : provedAuthorised true ⟨false, "court"⟩ = false := rfl

/-! ## Art 69(2) / 70(1)(e): credentials and blocking -/

/-- Handing personalised security credentials to an agent that stores and
replays them is, on the text, in tension with "take all reasonable steps
to keep its personalised security credentials safe". Whether it is a
breach (and if so, grossly negligent under Art 74) is a determination;
C-409/22 (see `Disola.EU.CaseLaw`) does not decide it. -/
def credentialSharingBreach (reasonableStepsTaken : Determination Bool) : Bool :=
  !reasonableStepsTaken.value

/-- Art 70(1)(e): after notification, no further use may succeed. -/
def mayExecuteAfterNotice : Bool := false

/-! ## Art 83(1): D+1 -/

/-- Business days after the time of receipt (Art 78) at which the payee's PSP
was credited; +1 for paper-initiated. -/
def onTime (businessDaysAfterReceipt : Nat) (paper : Bool) : Bool :=
  decide (businessDaysAfterReceipt ≤ (if paper then 2 else 1))

/-! ## Art 88: unique identifier -/

/-- If executed per the identifier supplied, execution is "correct" as to the
payee, and Art 89 liability for non-execution or defective execution does not arise
from a wrong identifier (only a duty of reasonable recovery efforts). An
agent that supplies a wrong IBAN puts the loss on the payer, as with
verification of payee (`Disola.EU.VerificationOfPayee`). -/
def pspLiable89 (executedPerIdentifier : Bool) : Bool := !executedPerIdentifier

/-- Executed to the (wrong) IBAN the agent supplied: no Art 89 liability. -/
theorem wrong_iban_no_89_liability : pspLiable89 true = false := rfl

end Disola.EU.PSD2Execution
