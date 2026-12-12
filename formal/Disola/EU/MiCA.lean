import Disola.Source
import Disola.US.Genius

/-!
# MiCA (Regulation (EU) 2023/1114): e-money tokens and the means-of-exchange cap

Corpus item `eu-mica`. Quotes are checked against the consolidated text as of
2024-01-09 (not authentic; the Official Journal original is), because Art 58(3)
and the Art 23 wording were read there.

Formalized: the EMT / ART definitions (Art 3(1)(6)-(7)) as a classification;
Art 49(4) redemption at par at any time; Art 50 interest prohibition and its
reach to third parties; Art 23(1) thresholds and their extension to
non-EU-currency EMTs by Art 58(3).

Not formalized: authorisation (Art 48), reserve rules (Arts 36-38, 58(1)),
"significant" classification (Arts 43, 56) and all of the level 2 acts.
-/

namespace Disola.EU.MiCA

open Disola

def src_emt : Source :=
  { corpusId := "eu-mica", file := "regulations/eu/eu-mica.consolidated.xhtml"
    sha256 := "078da6ed766fe117be60ff63536f25101ec21f2dec175394eef7bf82c02ffe19"
    locator := "Reg (EU) 2023/1114 Art 3(1)(7)"
    quote := "‘e-money token’ means a type of crypto-asset that purports to maintain a stable value by referencing the value of one official currency" }

def src_49_4 : Source :=
  { corpusId := "eu-mica", file := "regulations/eu/eu-mica.consolidated.xhtml"
    sha256 := "078da6ed766fe117be60ff63536f25101ec21f2dec175394eef7bf82c02ffe19"
    locator := "Reg (EU) 2023/1114 Art 49(4)"
    quote := "Upon request by a holder of an e-money token, the issuer of that e-money token shall redeem it, at any time and at par value" }

def src_50 : Source :=
  { corpusId := "eu-mica", file := "regulations/eu/eu-mica.consolidated.xhtml"
    sha256 := "078da6ed766fe117be60ff63536f25101ec21f2dec175394eef7bf82c02ffe19"
    locator := "Reg (EU) 2023/1114 Art 50(2)-(3)"
    quote := "Crypto-asset service providers shall not grant interest when providing crypto-asset services related to e-money tokens." }

def src_23 : Source :=
  { corpusId := "eu-mica", file := "regulations/eu/eu-mica.consolidated.xhtml"
    sha256 := "078da6ed766fe117be60ff63536f25101ec21f2dec175394eef7bf82c02ffe19"
    locator := "Reg (EU) 2023/1114 Art 23(1)"
    quote := "is higher than 1 million transactions and EUR 200 000 000 , respectively, the issuer shall" }

def src_58_3 : Source :=
  { corpusId := "eu-mica", file := "regulations/eu/eu-mica.consolidated.xhtml"
    sha256 := "078da6ed766fe117be60ff63536f25101ec21f2dec175394eef7bf82c02ffe19"
    locator := "Reg (EU) 2023/1114 Art 58(3)"
    quote := "Articles 22, 23 and 24(3) shall apply to e-money tokens denominated in a currency that is not an official currency of a Member State." }

/-! ## Classification -/

inductive Reference where
  | oneOfficialCurrency | otherValueOrBasket | none
  deriving DecidableEq, Repr

inductive Kind where
  | emt | art | other
  deriving DecidableEq, Repr

/-- "purports to maintain a stable value" is a determination. -/
def classify (purportsStable : Determination Bool) (r : Reference) : Kind :=
  if !purportsStable.value then .other
  else match r with
    | .oneOfficialCurrency => .emt
    | .otherValueOrBasket => .art
    | .none => .other

/-! ## Art 50: interest -/

inductive Payer where
  | issuer | casp | otherThirdParty
  deriving DecidableEq, Repr

/-- Art 50(1) issuers, 50(2) CASPs; 50(3) treats any time-linked benefit,
"directly from the issuer or from third parties", as interest. My reading is
that 50(3) defines what counts as interest for the persons in (1)-(2), and
does not by itself bind a third party that is neither. -/
def interestProhibited (p : Payer) (timeLinkedBenefit : Determination Bool) : Bool :=
  (p == .issuer || p == .casp) && timeLinkedBenefit.value

/-- **US/EU divergence.** A trading platform (a CASP in the EU) paying a
time-linked reward on a USD stablecoin: prohibited under MiCA Art 50(2),
outside GENIUS §4(a)(11). -/
theorem interest_third_party_covered :
    interestProhibited .casp ⟨true, "assumed"⟩ = true ∧
    Disola.US.Genius.interestProhibited .thirdPartyPlatform ⟨true, "assumed"⟩ = false := by
  decide

/-! ## Art 23 with Art 58(3): the means-of-exchange cap -/

/-- Quarterly daily averages within one currency area: transactions per day
and value per day (EUR, whole euros). -/
structure Usage where
  txPerDay : Nat
  eurPerDay : Nat

/-- Applies to ARTs, and by Art 58(3) to EMTs in a non-EU currency. -/
def capApplies (k : Kind) (euCurrency : Bool) : Bool :=
  k == .art || (k == .emt && !euCurrency)

/-- Trigger, my reading of "higher than 1 million transactions and EUR 200 000
000, respectively": both exceeded. -/
def triggered (u : Usage) : Bool := decide (u.txPerDay > 1000000) && decide (u.eurPerDay > 200000000)

/-- The plan in Art 23(1)(b) must keep both "below" the thresholds. -/
def planTargetMet (u : Usage) : Bool := decide (u.txPerDay < 1000000) && decide (u.eurPerDay < 200000000)

/-- **Drafting gap.** Under the both-exceeded reading, a token with 2 million
transactions a day worth EUR 100 million is not triggered, yet is not
"below" the thresholds either. And at exactly 1 million transactions the
token is neither "higher than" nor "below". -/
theorem gap_between_trigger_and_target :
    triggered ⟨2000000, 100000000⟩ = false ∧ planTargetMet ⟨2000000, 100000000⟩ = false ∧
    triggered ⟨1000000, 300000000⟩ = false ∧ planTargetMet ⟨1000000, 300000000⟩ = false := by
  decide

/-- A USD e-money token is under the cap; a EUR one is not. -/
theorem usd_emt_capped : capApplies .emt false = true ∧ capApplies .emt true = false := by decide

end Disola.EU.MiCA
