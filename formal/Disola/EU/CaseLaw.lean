import Disola.Source
import Disola.EU.PSD2

/-!
# EU Court of Justice: holdings that bear on agents

Judgments are formalized only as far as their operative parts state a rule.
Both interpret PSD1 (Directive 2007/64/EC); the PSD2 provisions they map to
(Arts 4(14), 64, 72, 88) use materially the same words, but applying the
holdings to PSD2 is my inference.

* C-409/22 (2024-07-11): a power of attorney authorising an agent is not in
  itself a "payment instrument"; a procedure agreed with the PSP that lets the
  agent initiate orders may be. A formally regular power of attorney does not
  make a transaction authorised; the PSP must show consent was expressed by
  the agreed procedure.
* C-245/18 (2019-03-21): when an order is executed per the unique identifier
  the user gave, the PSD liability limitation for a wrong identifier covers
  both payer's and payee's PSPs, even if the name does not match.
-/

namespace Disola.EU.CaseLaw

open Disola

def src_409_1 : Source :=
  { corpusId := "eu-cj-2022-409", file := "regulations/eu/case-law/eu-cj-2022-409.xhtml"
    sha256 := "dda5fa6338f169e6819383a902d7afe5248c3bfde39df1c2a345a0dc21f870f1"
    locator := "CJEU C-409/22, operative part 1"
    quote := "a set of procedures, agreed between the holder of that account and the payment service provider, which allows the agent appointed in such a power of attorney to initiate a payment order from that account, may be classified as a ‘payment instrument’" }

def src_409_2 : Source :=
  { corpusId := "eu-cj-2022-409", file := "regulations/eu/case-law/eu-cj-2022-409.xhtml"
    sha256 := "dda5fa6338f169e6819383a902d7afe5248c3bfde39df1c2a345a0dc21f870f1"
    locator := "CJEU C-409/22, operative part 2"
    quote := "the payment service provider must demonstrate that, by means of that power of attorney, the payment service user duly expressed agreement, in accordance with the procedure for giving consent agreed with that provider, to the payment transaction in question" }

def src_245 : Source :=
  { corpusId := "eu-cj-2018-245", file := "regulations/eu/case-law/eu-cj-2018-245.xhtml"
    sha256 := "9c5956c2d08b841fdc81a992fb687f91035e8f0935add27b9a472c069437960b"
    locator := "CJEU C-245/18, operative part"
    quote := "the limitation of payment service provider liability, provided for by that article, applies to both the payer’s and the payee’s payment service provider" }

/-- How an agent was empowered. -/
structure AgentSetup where
  /-- A mandate / power of attorney exists between principal and agent. -/
  mandate : Bool
  /-- The principal and the PSP agreed a procedure by which the agent
  initiates orders (an API key scheme, a delegated credential). -/
  agreedProcedureWithPsp : Bool

/-- C-409/22 (1): only the agreed procedure can be a payment instrument;
"may be" leaves the final classification to a determination. -/
def mayBePaymentInstrument (a : AgentSetup) : Bool := a.agreedProcedureWithPsp

/-- **For disola.** A disola mandate that the principal's PSP has not agreed
to is not a payment instrument by itself, so the PSD2 Art 74 lost/stolen/
misappropriated-instrument regime (the EUR 50 cap) does not obviously reach
it. Tying the mandate to a procedure agreed with the PSP is what can bring it
in. -/
theorem private_mandate_not_instrument :
    mayBePaymentInstrument ⟨true, false⟩ = false ∧ mayBePaymentInstrument ⟨true, true⟩ = true := by
  decide

/-- C-409/22 (2): authorisation is shown by consent through the agreed
procedure, not by the formal regularity of the mandate. -/
def authorisedPerC409 (consentViaAgreedProcedure : Determination Bool) (_mandateFormallyRegular : Bool) : Bool :=
  consentViaAgreedProcedure.value

theorem formal_regularity_irrelevant (c : Determination Bool) :
    authorisedPerC409 c true = authorisedPerC409 c false := rfl

/-! ## More holdings (batch 3: all 41 judgments' operative parts read) -/

def src_616 : Source :=
  { corpusId := "eu-cj-2011-616", file := "regulations/eu/case-law/eu-cj-2011-616.xhtml"
    sha256 := "4a65794db3a07a4ff76fbaaa751360319d14ecbc8327ead9e4101e663c73e74d"
    locator := "CJEU C-616/11 T-Mobile Austria (2014-04-09), operative part 2"
    quote := "the procedure for ordering transfers through online banking constitute payment instruments within the meaning of that provision" }

def src_337 : Source :=
  { corpusId := "eu-cj-2020-337", file := "regulations/eu/case-law/eu-cj-2020-337.xhtml"
    sha256 := "8a69f4e350c6c82b72b8163165a770adf8415bed9146d048056a7445c530b3d1"
    locator := "CJEU C-337/20 Crédit agricole (2021-09-02), operative part 1"
    quote := "precluding a payment service user from being able to trigger the liability of the provider of those services on the basis of a liability regime other than that provided for by those provisions, in the case where that user has failed to fulfil his or her obligation to notify" }

def src_287_4 : Source :=
  { corpusId := "eu-cj-2019-287", file := "regulations/eu/case-law/eu-cj-2019-287.xhtml"
    sha256 := "f54028ccaf4aebae83adff6b07fa3bbc68d7deb14fd6fa8f3a96075dc47d7f6c"
    locator := "CJEU C-287/19 DenizBank (2020-11-11), operative part 4"
    quote := "may not simply assert that it is impossible to block the payment instrument concerned or to prevent its continued use, where, in the light of the objective state of available technical knowledge, that impossibility cannot be established" }

def src_psd2_63 : Source :=
  { corpusId := "eu-psd2", file := "regulations/eu/eu-psd2.xhtml"
    sha256 := "9ca1d7e9a83b9165c453d0731dd9b1405ba3629676b9f60660dbd7c69b37d767"
    locator := "Directive 2015/2366 Art 63(1)"
    quote := "solely concern individual payment transactions not exceeding EUR 30 or which either have a spending limit of EUR 150, or store funds which do not exceed EUR 150 at any time" }

def src_428 : Source :=
  { corpusId := "eu-cj-2024-428", file := "regulations/eu/case-law/eu-cj-2024-428.html"
    sha256 := "d645135b2c289a16fdca8d6dde892158a2c454cf31132a6d0b33ec6ddb027c2a"
    locator := "CJEU C-428/24 FZ AR (2026-05-21), operative part"
    quote := "even though the law applicable to the trust and the clauses of the instrument setting up the trust prohibit that beneficiary from performing any act of enjoyment or disposal of those funds and economic resources" }

def src_375 : Source :=
  { corpusId := "eu-cj-2015-375", file := "regulations/eu/case-law/eu-cj-2015-375.xhtml"
    sha256 := "0db3a24e0d484f8ec97b28d67398897235f42fae2286eb3affbb980378e0e1cf"
    locator := "CJEU C-375/15 BAWAG (2017-01-25), operative part"
    quote := "may not be considered to have been provided on a durable medium within the meaning of those provisions, unless these two conditions are met" }

def src_351 : Source :=
  { corpusId := "eu-cj-2021-351", file := "regulations/eu/case-law/eu-cj-2021-351.xhtml"
    sha256 := "3caa721f211cd379386ec7b9b540bd9e8ee654ccf062a05bae269487e951720f"
    locator := "CJEU C-351/21 Beobank (2023-03-16), operative part"
    quote := "a payer’s payment service provider is required to provide that payer with information enabling the natural or legal person who benefited from a payment transaction debited from that payer’s account to be identified" }

/-! C-616/11: an online-banking ordering procedure is a payment instrument.
With C-409/22 this makes it likely, though not decided, that an API-key or
delegated-credential procedure agreed with the PSP for an AI agent is one
too. -/

/-! ### C-337/20 with *Veracash*: no fallback regime -/

/-- Whether any claim against the PSP survives, by regime. -/
structure Claims where
  psdRegime : Bool
  otherRegime : Bool

/-- C-337/20: when notification failed, the PSD regime is lost (Art 71 /
*Veracash*) and no other liability regime (e.g. general contract or tort) is
available to the user either. -/
def claims (notificationFailed : Bool) : Claims :=
  if notificationFailed then ⟨false, false⟩ else ⟨true, true⟩

theorem late_notice_no_fallback : claims true = ⟨false, false⟩ := rfl

/-! ### PSD2 Art 63 with C-287/19: low-value instruments -/

/-- EUR cents. -/
structure Instrument where
  perTxCap : Option Nat
  spendingLimit : Option Nat
  storedMax : Option Nat
  /-- Objectively impossible to block (C-287/19 op. 4: not mere assertion). -/
  objectivelyUnblockable : Determination Bool
  /-- Used anonymously, or PSP intrinsically unable to prove authorisation. -/
  anonymousOrUnprovable : Determination Bool

def lowValue (i : Instrument) : Bool :=
  (match i.perTxCap with | some c => decide (c ≤ 3000) | none => false)
  || (match i.spendingLimit with | some c => decide (c ≤ 15000) | none => false)
  || (match i.storedMax with | some c => decide (c ≤ 15000) | none => false)

/-- Art 63(1)(b): the PSP may contract out of Arts 72, 73, 74(1), (3)
(refund and liability caps) for a low-value instrument used anonymously or
where it cannot intrinsically prove authorisation. -/
def mayDisapplyRefundRights (i : Instrument) : Bool :=
  lowValue i && i.anonymousOrUnprovable.value

/-- **For disola.** An agent credential with a EUR 150 spending limit (a
typical small mandate) is a low-value instrument. If, in addition, the PSP
cannot intrinsically prove which transactions were authorised, it may agree
with the principal that refund rights do not apply. Small mandates can make
the principal *less* protected, not more. Whether a disola-style credential
is an "instrument" at all depends on C-409/22 (above). -/
theorem small_mandate_can_lose_refund_rights :
    mayDisapplyRefundRights
      { perTxCap := none, spendingLimit := some 15000, storedMax := none,
        objectivelyUnblockable := ⟨false, "x"⟩, anonymousOrUnprovable := ⟨true, "x"⟩ } = true := by
  decide

theorem over_150_not_low_value :
    lowValue { perTxCap := none, spendingLimit := some 15001, storedMax := none,
               objectivelyUnblockable := ⟨false, "x"⟩, anonymousOrUnprovable := ⟨true, "x"⟩ } = false := by
  decide

/-- Art 63(1)(a) needs objective impossibility of blocking, not the PSP's word
(C-287/19). disola's `revoke()` is a block, so (a) cannot be used against a
disola-style instrument. -/
def mayDisapplyNotificationDuties (i : Instrument) : Bool :=
  lowValue i && i.objectivelyUnblockable.value

/-! ### C-483/23 and C-428/24: sanctions "control" -/

/-- EU Reg 269/2014 Art 2(1) as interpreted in 2026: funds are "controlled"
by a listed person who is *able* to use, benefit from, dispose of or
influence them; a contractual or trust-law prohibition on doing so does not
change that (C-428/24). -/
def controlledByListed (ableToUseBenefitDisposeOrInfluence : Determination Bool)
    (_legallyProhibitedFromActing : Bool) : Bool :=
  ableToUseBenefitDisposeOrInfluence.value

/-- **For disola.** A mandate that forbids paying a listed person does not by
that fact stop the funds counting as controlled by a listed principal who can
still influence them. -/
theorem prohibition_does_not_negate_control (d : Determination Bool) :
    controlledByListed d true = controlledByListed d false := rfl

/-! ### C-375/15: durable medium for contract changes -/

/-- Changes sent to an online mailbox count as on a durable medium only if
both: the user can store and reproduce them unchanged, and, where the user
must visit the site to see them, the provider actively draws attention. -/
def durableMedium (storableUnchanged : Bool) (mustVisitSite : Bool) (activeAlert : Bool) : Bool :=
  storableUnchanged && (!mustVisitSite || activeAlert)

/-- A dashboard-only notice of a mandate or fee change, with no alert, fails. -/
theorem dashboard_only_fails : durableMedium true true false = false := rfl

/-! ### C-665/23 *Veracash*, operative part 3: loss split per transaction -/

def src_665_3 : Source :=
  { corpusId := "eu-cj-2023-665", file := "regulations/eu/case-law/eu-cj-2023-665.xhtml"
    sha256 := "0a2d603863f11db380b5842c73c20cf813133c085948c63c6421446c50593182"
    locator := "C-665/23, operative part 3"
    quote := "deprived of the right to obtain a refund only of the losses resulting from the transactions which he or she delayed in notifying to his or her payment service provider with intent or gross negligence" }

/-- A run of unauthorised transactions (amount, delayed-with-intent-or-gross-
negligence?). Only the culpably delayed ones are lost; the rest are
refundable. Not all-or-nothing. (Within 13 months, lost/stolen/misappropriated
instrument, no fraud: the case's premises.) -/
def refundable : List (Nat × Bool) → Nat
  | [] => 0
  | (a, culpable) :: rest => (if culpable then 0 else a) + refundable rest

/-- A compromised agent drains an account in 3 payments. The payer notified
payments 1-2 late with gross negligence and payment 3 promptly: only
payments 1-2 are lost; payment 3 is refundable. -/
theorem split_not_all_or_nothing : refundable [(100, true), (100, true), (300, false)] = 300 := rfl

theorem refundable_le_total (xs : List (Nat × Bool)) :
    refundable xs ≤ (xs.map Prod.fst).sum := by
  induction xs with
  | nil => simp [refundable]
  | cons x rest ih =>
    obtain ⟨a, c⟩ := x
    cases c <;> simp [refundable] <;> omega

/-! ### C-287/19, operative parts 2-3: contactless is a payment instrument, used anonymously -/

def src_287_3 : Source :=
  { corpusId := "eu-cj-2019-287", file := "regulations/eu/case-law/eu-cj-2019-287.xhtml"
    sha256 := "f54028ccaf4aebae83adff6b07fa3bbc68d7deb14fd6fa8f3a96075dc47d7f6c"
    locator := "C-287/19, operative part 3"
    quote := "constitutes ‘anonymous’ use of the payment instrument in question, within the meaning of that derogation provision" }

/-- Part 3 fixes one input of `mayDisapplyRefundRights`: a contactless
low-value card payment is anonymous use. By analogy only (not decided): an
agent-initiated payment without per-payment authentication of the payer is
not obviously "anonymous", since the agent is identified; this model does
not extend the holding. -/
def anonymousUse (contactlessLowValueCard : Bool) (other : Determination Bool) : Bool :=
  contactlessLowValueCard || other.value

end Disola.EU.CaseLaw
