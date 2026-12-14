import Disola.Source
import Disola.Date

/-!
# UK: e-money par/redemption and interest ban; issuing qualifying stablecoin

EMRs 2011 (SI 2011/99) regs 39 and 45; Financial Services and Markets Act
2000 (Cryptoassets) Regulations 2026 (SI 2026/102): reg 1(2) commencement,
and the RAO amendments inserting art 9AZA and art 9M.

Not modelled: the FCA's stablecoin rules (CASS / CRYPTO sourcebooks: backing
assets, redemption timing, any interest restriction on qualifying stablecoin
issuers). They are rules, not in the corpus. So "UK bans stablecoin interest"
is NOT established here; only the EMRs reg 45 ban for e-money is.
-/

namespace Disola.UK.Stablecoin

open Disola

def src_emr_39 : Source :=
  { corpusId := "uk-emrs-2011", file := "regulations/uk/uk-emrs-2011.xml"
    sha256 := "1b28d13ad7ef759f2484131d37168e5d822ae0994eb77d1078755138906c5c36"
    locator := "EMRs 2011 reg 39"
    quote := "on receipt of funds, issue without delay electronic money at par value" }

def src_emr_45 : Source :=
  { corpusId := "uk-emrs-2011", file := "regulations/uk/uk-emrs-2011.xml"
    sha256 := "1b28d13ad7ef759f2484131d37168e5d822ae0994eb77d1078755138906c5c36"
    locator := "EMRs 2011 reg 45(b)"
    quote := "any other benefit related to the length of time during which an electronic money holder holds electronic money" }

def src_commence : Source :=
  { corpusId := "uk-crypto-regs-2026", file := "regulations/uk/uk-crypto-regs-2026.xml"
    sha256 := "244db9401a829f87a9c1984cc62b06bce8ac4a19b1c878b44d87651df727fde9"
    locator := "SI 2026/102 reg 1(2)"
    quote := "these Regulations come into force on 25th October 2027" }

def src_9aza : Source :=
  { corpusId := "uk-crypto-regs-2026", file := "regulations/uk/uk-crypto-regs-2026.xml"
    sha256 := "244db9401a829f87a9c1984cc62b06bce8ac4a19b1c878b44d87651df727fde9"
    locator := "RAO art 9AZA (inserted by SI 2026/102)"
    quote := "A sum is not a deposit for the purposes of article 5 (accepting deposits) if it is immediately exchanged for qualifying stablecoin." }

def src_9m_c : Source :=
  { corpusId := "uk-crypto-regs-2026", file := "regulations/uk/uk-crypto-regs-2026.xml"
    sha256 := "244db9401a829f87a9c1984cc62b06bce8ac4a19b1c878b44d87651df727fde9"
    locator := "RAO art 9M(2)(c) (inserted by SI 2026/102)"
    quote := "carries on both the following activities from an establishment in the United Kingdom" }

def src_9m_b : Source :=
  { corpusId := "uk-crypto-regs-2026", file := "regulations/uk/uk-crypto-regs-2026.xml"
    sha256 := "244db9401a829f87a9c1984cc62b06bce8ac4a19b1c878b44d87651df727fde9"
    locator := "RAO art 9M(2)(b) (inserted by SI 2026/102)"
    quote := "the qualifying stablecoin was created by, or on behalf of, A or a member of" }

/-! ## EMRs reg 39 / 45 -/

/-- Reg 39: issue and redeem at par. Amounts in minor units of the same
currency; the issuer may not discount. (Reg 40 permits disclosed redemption
fees in limited cases; that is not modelled.) -/
def issueAmount (fundsReceived : Nat) : Nat := fundsReceived

/-- Reg 45 binds "An electronic money issuer". A distributor or wallet paying a
time-linked reward out of its own pocket is outside the text of reg 45 (it
may be inside other rules). Same shape as the GENIUS Act's issuer-only ban,
unlike MiCA Art 50/40, which also binds CASPs (see `Disola.EU.MiCA`). -/
inductive Actor where
  | emoneyIssuer | distributor | thirdPartyWallet
  deriving DecidableEq, Repr

def reg45Binds : Actor → Bool
  | .emoneyIssuer => true
  | _ => false

theorem reg45_wallet_reward_outside_text : reg45Binds .thirdPartyWallet = false := by decide

/-! ## Commencement -/

def fullCommencement : Date := ⟨2027, 10, 25⟩

/-! ## RAO art 9M: who "issues" a qualifying stablecoin -/

structure IssueFacts where
  /-- (a): A offers, or arranges for another to offer, for sale or
  subscription, now or previously. -/
  offers : Determination Bool
  /-- (b): created by or on behalf of A or A's group. -/
  createdByGroup : Determination Bool
  /-- (c)(i): redemption undertaken/arranged from a UK establishment. -/
  redemptionFromUK : Determination Bool
  /-- (c)(ii): backing assets held/arranged from a UK establishment. -/
  reserveFromUK : Determination Bool

def issues (f : IssueFacts) : Bool :=
  f.offers.value && f.createdByGroup.value && f.redemptionFromUK.value && f.reserveFromUK.value

/-- All three limbs are conjunctive, and (c) needs BOTH activities from a UK
establishment. An issuer that redeems from the UK but holds reserves abroad
does not "issue" within art 9M. Whether other regulated activities (offering,
dealing, arranging) catch it is a separate question this module does not
answer. -/
theorem split_establishment_not_issuing (f : IssueFacts)
    (h : f.reserveFromUK.value = false) : issues f = false := by
  simp [issues, h]

theorem offshore_issuer_not_issuing (f : IssueFacts)
    (h : f.redemptionFromUK.value = false) : issues f = false := by
  simp [issues, h]

/-- A UK firm that offers a third party's coin is not its issuer under (b). -/
theorem distributor_not_issuing (f : IssueFacts)
    (h : f.createdByGroup.value = false) : issues f = false := by
  simp [issues, h]

/-! ## RAO art 9AZA -/

/-- "immediately exchanged" is open-textured: a determination. -/
def isDepositCarveOut (immediatelyExchanged : Determination Bool) : Bool :=
  immediatelyExchanged.value

/-! ## EMRs reg 13 (small EMI) and reg 21 (safeguarding option 1) -/

def src_emr_13_3 : Source :=
  { corpusId := "uk-emrs-2011", file := "regulations/uk/uk-emrs-2011.xml"
    sha256 := "1b28d13ad7ef759f2484131d37168e5d822ae0994eb77d1078755138906c5c36"
    locator := "EMRs 2011 reg 13(3)"
    quote := "must not generate average outstanding electronic money that exceeds 5,000,000 euro" }

def src_emr_13_4 : Source :=
  { corpusId := "uk-emrs-2011", file := "regulations/uk/uk-emrs-2011.xml"
    sha256 := "1b28d13ad7ef759f2484131d37168e5d822ae0994eb77d1078755138906c5c36"
    locator := "EMRs 2011 reg 13(4)"
    quote := "The monthly average over the period of 12 months preceding the application of the total amount of relevant payment transactions must not exceed 3,000,000 euro." }

def src_emr_13_4A : Source :=
  { corpusId := "uk-emrs-2011", file := "regulations/uk/uk-emrs-2011.xml"
    sha256 := "1b28d13ad7ef759f2484131d37168e5d822ae0994eb77d1078755138906c5c36"
    locator := "EMRs 2011 reg 13(4A)"
    quote := "The business to which the application relates must not include the provision of account information services or payment initiation services." }

def src_emr_21_2 : Source :=
  { corpusId := "uk-emrs-2011", file := "regulations/uk/uk-emrs-2011.xml"
    sha256 := "1b28d13ad7ef759f2484131d37168e5d822ae0994eb77d1078755138906c5c36"
    locator := "EMRs 2011 reg 21(2)"
    quote := "Where the institution continues to hold the relevant funds at the end of the business day following the day on which they were received it must" }

/-- Reg 13(3)-(4A) small EMI registration conditions (euro, whole units).
Governance and capital conditions in 13(5)-(10) are inputs collapsed into
`otherConditions`. -/
def smallEmiEligible (avgOutstandingEmoney avgMonthlyPayments : Nat) (aisOrPis : Bool)
    (otherConditions : Determination Bool) : Bool :=
  decide (avgOutstandingEmoney ≤ 5000000) && decide (avgMonthlyPayments ≤ 3000000) && !aisOrPis
    && otherConditions.value

/-- An e-money business that also offers payment initiation (an agent
initiating payments from users' bank accounts) cannot be a small EMI, at
any size. -/
theorem payment_initiation_excludes_small_emi (a b : Nat) (o : Determination Bool) :
    smallEmiEligible a b true o = false := by
  simp [smallEmiEligible]

/-- Reg 21(2): business days after receipt for which funds may sit
unprotected but segregated; after the end of the next business day they
must be in a safeguarding account or relevant assets. -/
def safeguardingPlacementOk (businessDaysHeld : Nat) (placed : Bool) : Bool :=
  decide (businessDaysHeld ≤ 1) || placed

end Disola.UK.Stablecoin
