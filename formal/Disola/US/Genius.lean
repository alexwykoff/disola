import Disola.Source
import Disola.Date

/-!
# GENIUS Act (Pub. L. 119-27, enacted 2025-07-18)

Corpus item `us-genius-act`, USLM XML of the enrolled public law.

Formalized: the definition of "payment stablecoin" (§2(22)) as a predicate
over facts that must be determined; the 1-to-1 reserve requirement (§4(a)(1)(A))
as an inequality; the interest prohibition (§4(a)(11)) and who it binds; the
$10B state-regime threshold (§4(c)(1), (d)); the effective-date rule (§20) and
the 3-year offer/sale prohibition date (§3(b)(1)).

Not formalized: which assets count as reserves beyond a single "eligible"
total, capital and liquidity rules (left to regulators), the public-company
rule in §4(a)(12), and everything in the implementing rulemakings, most of
which are still proposals in the corpus.
-/

namespace Disola.US.Genius

open Disola


def src_def : Source :=
  { corpusId := "us-genius-act", file := "regulations/us/us-genius-act.xml"
    sha256 := "9c7bf33496c2f65085234dbf7f5cecaa72919520912c43f9f7769264e261d282"
    locator := "Pub. L. 119-27 §2(22)(A)"
    quote := "that is, or is designed to be, used as a means of payment or settlement" }

def src_reserve : Source :=
  { corpusId := "us-genius-act", file := "regulations/us/us-genius-act.xml"
    sha256 := "9c7bf33496c2f65085234dbf7f5cecaa72919520912c43f9f7769264e261d282"
    locator := "Pub. L. 119-27 §4(a)(1)(A)"
    quote := "maintain identifiable reserves backing the outstanding payment stablecoins of the permitted payment stablecoin issuer on an at least 1 to 1 basis" }

def src_interest : Source :=
  { corpusId := "us-genius-act", file := "regulations/us/us-genius-act.xml"
    sha256 := "9c7bf33496c2f65085234dbf7f5cecaa72919520912c43f9f7769264e261d282"
    locator := "Pub. L. 119-27 §4(a)(11)"
    quote := "No permitted payment stablecoin issuer or foreign payment stablecoin issuer shall pay the holder of any payment stablecoin any form of interest or yield" }

def src_state : Source :=
  { corpusId := "us-genius-act", file := "regulations/us/us-genius-act.xml"
    sha256 := "9c7bf33496c2f65085234dbf7f5cecaa72919520912c43f9f7769264e261d282"
    locator := "Pub. L. 119-27 §4(c)(1)"
    quote := "a State qualified payment stablecoin issuer with a consolidated total outstanding issuance of not more than $10,000,000,000 may opt for regulation under a State-level regulatory regime" }

def src_effective : Source :=
  { corpusId := "us-genius-act", file := "regulations/us/us-genius-act.xml"
    sha256 := "9c7bf33496c2f65085234dbf7f5cecaa72919520912c43f9f7769264e261d282"
    locator := "Pub. L. 119-27 §20"
    quote := "shall take effect on the earlier of (1) the date that is 18 months after the date of enactment of this Act; or (2) the date that is 120 days after the date on which the primary Federal payment stablecoin regulators issue any final regulations implementing this Act" }

def src_offer : Source :=
  { corpusId := "us-genius-act", file := "regulations/us/us-genius-act.xml"
    sha256 := "9c7bf33496c2f65085234dbf7f5cecaa72919520912c43f9f7769264e261d282"
    locator := "Pub. L. 119-27 §3(b)(1)"
    quote := "beginning on the date that is 3 years after the date of enactment of this Act, it shall be unlawful for a digital asset service provider to offer or sell a payment stablecoin to a person in the United States, unless the payment stablecoin is issued by a permitted payment stablecoin issuer" }

/-! ## §2(22): what is a payment stablecoin -/

/-- Every input is a determination; "designed to be used", "reasonable
expectation" and "is a security" are legal conclusions, not facts. -/
structure Asset where
  meansOfPaymentOrSettlement : Determination Bool
  issuerObligedToRedeemFixedAmount : Determination Bool
  issuerRepresentsStableValue : Determination Bool
  isNationalCurrency : Bool
  isDeposit : Determination Bool
  isSecurity : Determination Bool

def paymentStablecoin (a : Asset) : Bool :=
  a.meansOfPaymentOrSettlement.value && a.issuerObligedToRedeemFixedAmount.value
  && a.issuerRepresentsStableValue.value
  && !a.isNationalCurrency && !a.isDeposit.value && !a.isSecurity.value

/-- A tokenized deposit is never a payment stablecoin under §2(22)(B)(ii),
whatever else is true of it. -/
theorem tokenized_deposit_excluded (a : Asset) (h : a.isDeposit.value = true) :
    paymentStablecoin a = false := by simp [paymentStablecoin, h]

/-! ## §4(a)(1)(A): reserves at least 1 to 1 -/

/-- Both in US cents. `eligibleReserves` is the total of assets in the
§4(a)(1)(A)(i)-(viii) list; deciding eligibility is outside the model. -/
def reservesOk (outstanding eligibleReserves : Nat) : Bool := outstanding ≤ eligibleReserves

/-! ## §4(a)(11): who the interest prohibition binds -/

inductive Payer where
  | permittedIssuer | foreignIssuer | thirdPartyPlatform
  deriving DecidableEq, Repr

/-- "solely in connection with the holding, use, or retention" is a
determination about why the payment is made. -/
def interestProhibited (p : Payer) (solelyForHolding : Determination Bool) : Bool :=
  (p == .permittedIssuer || p == .foreignIssuer) && solelyForHolding.value

/-- On the text, a reward paid by a third-party platform (not the issuer) is
outside §4(a)(11), even if paid solely for holding. Compare MiCA Art 50(2)-(3)
(`Disola.EU.MiCA.interest_third_party_covered`). -/
theorem third_party_reward_not_covered (d : Determination Bool) :
    interestProhibited .thirdPartyPlatform d = false := by
  simp [interestProhibited]

/-! ## §4(c)-(d): $10 billion state threshold -/

def stateThreshold : Nat := 1000000000000  -- $10,000,000,000.00 in cents

/-- §4(c)(1) "not more than" -/
def mayOptForState (outstanding : Nat) : Bool := decide (outstanding ≤ stateThreshold)
/-- §4(d)(1)-(2) "more than" -/
def mustTransitionOrStop (outstanding : Nat) : Bool := decide (outstanding > stateThreshold)

/-- The two provisions partition outstanding issuance with no gap and no
overlap; exactly $10B stays under the state option. -/
theorem state_threshold_partition (o : Nat) : mayOptForState o = !mustTransitionOrStop o := by
  unfold mayOptForState mustTransitionOrStop
  by_cases h : o ≤ stateThreshold
  · have : ¬ o > stateThreshold := by omega
    simp [h, this]
  · have : o > stateThreshold := by omega
    simp [h, this]

/-! ## §20 and §3(b)(1): dates -/

def enactment : Date := ⟨2025, 7, 18⟩

/-- §20(1): 18 months after enactment. -/
def eighteenMonths : Date := enactment.addMonths 18

theorem eighteen_months_is_2027_01_18 : eighteenMonths = ⟨2027, 1, 18⟩ := by decide

/-- §20, given the date of the first final implementing regulation (an input:
which documents count as "final regulations implementing this Act" is a
determination). Returns a day count. -/
def effectiveDays (firstFinalReg : Option Date) : Int :=
  match firstFinalReg with
  | none => eighteenMonths.toDays
  | some r => min eighteenMonths.toDays (r.toDays + 120)

/-- The earliest final rule in the corpus is Treasury's of 2026-09-30
(`us-fr-2026-19966`, an interim final rule; whether that counts as a "final
regulation" does not matter here). 120 days after it is later than 2027-01-18, so the Act
takes effect on 2027-01-18. This holds for any first final rule on or after
2026-09-20; whether an earlier one exists outside the corpus is **unverified**. -/
theorem effective_2027_01_18_given_corpus :
    effectiveDays (some ⟨2026, 9, 30⟩) = (Date.mk 2027 1 18).toDays := by decide

theorem effective_unchanged_if_first_rule_after_sep20 (r : Date)
    (h : (Date.mk 2026 9 20).toDays ≤ r.toDays) :
    effectiveDays (some r) = (Date.mk 2027 1 18).toDays := by
  have e : eighteenMonths.toDays = (Date.mk 2027 1 18).toDays := by decide
  have k : (Date.mk 2026 9 20).toDays + 120 = (Date.mk 2027 1 18).toDays := by decide
  simp only [effectiveDays, e]; omega

/-- §3(b)(1): offer/sale prohibition for non-permitted stablecoins. -/
def offerProhibitionStart : Date := enactment.addMonths 36

theorem offer_prohibition_2028_07_18 : offerProhibitionStart = ⟨2028, 7, 18⟩ := by decide

/-! ## §4(a)(1)(A)(iii): Treasury maturity, statute vs OCC rule -/

def src_tbill : Source :=
  { corpusId := "us-genius-act", file := "regulations/us/us-genius-act.xml"
    sha256 := "9c7bf33496c2f65085234dbf7f5cecaa72919520912c43f9f7769264e261d282"
    locator := "GENIUS Act §4(a)(1)(A)(iii)"
    quote := "with a remaining maturity of 93 days or less; or (II) issued with a maturity of 93 days or less" }

/-- Statute: remaining ≤ 93 OR issued ≤ 93. The OCC rule (12 CFR 15.11(b)(3))
keeps only "remaining". Since remaining maturity never exceeds original
maturity, limb (II) adds nothing, and the two tests agree on every real
instrument. -/
def statuteOk (remaining issued : Nat) : Bool := decide (remaining ≤ 93) || decide (issued ≤ 93)
def occOk (remaining : Nat) : Bool := decide (remaining ≤ 93)

theorem statute_occ_agree (remaining issued : Nat) (h : remaining ≤ issued) :
    statuteOk remaining issued = occOk remaining := by
  unfold statuteOk occOk
  by_cases h1 : remaining ≤ 93
  · simp [h1]
  · have : ¬ issued ≤ 93 := by omega
    simp [h1, this]

/-! ## §4(a)(12): non-financial public companies -/

def src_4a12 : Source :=
  { corpusId := "us-genius-act", file := "regulations/us/us-genius-act.xml"
    sha256 := "9c7bf33496c2f65085234dbf7f5cecaa72919520912c43f9f7769264e261d282"
    locator := "GENIUS Act §4(a)(12)(B)(i)"
    quote := "may not issue a payment stablecoin unless the public company obtains a unanimous vote of the Stablecoin Certification Review Committee" }

/-- Whether the company is "predominantly engaged" in financial activities
is a determination. -/
def publicCoMayIssue (isPublic : Bool) (predominantlyFinancial : Determination Bool) (unanimous : Bool) : Bool :=
  !isPublic || predominantlyFinancial.value || unanimous

/-! ## §18(a): foreign issuers -/

def src_18a3 : Source :=
  { corpusId := "us-genius-act", file := "regulations/us/us-genius-act.xml"
    sha256 := "9c7bf33496c2f65085234dbf7f5cecaa72919520912c43f9f7769264e261d282"
    locator := "GENIUS Act §18(a)(3)"
    quote := "holds reserves in a United States financial institution sufficient to meet liquidity demands of United States customers" }

structure ForeignFacts where
  comparableRegime : Bool        -- (1) Treasury comparability determination exists
  registeredWithOCC : Bool       -- (2)
  usReservesSufficient : Determination Bool  -- (3) "sufficient": a determination
  reciprocalArrangement : Bool   -- (3) exception
  sanctionedOrPMLC : Bool        -- (4)

/-- §3 prohibitions do not apply only if all four limbs hold. -/
def foreignExempt (f : ForeignFacts) : Bool :=
  f.comparableRegime && f.registeredWithOCC
    && (f.usReservesSufficient.value || f.reciprocalArrangement) && !f.sanctionedOrPMLC

/-- No Treasury comparability determination, no exemption: everything else
can be perfect. As of the corpus date there is no such determination in
the corpus (unverified whether any exists). -/
theorem no_comparability_no_exemption (f : ForeignFacts) (h : f.comparableRegime = false) :
    foreignExempt f = false := by
  simp [foreignExempt, h]

end Disola.US.Genius
