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

end Disola.EU.CaseLaw
