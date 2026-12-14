import Disola.Source
import Disola.US.TravelRule

/-!
# EU Transfer of Funds Regulation 2023/1113, Article 14 (crypto-asset transfers)

Corpus item `eu-tfr`, original Official Journal text (authentic), CELEX
32023R1113. Cellar served no English consolidated version.

Formalized: Art 14(1)-(2) information duties of the originator's CASP, and the
Art 14(5) self-hosted-address rules, including the EUR 1,000 trigger.

Not formalized: Art 14(3) unique identifier for non-DLT transfers, (4) timing,
(6)-(7) verification, the beneficiary-side duties (Art 16 onward), and the
meaning of "adequate measures", which stays a `Determination`.
-/

namespace Disola.EU.TFR

open Disola

def src_14_1 : Source :=
  { corpusId := "eu-tfr", file := "regulations/eu/eu-tfr.xhtml"
    sha256 := "2d662c058f4675dbdaa205850940950175b5f7af48d6dee6b6a8bfd26d12f001"
    locator := "Reg (EU) 2023/1113 Art 14(1)"
    quote := "The crypto-asset service provider of the originator shall ensure that transfers of crypto-assets are accompanied by the following information on the originator" }

def src_14_5 : Source :=
  { corpusId := "eu-tfr", file := "regulations/eu/eu-tfr.xhtml"
    sha256 := "2d662c058f4675dbdaa205850940950175b5f7af48d6dee6b6a8bfd26d12f001"
    locator := "Reg (EU) 2023/1113 Art 14(5), second subparagraph"
    quote := "in the case of a transfer of an amount exceeding EUR 1 000 to a self-hosted address, the crypto-asset service provider of the originator shall take adequate measures to assess whether that address is owned or controlled by the originator" }

structure Transfer where
  /-- Value in euro cents, supplied by the caller (valuation not modelled). -/
  eurValue : Nat
  toSelfHosted : Bool

structure Duties where
  /-- Art 14(1)-(2): originator and beneficiary information accompanies the transfer. -/
  accompanyInfo : Bool
  /-- Art 14(5) first subpara: obtain and hold the information. -/
  obtainAndHold : Bool
  /-- Art 14(5) second subpara: assess ownership/control of the address. -/
  assessOwnership : Bool
  deriving DecidableEq, Repr

/-- My reading: Art 14(1)-(2) has no amount threshold; 14(5) adds duties for
self-hosted addresses, the second only strictly above EUR 1,000. -/
def duties (t : Transfer) : Duties :=
  { accompanyInfo := true
    obtainAndHold := t.toSelfHosted
    assessOwnership := t.toSelfHosted && decide (t.eurValue > 100000) }

theorem info_required_at_any_amount (t : Transfer) : (duties t).accompanyInfo = true := rfl

/-- Boundary: exactly EUR 1,000.00 does not trigger the ownership assessment
("exceeding"). Contrast the US "$3,000 or more". -/
theorem exactly_1000_no_assessment :
    (duties ⟨100000, true⟩).assessOwnership = false := by decide

theorem above_1000_assessment :
    (duties ⟨100001, true⟩).assessOwnership = true := by decide

/-- **Cross-jurisdiction gap.** A one-cent transfer: the EU originator's CASP
must attach originator information; the US transmittor's institution need not.
A single "travel rule" switch in disola cannot satisfy both. This compares the
two models only; it does not settle whether either rule reaches a given
disola flow. -/
theorem eu_us_threshold_gap :
    (duties ⟨1, false⟩).accompanyInfo = true ∧
    Disola.US.TravelRule.requiredFields 1 false = [] := by
  decide

/-! ## Beneficiary side: Arts 16-17 -/

def src_16_2 : Source :=
  { corpusId := "eu-tfr", file := "regulations/eu/eu-tfr.xhtml"
    sha256 := "2d662c058f4675dbdaa205850940950175b5f7af48d6dee6b6a8bfd26d12f001"
    locator := "Reg 2023/1113 Art 16(2)"
    quote := "in the case of a transfer of an amount exceeding EUR 1 000 from a self-hosted address, the crypto-asset service provider of the beneficiary shall take adequate measures to assess whether that address is owned or controlled by the beneficiary" }

def src_17_1 : Source :=
  { corpusId := "eu-tfr", file := "regulations/eu/eu-tfr.xhtml"
    sha256 := "2d662c058f4675dbdaa205850940950175b5f7af48d6dee6b6a8bfd26d12f001"
    locator := "Reg 2023/1113 Art 17(1)"
    quote := "reject the transfer or return the transferred crypto-assets to the originator’s crypto-asset account; or (b) request the required information on the originator and the beneficiary before making the crypto-assets available to the beneficiary" }

inductive Action where
  | release | rejectOrReturn | requestThenHold
  deriving DecidableEq, Repr

/-- Art 17(1) once the beneficiary CASP is aware information is missing:
releasing first is not one of the options. -/
def allowedOnMissing : Action → Bool
  | .release => false
  | _ => true

/-- Duties on an incoming transfer to a CASP client. Amount in euro cents. -/
structure Incoming where
  fromSelfHosted : Bool
  amountCents : Nat
  infoComplete : Bool

/-- Art 16(2): ownership assessment of the sending self-hosted address only
above EUR 1,000 ("exceeding"). -/
def ownershipCheckNeeded (i : Incoming) : Bool := i.fromSelfHosted && decide (i.amountCents > 100000)

/-- An agent paying a merchant's CASP account from a self-hosted wallet:
at EUR 1,000.00 exactly no ownership check; one cent more and the
merchant's CASP must assess whether the address belongs to the
beneficiary, which it normally will not, since the payer is the agent.
How that assessment ends is a determination the TFR leaves open. Note the
literal text asks whether the *sending* address is controlled by the
*beneficiary*; on an incoming payment that is the CASP's own client, which
reads like a drafting slip for "originator". EBA guidelines (not in the
corpus) may settle it; unverified. -/
theorem self_hosted_boundary :
    ownershipCheckNeeded ⟨true, 100000, true⟩ = false ∧ ownershipCheckNeeded ⟨true, 100001, true⟩ = true := by
  decide

end Disola.EU.TFR
