import Disola.Source

/-!
# OCC final rule implementing the GENIUS Act (12 CFR part 15)

91 FR 67000, published 2026-10-23, effective 2027-01-18. Text is GPO's
per-document HTML of the Federal Register (the corpus previously held a
govinfo 404 page under this id; see the batch 6 commit).

Modelled: §15.10(c)(4) interest/yield ban, §15.12(a), (c)(1), (d) redemption
timing, §15.23 self-custody software exclusion, §15.41(a)(1) de novo
minimum capital. Business days are not modelled: elapsed business days are
an input. The rule applies to OCC-supervised issuers only; state-qualified
issuers and the other regulators' rules (not in corpus) may differ.
-/

namespace Disola.US.OCCStablecoin

open Disola

def src_10c4 : Source :=
  { corpusId := "us-fr-2026-21706", file := "regulations/us/us-fr-2026-21706.htm"
    sha256 := "d067c2a5231b64fea56a1c0917e20ffe0b878bcaeb3d4dd7e09a64e82de1da6f"
    locator := "12 CFR 15.10(c)(4) (91 FR 67000)"
    quote := "Pay a payment stablecoin holder any form of interest or yield (whether in cash, tokens, or other consideration) solely in connection with the holding, use, or retention of such payment stablecoin." }

def src_12a1ii : Source :=
  { corpusId := "us-fr-2026-21706", file := "regulations/us/us-fr-2026-21706.htm"
    sha256 := "d067c2a5231b64fea56a1c0917e20ffe0b878bcaeb3d4dd7e09a64e82de1da6f"
    locator := "12 CFR 15.12(a)(1)(ii)"
    quote := "the customer has been successfully onboarded, and all other legal conditions necessary to permit redemption that complies with this part have been met" }

def src_12c1 : Source :=
  { corpusId := "us-fr-2026-21706", file := "regulations/us/us-fr-2026-21706.htm"
    sha256 := "d067c2a5231b64fea56a1c0917e20ffe0b878bcaeb3d4dd7e09a64e82de1da6f"
    locator := "12 CFR 15.12(c)(1)"
    quote := "That timely redemption may not exceed two business days following the date of the requested redemption" }

def src_12d1 : Source :=
  { corpusId := "us-fr-2026-21706", file := "regulations/us/us-fr-2026-21706.htm"
    sha256 := "d067c2a5231b64fea56a1c0917e20ffe0b878bcaeb3d4dd7e09a64e82de1da6f"
    locator := "12 CFR 15.12(d)(1)"
    quote := "in excess of 10 percent of the outstanding issuance value of any brand of payment stablecoin issued by the permitted payment stablecoin issuer in a single 24-hour period" }

def src_23 : Source :=
  { corpusId := "us-fr-2026-21706", file := "regulations/us/us-fr-2026-21706.htm"
    sha256 := "d067c2a5231b64fea56a1c0917e20ffe0b878bcaeb3d4dd7e09a64e82de1da6f"
    locator := "12 CFR 15.23"
    quote := "neither controls nor holds itself out as controlling the relevant private keys associated with covered assets and does not provide or hold itself out as providing safekeeping and custodial services for such covered assets" }

def src_41 : Source :=
  { corpusId := "us-fr-2026-21706", file := "regulations/us/us-fr-2026-21706.htm"
    sha256 := "d067c2a5231b64fea56a1c0917e20ffe0b878bcaeb3d4dd7e09a64e82de1da6f"
    locator := "12 CFR 15.41(a)(1)(i)"
    quote := "The amount specified as part of its OCC licensing or chartering conditions; or (B) $5 million." }

/-! ## §15.10(c)(4): interest or yield -/

/-- Who pays. The rule binds "A permitted payment stablecoin issuer". -/
inductive Payer where
  | issuer | affiliate | exchange | walletOrAgent
  deriving DecidableEq, Repr

/-- Banned iff the issuer pays, and the reward is "solely in connection with
the holding, use, or retention" (a determination: e.g. a reward for
providing liquidity is arguably not "solely" for holding). Whether an
affiliate payment is "indirect" issuer payment is not addressed by the
quoted text: an affiliate is modelled as outside it, and flagged. -/
def banned (p : Payer) (solelyForHoldUseRetain : Determination Bool) : Bool :=
  p == .issuer && solelyForHoldUseRetain.value

/-- Same shape and same words as the statute, §4(a)(11) (see
`Disola.US.Genius`): "holding, use, or retention" and "cash, tokens, or
other consideration" are already in the Act. (An earlier version of this
comment said the rule had widened the statute; that was wrong.) A third
party paying for holding is outside this section. -/
theorem third_party_still_outside (d : Determination Bool) :
    banned .walletOrAgent d = false ∧ banned .exchange d = false := by
  constructor <;> rfl

/-- A per-payment reward paid by the issuer for using the coin is banned
(given the "solely" determination). -/
theorem usage_reward_by_issuer_banned : banned .issuer ⟨true, "x"⟩ = true := rfl

/-! ## §15.12: redemption -/

/-- The obligation starts only when the order is received AND (where the
issuer's onboarding procedures are reasonably designed — a determination)
the customer is onboarded and other legal conditions are met. -/
def clockStarted (orderReceived onboarded : Bool) (onboardingReasonable : Determination Bool) : Bool :=
  orderReceived && (!onboardingReasonable.value || onboarded)

/-- Within time iff the clock has not started, or ≤ 2 business days have
elapsed, or the OCC granted an extension (§15.12(d)(2)-(3)). -/
def timely (started : Bool) (businessDaysElapsed : Nat) (extensionGranted : Bool) : Bool :=
  !started || decide (businessDaysElapsed ≤ 2) || extensionGranted

/-- An agent that places a redemption order for a principal who is not
onboarded with the issuer starts no clock at all (if the issuer's
onboarding is reasonable). "2 business days" protects only onboarded
holders; an agent holding coins for a principal cannot promise that
redemption window unless the principal (or the agent) is onboarded. -/
theorem no_onboarding_no_deadline (d : Nat) :
    timely (clockStarted true false ⟨true, "x"⟩) d false = true := by
  simp [timely, clockStarted]

theorem day_three_late : timely (clockStarted true true ⟨true, "x"⟩) 3 false = false := by decide

/-- §15.12(d)(1): notice to the OCC within 24 h when a 24-hour window's
redemption requests exceed 10 % of outstanding issuance of a brand.
Integer form of "in excess of 10 percent": 10·requests > outstanding. -/
def runNoticeRequired (requests24h outstanding : Nat) : Bool := decide (10 * requests24h > outstanding)

theorem exactly_ten_percent_no_notice : runNoticeRequired 10 100 = false := by decide

/-! ## §15.23: self-custody software exclusion -/

/-- The exclusion from the custody subpart needs all three: no key control,
no holding out as controlling keys, and no custody services (or holding
out). Each is a determination for a smart-contract vault with an upgrade
key or a guardian/recovery key. -/
def selfCustodyExcluded (controlsKeys holdsOutKeys providesCustody : Determination Bool) : Bool :=
  !controlsKeys.value && !holdsOutKeys.value && !providesCustody.value

/-- A provider that holds a recovery or upgrade key that counts as
"controlling the relevant private keys" loses the exclusion, however the
product is marketed. -/
theorem recovery_key_breaks_exclusion :
    selfCustodyExcluded ⟨true, "x"⟩ ⟨false, "x"⟩ ⟨false, "x"⟩ = false := rfl

/-! ## §15.41(a)(1): de novo capital (dollars) -/

def deNovoMinCapital (licensingCondition : Nat) : Nat := max licensingCondition 5000000

theorem floor_five_million (c : Nat) : 5000000 ≤ deNovoMinCapital c := by
  simp [deNovoMinCapital]; omega

/-! ## §15.11: reserve assets -/

def src_11a1iii : Source :=
  { corpusId := "us-fr-2026-21706", file := "regulations/us/us-fr-2026-21706.htm"
    sha256 := "d067c2a5231b64fea56a1c0917e20ffe0b878bcaeb3d4dd7e09a64e82de1da6f"
    locator := "12 CFR 15.11(a)(1)(iii)"
    quote := "At all times have a reserve asset value that equals or exceeds the outstanding issuance value of the permitted payment stablecoin issuer" }

def src_11a4 : Source :=
  { corpusId := "us-fr-2026-21706", file := "regulations/us/us-fr-2026-21706.htm"
    sha256 := "d067c2a5231b64fea56a1c0917e20ffe0b878bcaeb3d4dd7e09a64e82de1da6f"
    locator := "12 CFR 15.11(a)(4)"
    quote := "Only withdraw reserve assets in excess of outstanding issuance value after appropriate due diligence and confirmation that the withdrawal would not cause the reserve asset value to fall below outstanding issuance value" }

def src_11b3 : Source :=
  { corpusId := "us-fr-2026-21706", file := "regulations/us/us-fr-2026-21706.htm"
    sha256 := "d067c2a5231b64fea56a1c0917e20ffe0b878bcaeb3d4dd7e09a64e82de1da6f"
    locator := "12 CFR 15.11(b)(3)"
    quote := "Treasury bills, Treasury notes, or Treasury bonds with a remaining maturity of 93 days or less" }

/-- A subset of (b): the categories with a hard numeric test. MMF shares
(b)(6), OCC-approved assets (b)(7) and tokenized forms (b)(8) are inputs. -/
inductive Reserve where
  | cashOrFedAccount
  | demandDeposit
  | treasury (remainingMaturityDays : Nat)
  | repoBorrowedOvernight (collateralTbillMaturityDays : Nat) (overnight : Bool)
  | reverseRepo (overnight : Bool)
  | other (approvedOrEligible : Determination Bool)

def eligible : Reserve → Bool
  | .cashOrFedAccount => true
  | .demandDeposit => true
  | .treasury d => decide (d ≤ 93)
  | .repoBorrowedOvernight d o => o && decide (d ≤ 93)
  | .reverseRepo o => o
  | .other a => a.value

theorem ninety_four_day_bill_ineligible : eligible (.treasury 94) = false := by decide

/-- (a)(4) as a guard: a withdrawal is allowed only if the post-withdrawal
reserve value is still ≥ outstanding issuance (cents). -/
def mayWithdraw (reserveValue outstanding amount : Nat) : Bool :=
  decide (amount ≤ reserveValue) && decide (reserveValue - amount ≥ outstanding)

/-- Any withdrawal the guard allows keeps the (a)(1)(iii) floor. -/
theorem withdrawal_keeps_floor (r o a : Nat) (h : mayWithdraw r o a = true) : r - a ≥ o := by
  simp [mayWithdraw] at h; omega

/-! ## §15.21(b)(2)(ii): what "control" means for a custodian -/

def src_21b2ii : Source :=
  { corpusId := "us-fr-2026-21706", file := "regulations/us/us-fr-2026-21706.htm"
    sha256 := "d067c2a5231b64fea56a1c0917e20ffe0b878bcaeb3d4dd7e09a64e82de1da6f"
    locator := "12 CFR 15.21(b)(2)(ii)"
    quote := "that no other party, including the covered customer, can transfer the payment stablecoin or tokenized asset without the consent of the custodian or sub-custodian, as applicable" }

/-- A party has custody-style control iff every transfer path needs its
consent. Paths are modelled as the set of parties who can move funds
alone; control = no one else can. -/
def hasControl (party : Nat) (canMoveAlone : List Nat) : Bool :=
  canMoveAlone.all (· == party)

/-- `MandateVault` (since 2026-12-14): two keys can move funds alone, the
agent (`pay`, within the mandate) and the principal (`withdraw`, any amount,
any time; see `Disola.Contract.principal_recovers_after_revoke`). Neither
meets this control test, because the other can transfer without its
consent. So an operator of the agent key (disola or a solver) does not have
custody-style control on these facts.

Before the fix the contract had no withdraw, only the agent key could move
funds, and whoever held it met the test, which put the self-custody
exclusion (§15.23) out of reach. The fix changes that result; this is a
model reading, not legal advice. It applies the test by analogy: §15.21
binds OCC-regulated custodians, and whether the vault's native-token
balance is a "covered asset" is a determination. -/
theorem vault_no_single_key_controls :
    hasControl 1 [1, 0] = false ∧ hasControl 0 [1, 0] = false := by decide

/-- The pre-fix contract, for the record: agent key alone could move funds. -/
theorem prefix_vault_agent_key_controlled : hasControl 1 [1] = true ∧ hasControl 0 [1] = false := by decide

/-! ## §15.30: approval timing -/

def src_30b5 : Source :=
  { corpusId := "us-fr-2026-21706", file := "regulations/us/us-fr-2026-21706.htm"
    sha256 := "d067c2a5231b64fea56a1c0917e20ffe0b878bcaeb3d4dd7e09a64e82de1da6f"
    locator := "12 CFR 15.30(b)(5)"
    quote := "is deemed approved by the OCC as of the 120th day after the substantially complete application is received by the OCC" }

/-- Days after the application became substantially complete; approved by
default at day 120 unless denied before it. -/
def deemedApproved (daysSinceComplete : Nat) (deniedBefore : Bool) : Bool :=
  decide (daysSinceComplete ≥ 120) && !deniedBefore

end Disola.US.OCCStablecoin
