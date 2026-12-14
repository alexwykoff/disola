import Disola.Source

/-!
# Reg E preauthorized transfers (12 CFR 1005.10) and remittance transfers
# (subpart B, 1005.30-1005.35)

Recurring payments an agent sets up on a consumer's account, and cross-border
consumer transfers. Business days are inputs, not computed. Whether a
stablecoin transfer is an "electronic transfer of funds" for subpart B is a
determination (not settled in the corpus).
-/

namespace Disola.US.RegERecurring

open Disola

def src_10b : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.10(b)"
    quote := "Preauthorized electronic fund transfers from a consumer's account may be authorized only by a writing signed or similarly authenticated by the consumer." }

def src_10c : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.10(c)(1)"
    quote := "by notifying the financial institution orally or in writing at least three business days before the scheduled date of the transfer" }

def src_10d : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.10(d)(1)"
    quote := "shall send the consumer written notice of the amount and date of the transfer at least 10 days before the scheduled date of transfer" }

def src_30e2 : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.30(e)(2)(i)"
    quote := "Transfer amounts, as described in § 1005.31(b)(1)(i), of $15 or less." }

def src_30f2 : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.30(f)(2)(i)"
    quote := "Provided 500 or fewer remittance transfers in the previous calendar year; and (B) Provides 500 or fewer remittance transfers in the current calendar year." }

def src_33b : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.33(b)(1)(i)"
    quote := "no later than 180 days after the disclosed date of availability of the remittance transfer" }

def src_34a : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.34(a)"
    quote := "no later than 30 minutes after the sender makes payment in connection with the remittance transfer" }

def src_35 : Source :=
  { corpusId := "us-reg-e", file := "regulations/us/us-reg-e.xml"
    sha256 := "0669a14f83f836f4086de21514f3bcd40041784e50c444b415f4d8e1909a10d0"
    locator := "12 CFR 1005.35"
    quote := "A remittance transfer provider is liable for any violation of this subpart by an agent when such agent acts for the provider." }

/-! ## 1005.10: preauthorized transfers -/

/-- (b): authorization must be by the consumer's own signed or similarly
authenticated writing. An agent's say-so is not the consumer's
authentication; whether a click in the agent's app "similarly
authenticates" is a determination. -/
def validRecurringAuth (consumerAuthenticated : Determination Bool) : Bool :=
  consumerAuthenticated.value

/-- (c)(1): stop-payment notice is timely if given ≥ 3 business days before. -/
def stopPaymentTimely (businessDaysBefore : Nat) : Bool := decide (businessDaysBefore ≥ 3)

/-- (d)(1)-(2): a varying amount needs ≥ 10 days' written notice, unless the
consumer chose range-only notice and the amount is inside the range (or
within the agreed difference from the last transfer). Cents. -/
def varyingNoticeNeeded (prev amount : Nat) (rangeOption : Option (Nat × Nat)) : Bool :=
  amount != prev &&
    match rangeOption with
    | none => true
    | some (lo, hi) => !(decide (lo ≤ amount) && decide (amount ≤ hi))

/-- An agent that pays a variable bill every month (a different amount each
time) triggers the 10-day written-notice duty every month unless the
consumer opted for range notices. Same-day "just pay what's due" is not
compatible with a preauthorized transfer under (d) without that option. -/
theorem variable_bill_needs_notice : varyingNoticeNeeded 4200 4350 none = true := by decide
theorem inside_range_no_notice : varyingNoticeNeeded 4200 4350 (some (4000, 5000)) = false := by decide

/-! ## Subpart B: remittance transfers -/

/-- (e)(2)(i): $15 or less excluded. Cents. -/
def coveredAmount (cents : Nat) : Bool := decide (cents > 1500)

/-- (f)(2)(i): safe harbor needs ≤ 500 in BOTH the previous and current year.
(f)(2)(ii) gives up to six months to comply after crossing; not modelled. -/
def isProvider (normalCourse : Determination Bool) (prevYear curYear : Nat) : Bool :=
  normalCourse.value && !(decide (prevYear ≤ 500) && decide (curYear ≤ 500))

theorem safe_harbor_needs_both_years : isProvider ⟨true, "x"⟩ 501 10 = true := by decide

/-- 1005.34(a): cancellation window, minutes after payment, if not yet picked
up/deposited. 1005.34(b): refund within 3 business days. -/
def cancellable (minutesAfterPayment : Nat) (alreadyDelivered : Bool) : Bool :=
  decide (minutesAfterPayment ≤ 30) && !alreadyDelivered

/-- An instant on-chain transfer is "deposited into an account of the
designated recipient" within seconds (if a wallet counts as such an
account: a determination), so the 30-minute right is empty in practice. -/
theorem instant_settlement_kills_cancellation : cancellable 1 true = false := by decide

/-- 1005.33(b)(1)(i): error notice ≤ 180 days after the disclosed availability
date; (c)(1): determine within 90 days of notice. -/
def errorNoticeTimely (daysAfterAvailability : Nat) : Bool := decide (daysAfterAvailability ≤ 180)

/-- 1005.35: provider liability for agents. Encoded as: if the agent acting
for the provider violated, the provider is liable. -/
def providerLiable (agentViolated actingForProvider : Bool) : Bool := agentViolated && actingForProvider

end Disola.US.RegERecurring
