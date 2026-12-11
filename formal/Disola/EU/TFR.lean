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

end Disola.EU.TFR
