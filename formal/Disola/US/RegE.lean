import Disola.Source

/-!
# Regulation E (12 CFR Part 1005): unauthorized transfers and consumer liability

Corpus item `us-reg-e`, eCFR XML up to date as of 2026-12-09.

Formalized:
* §1005.2(m), the definition of "unauthorized electronic fund transfer", with
  its three exclusions, and Official Interpretation comment 2(m)-2 (person who
  exceeds the authority given).
* §1005.6(b)(1)-(3) and (6), the caps on consumer liability.

Not formalized: §1005.6(a) preconditions (disclosures, accepted access device)
beyond a single boolean; (b)(4) extension of time ("reasonable period") beyond a
`Determination`; (b)(5) what counts as notice; §1005.11 error resolution;
coverage (§1005.3) and the definition of "account". Whether Reg E reaches a
stablecoin wallet at all is **assumed, not established**: the corpus thread
found the CFPB withdrew its proposal to extend it there (see `regulations/`).
-/

namespace Disola.US.RegE

open Disola

def src_2m : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.2(m)(1)"
    quote := "By a person who was furnished the access device to the consumer's account by the consumer, unless the consumer has notified the financial institution that transfers by that person are no longer authorized" }

def src_2m_comment2 : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "Supplement I to Part 1005, comment 2(m)-2"
    quote := "If a consumer furnishes an access device and grants authority to make transfers to a person (such as a family member or co-worker) who exceeds the authority given, the consumer is fully liable for the transfers unless the consumer has notified the financial institution that transfers by that person are no longer authorized." }

def src_6b1 : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.6(b)(1)"
    quote := "the consumer's liability shall not exceed the lesser of $50 or the amount of unauthorized transfers that occur before notice to the financial institution" }

def src_6b2 : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.6(b)(2)"
    quote := "the consumer's liability shall not exceed the lesser of $500 or the sum of" }

def src_6b3 : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.6(b)(3)"
    quote := "When an access device is involved in the unauthorized transfer, the consumer may be liable for other amounts set forth in paragraphs (b)(1) or (b)(2) of this section, as applicable." }

/-! ## §1005.2(m): is the transfer "unauthorized"? -/

/-- Facts about who initiated an EFT. Fields marked `Determination` are legal
judgments the text does not define mechanically. -/
structure Initiation where
  /-- Initiated by the consumer personally. -/
  byConsumer : Bool
  /-- "without actual authority": agency-law question. -/
  actualAuthority : Determination Bool
  /-- "from which the consumer receives no benefit": factual/legal question. -/
  consumerBenefit : Determination Bool
  /-- (m)(1): initiator was furnished the access device by the consumer.
  Comment 2(m)-3 says a device obtained "through fraud or robbery" does not
  count as furnished; that judgment is folded into this input. -/
  furnishedByConsumer : Bool
  /-- (m)(1): consumer told the *financial institution* that transfers by that
  person are no longer authorized. Revoking inside disola is not this. -/
  notifiedInstitution : Bool
  /-- (m)(2) -/
  fraudByConsumerOrInConcert : Determination Bool
  /-- (m)(3) -/
  byInstitutionOrEmployee : Bool

/-- §1005.2(m), as I read it: the base definition minus the three exclusions. -/
def unauthorized (i : Initiation) : Bool :=
  !i.byConsumer && !i.actualAuthority.value && !i.consumerBenefit.value
  && !(i.furnishedByConsumer && !i.notifiedInstitution)
  && !i.fraudByConsumerOrInConcert.value
  && !i.byInstitutionOrEmployee

/-- **The agent case.** If the consumer gave the agent the access device and has
not notified the financial institution, no transfer the agent initiates is an
"unauthorized EFT", whatever the agent did and whether or not it stayed inside
its mandate. Comment 2(m)-2 states the consequence: "the consumer is fully
liable". Proved from the definition above. -/
theorem furnished_not_notified_not_unauthorized (i : Initiation)
    (hf : i.furnishedByConsumer = true) (hn : i.notifiedInstitution = false) :
    unauthorized i = false := by
  simp [unauthorized, hf, hn]

/-- Notifying the institution is the only lever in (m)(1): once notified, a
furnished-device transfer *can* be unauthorized (given the other facts). -/
theorem notified_can_be_unauthorized :
    ∃ i : Initiation, i.furnishedByConsumer = true ∧ i.notifiedInstitution = true
      ∧ unauthorized i = true :=
  ⟨{ byConsumer := false, actualAuthority := ⟨false, "example"⟩,
     consumerBenefit := ⟨false, "example"⟩, furnishedByConsumer := true,
     notifiedInstitution := true, fraudByConsumerOrInConcert := ⟨false, "example"⟩,
     byInstitutionOrEmployee := false }, rfl, rfl, rfl⟩

/-! ## §1005.6(b): caps on consumer liability for an unauthorized transfer -/

/-- Facts for one unauthorized transfer or series. Amounts in US cents. -/
structure LossFacts where
  /-- An access device was lost or stolen ((b)(1)-(2) apply). -/
  accessDeviceInvolved : Bool
  /-- Consumer notified within two business days after learning of the loss.
  The (b)(4) extension to "a reasonable period" is a judgment and is assumed
  already applied to this input. -/
  timelyNotice : Determination Bool
  /-- Unauthorized transfers before the close of the two business days.
  Interpretation: includes transfers before the consumer learned of the loss. -/
  withinTwoDays : Nat
  /-- Unauthorized transfers after the two business days and before notice. -/
  afterTwoDaysBeforeNotice : Nat
  /-- (b)(2)(ii): institution establishes these would not have occurred with
  timely notice. -/
  institutionEstablishesLate : Determination Bool
  /-- (b)(3): transfers after the 60 days following the statement and before
  notice, that the institution establishes timely reporting would have
  prevented. Zero if the statement was reported in time. -/
  afterSixtyDaysEstablished : Nat
  /-- (b)(6): lower cap under state law or the account agreement, if any. -/
  lowerCap : Option Nat

/-- Cap under (b)(1)/(b)(2) only. -/
def capDevice (f : LossFacts) : Nat :=
  if f.timelyNotice.value then
    min 5000 (f.withinTwoDays + f.afterTwoDaysBeforeNotice)
  else
    min 50000 (min 5000 f.withinTwoDays
      + (if f.institutionEstablishesLate.value then f.afterTwoDaysBeforeNotice else 0))

/-- §1005.6(b), combined. Interpretation: (b)(3) amounts are added to the
(b)(1)/(b)(2) amount when a device is involved ("may be liable for other
amounts"), and (b)(6) then takes the minimum. -/
def maxLiability (f : LossFacts) : Nat :=
  let base := (if f.accessDeviceInvolved then capDevice f else 0) + f.afterSixtyDaysEstablished
  match f.lowerCap with
  | some c => min base c
  | none => base

theorem cap_timely_le_50_dollars (f : LossFacts) (h : f.timelyNotice.value = true) :
    capDevice f ≤ 5000 := by
  simp only [capDevice, h, ite_true]; exact Nat.min_le_left _ _

theorem cap_device_le_500_dollars (f : LossFacts) : capDevice f ≤ 50000 := by
  unfold capDevice
  split
  · exact Nat.le_trans (Nat.min_le_left _ _) (by decide)
  · exact Nat.min_le_left _ _

/-- With no statement failure and no state-law cap, liability is at most $500. -/
theorem max_le_500_without_statement_failure (f : LossFacts)
    (h0 : f.afterSixtyDaysEstablished = 0) (hc : f.lowerCap = none) :
    maxLiability f ≤ 50000 := by
  simp only [maxLiability, h0, hc, Nat.add_zero]
  split
  · exact cap_device_le_500_dollars f
  · decide

/-- **The "$500 cap" is not a cap.** Once the 60-day statement rule in (b)(3)
is missed, no fixed bound on consumer liability exists under §1005.6. -/
theorem no_fixed_cap_after_statement_failure :
    ∀ n : Nat, ∃ f : LossFacts, maxLiability f > n := by
  intro n
  refine ⟨{ accessDeviceInvolved := false, timelyNotice := ⟨true, "example"⟩,
            withinTwoDays := 0, afterTwoDaysBeforeNotice := 0,
            institutionEstablishesLate := ⟨false, "example"⟩,
            afterSixtyDaysEstablished := n + 1, lowerCap := none }, ?_⟩
  simp [maxLiability]

/-- A state-law or contractual cap is always respected. -/
theorem lower_cap_respected (f : LossFacts) (c : Nat) (h : f.lowerCap = some c) :
    maxLiability f ≤ c := by
  simp only [maxLiability, h]; exact Nat.min_le_right _ _

end Disola.US.RegE
