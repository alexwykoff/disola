import Disola.Source

/-!
# UCC Article 4A: who bears an unauthorized wire (Delaware enactment)

6 Del. C. §§ 4A-108, 4A-201 to 4A-206, 4A-211, 4A-505, as amended by
84 Del. Laws c. 174 (the 2022 UCC amendments). Delaware is used because it is
the enactment in the corpus; other states' texts may differ, notably where
they have not adopted the 2022 amendments (unverified state by state).

Scope (4A-108): Article 4A does not apply to a funds transfer any part of
which is governed by the EFTA. A consumer's account-to-account transfer is
Reg E (`Disola.US.RegE`, `Disola.US.RegEErrors`); a business wire is 4A.
Which regime governs a given agent-initiated stablecoin or bank transfer is a
legal question this file does not decide.

What is modelled is the loss-allocation chain for an order issued in the
customer's name that the customer did not authorize:
202(a) authorized? → 202(b) effective anyway (verified) → 203(a)(2) customer
escapes by proving who did not cause it → 204 refund and interest → 505 the
one-year bar. Plus 201 (what counts as a security procedure), 206 (a relay is
the sender's agent) and 211 (cancellation).

Open-textured inputs (`Determination`): whether a person "authorized the
order or is otherwise bound by it under the law of agency"; commercial
reasonableness (202(c) says it is a question of law for the court); good
faith; whether an order was "caused, directly or indirectly" by an entrusted
person; "ordinary care"; "reasonable time"; "reasonable opportunity to act".
-/

namespace Disola.US.UCC4A

open Disola

def src_108a : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc01.html"
    sha256 := "55de5ee637e3fafcb00e8128df55354aa5d2e52508f6381e5505892fb4f744ea"
    locator := "6 Del. C. § 4A-108(a)"
    quote := "this Article does not apply to a funds transfer any part of which is governed by the Electronic Fund Transfer Act" }

def src_201 : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-201, last sentence"
    quote := "requiring a payment order to be sent from a known email address, IP address, or telephone number is not by itself a security procedure" }

def src_202a : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-202(a)"
    quote := "is the authorized order of the person identified as sender if that person authorized the order or is otherwise bound by it under the law of agency" }

def src_202b : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-202(b)"
    quote := "is effective as the order of the customer, whether or not authorized, if (i) the security procedure is a commercially reasonable method of providing security against unauthorized payment orders" }

def src_202b_restrict : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-202(b)(ii)"
    quote := "any agreement or instruction of the customer, evidenced by a record, restricting acceptance of payment orders issued in the name of the customer" }

def src_202b_notice : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-202(b), last sentence"
    quote := "notice of which is not received at a time and in a manner affording the bank a reasonable opportunity to act on it before the payment order is accepted" }

def src_202c : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-202(c)"
    quote := "Commercial reasonableness of a security procedure is a question of law" }

def src_202f : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-202(f)"
    quote := "rights and obligations arising under this section or Section 4A-203 may not be varied by agreement" }

def src_203a2 : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-203(a)(2)"
    quote := "entrusted at any time with duties to act for the customer with respect to payment orders or the security procedure" }

def src_203a2_ii : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-203(a)(2)(ii)"
    quote := "regardless of how the information was obtained or whether the customer was at fault. Information includes any access device, computer software, or the like." }

def src_204a : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-204(a)"
    quote := "within a reasonable time not exceeding 90 days after the date the customer received notification from the bank" }

def src_204a_last : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-204(a), last sentence"
    quote := "The bank is not entitled to any recovery from the customer on account of a failure by the customer to give notification as stated in this section." }

def src_206a : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-206(a)"
    quote := "the system is deemed to be an agent of the sender for the purpose of transmitting the payment order to the bank" }

def src_206a_terms : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-206(a), second sentence"
    quote := "the terms of the payment order of the sender are those transmitted by the system" }

def src_211a : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-211(a)"
    quote := "the communication is not effective to cancel or amend the order unless the communication is verified pursuant to the security procedure or the bank agrees to the cancellation or amendment" }

def src_211c : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-211(c)"
    quote := "After a payment order has been accepted, cancellation or amendment of the order is not effective unless the receiving bank agrees or a funds-transfer system rule allows cancellation or amendment without agreement of the bank." }

def src_505 : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc05.html"
    sha256 := "54caa04ac0f365e7e0b993a08efcf558a38b1104b0544218c4403022f6385130"
    locator := "6 Del. C. § 4A-505"
    quote := "objection to the payment within one year after the notification was received by the customer" }

def src_103a1i : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc01.html"
    sha256 := "55de5ee637e3fafcb00e8128df55354aa5d2e52508f6381e5505892fb4f744ea"
    locator := "6 Del. C. § 4A-103(a)(1)(i)"
    quote := "the instruction does not state a condition to payment to the beneficiary other than time of payment" }

def src_205a1 : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-205(a)(1)"
    quote := "the error would have been detected if the receiving bank had also complied, the sender is not obliged to pay the order" }

def src_207b1 : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-207(b)(1)"
    quote := "it may rely on the number as the proper identification of the beneficiary of the order" }

def src_207c2 : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc02.html"
    sha256 := "787bcc75f52fc4cdb3df264356f2e6d370a6e2ddec14e5b5a297afae0a2422a4"
    locator := "6 Del. C. § 4A-207(c)(2)"
    quote := "satisfies the burden of proof if it proves that the originator, before the payment order was accepted, signed a record stating the information to which the notice relates." }

def src_305c : Source :=
  { corpusId := "us-de-ucc-4a", file := "regulations/us/us-de-ucc-4a.sc03.html"
    sha256 := "038e5f254a122fc108427d3966e096c6b412277f9cc2bb8b3ebbd68e43ac9ca5"
    locator := "6 Del. C. § 4A-305(c)"
    quote := "damages, including consequential damages, are recoverable to the extent provided in an express agreement of the receiving bank, evidenced by a record" }

/-! ## 4A-103: a conditional intent is not a payment order -/

/-- An instruction is a 4A payment order only if it states no condition other
than time of payment (other limbs of 103(a)(1) assumed met). An intent such
as "pay if the price is below X" or "pay once the goods are delivered" is not
one, so 4A (including 202-204) does not govern it until something turns it
into an unconditional order. Who bears the loss before that point is outside
4A. -/
inductive Condition | timeOnly | other
  deriving DecidableEq, Repr

def isPaymentOrder (conds : List Condition) : Bool := conds.all (· == .timeOnly)

theorem conditional_intent_not_order : isPaymentOrder [.timeOnly, .other] = false := by decide

/-! ## 4A-108: scope -/

/-- Simplified: the remittance-transfer carve-back in (b) is not modelled
(it brings back into 4A only remittances that are not EFTs). -/
def article4AApplies (anyPartGovernedByEFTA : Bool) : Bool := !anyPartGovernedByEFTA

/-! ## 4A-201: what a security procedure is -/

/-- The kinds of check a bank might run. Only the last two are excluded by
the text, and only "by itself". -/
inductive Check
  | code | cryptoSignature | callback | biometric
  | specimenSignatureCompare | knownEmailIpOrPhone
  deriving DecidableEq, Repr

def excludedAlone : Check → Bool
  | .specimenSignatureCompare | .knownEmailIpOrPhone => true
  | _ => false

/-- A procedure "by itself" made only of excluded checks is not a security
procedure. Whether a non-excluded mix is one still depends on there being an
agreement (not modelled: assumed). -/
def isSecurityProcedure (checks : List Check) : Bool :=
  checks.any (fun c => !excludedAlone c)

/-- An allow-list of IP addresses (e.g. "the agent's server") is not a
security procedure on its own, so 202(b) cannot shift the loss to the
customer on that basis. -/
theorem ip_allowlist_alone_not_sp : isSecurityProcedure [.knownEmailIpOrPhone] = false := by
  decide

/-! ## 4A-202: authorized, or effective anyway -/

structure Order where
  amount : Nat
  beneficiary : Nat
  deriving DecidableEq, Repr

/-- A restriction the customer gave the bank, "evidenced by a record". This
is where a principal's mandate can live in 4A: a per-order cap and an
approved-beneficiary list. `receivedInTime` is the last sentence of 202(b):
the bank need not follow a restriction it had no "reasonable opportunity to
act on" (a determination). -/
structure Restriction where
  maxAmount : Nat
  allowed : List Nat
  inRecord : Bool
  receivedInTime : Determination Bool

def Restriction.permits (r : Restriction) (o : Order) : Bool :=
  decide (o.amount ≤ r.maxAmount) && r.allowed.contains o.beneficiary

/-- The restriction binds the bank only if it is in a record and arrived in
time. -/
def Restriction.binds (r : Restriction) : Bool := r.inRecord && r.receivedInTime.value

/-- 202(b): an order the customer did not authorize is still "effective as
the order of the customer" if all hold: a security procedure was agreed; it is
commercially reasonable (question of law, 202(c)); the bank accepted in good
faith and complied with the procedure; and it complied with every binding
restriction. -/
def effectiveVerified (agreedSP : Bool) (commerciallyReasonable goodFaith : Determination Bool)
    (compliedWithSP : Bool) (rs : List Restriction) (o : Order) : Bool :=
  agreedSP && commerciallyReasonable.value && goodFaith.value && compliedWithSP &&
    rs.all (fun r => !r.binds || r.permits o)

/-- 202(a) or (b): the customer is bound. `authorized` is the agency-law
question of 202(a), a determination. -/
def customerBound (authorized : Determination Bool) (agreedSP : Bool)
    (cr gf : Determination Bool) (compliedWithSP : Bool) (rs : List Restriction) (o : Order) : Bool :=
  authorized.value || effectiveVerified agreedSP cr gf compliedWithSP rs o

/-- **Mandate limits given to the bank in a record move the loss.** If the
customer's recorded, timely restriction does not permit the order, the bank
cannot make an unauthorized order effective under 202(b), however strong its
security procedure. The loss on an out-of-mandate, unauthorized order stays
with the bank. -/
theorem outside_recorded_mandate_not_effective (sp : Bool) (cr gf : Determination Bool)
    (c : Bool) (r : Restriction) (rs : List Restriction) (o : Order)
    (hb : r.binds = true) (hp : r.permits o = false) :
    effectiveVerified sp cr gf c (r :: rs) o = false := by
  simp [effectiveVerified, hb, hp]

/-- The same limits kept only inside the agent or a contract the bank never
saw give the customer nothing under 202(b): an unrecorded restriction does not
bind. -/
theorem unrecorded_mandate_ignored (sp : Bool) (cr gf : Determination Bool) (c : Bool)
    (r : Restriction) (o : Order) (h : r.inRecord = false) :
    effectiveVerified sp cr gf c [r] o = effectiveVerified sp cr gf c [] o := by
  simp [effectiveVerified, Restriction.binds, h]

/-- But a restriction does not help when the order is authorized under agency
law: 202(a) comes first. If the customer's agent (human or the person
responsible for an AI agent; who counts is a determination) had authority or
the customer is "otherwise bound" (e.g. apparent authority), the customer
pays even for an order outside the recorded restriction. -/
theorem authority_beats_restriction (sp : Bool) (cr gf : Determination Bool) (c : Bool)
    (rs : List Restriction) (o : Order) (a : Determination Bool) (h : a.value = true) :
    customerBound a sp cr gf c rs o = true := by
  simp [customerBound, h]

/-! ## 4A-203(a)(2): the customer's escape, and why an agent key defeats it -/

/-- Who caused an unauthorized but verified order. -/
inductive Cause
  /-- Someone "entrusted at any time with duties to act for the customer with
  respect to payment orders or the security procedure". Whether an operator
  of an AI agent, or the agent's provider, falls here is a determination. -/
  | entrusted
  /-- Someone who "obtained access to transmitting facilities of the
  customer" or obtained breach information from a customer-controlled source.
  "Information includes any access device, computer software". -/
  | fromCustomerSource
  /-- Neither: e.g. a breach at the bank. -/
  | other
  deriving DecidableEq, Repr

/-- 203(a)(2): the bank may not enforce or retain payment if the customer
proves the order was not caused by an entrusted person or by a person using the
customer's facilities or information. -/
def customerEscapes (provenCause : Cause) : Bool := provenCause == .other

/-- **A leaked agent key or a compromised agent host is the customer's loss.**
Keys and agent software are an "access device, computer software, or the
like" from a source the customer controls, and fault does not matter. If the
security procedure was commercially reasonable and the bank complied, the
customer cannot use 203(a)(2). -/
theorem agent_key_leak_is_customer_loss : customerEscapes .fromCustomerSource = false := by
  decide

theorem entrusted_agent_is_customer_loss : customerEscapes .entrusted = false := by decide

/-! ## 4A-204 and 4A-505: refund, interest, and the one-year bar -/

/-- 204(a): the bank refunds what it may not retain. Interest is lost only if
the customer failed "ordinary care" to spot and report within a "reasonable
time" capped at 90 days. Days counted from the customer's receipt of the
bank's notice. -/
def refund (amount : Nat) (interest : Nat) (daysToReport : Nat)
    (ordinaryCare : Determination Bool) (reasonableDays : Determination Nat) : Nat :=
  if ordinaryCare.value && daysToReport ≤ min reasonableDays.value 90 then amount + interest
  else amount

/-- Late reporting under 204 costs interest only, never principal ("The bank
is not entitled to any recovery from the customer on account of a failure ...
to give notification"). -/
theorem late_report_keeps_principal (a i d : Nat) (oc : Determination Bool) (rd : Determination Nat) :
    a ≤ refund a i d oc rd := by
  unfold refund; split <;> omega

/-- 505: the customer must object within one year of notice, whatever 204
says. Days are calendar days; a year is taken as 365 (an assumption for leap
years). -/
def objectionTimely (daysSinceNotice : Nat) : Bool := decide (daysSinceNotice ≤ 365)

/-- Day 91 to day 365: principal still recoverable, interest gone. -/
theorem day_200_principal_only (a i : Nat) (oc : Determination Bool) (rd : Determination Nat) :
    objectionTimely 200 = true ∧ refund a i 200 oc rd = a := by
  refine ⟨by decide, ?_⟩
  unfold refund
  have : ¬ (200 ≤ min rd.value 90) := by omega
  simp [this]

/-! ## 4A-206: a relay is the sender's agent -/

/-- If a third-party communication system (an intent router or a mandate
layer sitting between the customer and the bank would be one; unverified as
applied, Fedwire excepted) transmits different terms, the terms that bind the
sender are those the system transmitted. -/
def bindingTerms (_sentBySender transmittedBySystem : Order) : Order := transmittedBySystem

/-- A relay that alters an order (bug, compromise or solver substitution)
binds the sender to the altered order as against the bank; the sender's
remedy is against the relay, outside 4A. -/
theorem relay_alteration_binds_sender (s t : Order) : bindingTerms s t = t := rfl

/-! ## 4A-205, 4A-207: errors and wrong payees -/

/-- 205(a)(1)-(2): for a wrong-beneficiary or duplicate order sent under an
error-detecting security procedure, the sender is not obliged to pay if it
proves it complied and that the bank's compliance would have caught the
error. (The overpayment case, (a)(3), excuses only the excess; not
modelled.) A mandate engine that checks payees is not that procedure unless
the bank agreed to it as one (201). -/
def senderExcused205 (senderComplied errorDetectableByBank : Bool) : Bool :=
  senderComplied && errorDetectableByBank

/-- 207(b)(1), (c)(2): when name and number point to different people the
beneficiary's bank may pay by number. A non-bank originator then is not
obliged to pay unless it had notice, provable by a signed record. So the
signed-record clause in a bank's onboarding terms decides who bears a
misdirected payment. -/
def originatorMustPay207 (originatorIsBank signedNoticeRecord otherNotice : Bool) : Bool :=
  originatorIsBank || signedNoticeRecord || otherNotice

/-- Contrast with the EU (`Disola.EU.VerificationOfPayee`): under 4A a bank
may ignore a name mismatch and pay the number; the customer's protection
depends on not having signed the notice. -/
theorem signed_notice_customer_pays : originatorMustPay207 false true false = true := by decide

/-! ## 4A-305: damages for bad execution -/

/-- Beyond interest and expenses, consequential damages from a bank's
mis-execution are recoverable only if the bank expressly agreed in a record.
An agent whose missed payment causes a downstream loss (a liquidation, a
lost trade) has no 4A claim for it by default. -/
def consequentialRecoverable (bankExpressAgreementInRecord : Bool) : Bool :=
  bankExpressAgreementInRecord

/-! ## 4A-211: cancelling -/

structure Cancel where
  verifiedBySP : Bool
  bankAgrees : Bool
  /-- "reasonable opportunity to act ... before the bank accepts" (211(b)). -/
  intime : Determination Bool
  orderAccepted : Bool

/-- 211(a)-(c), for a sender's own bank (the beneficiary-bank rules of
(c)(2) are not modelled). After acceptance only the bank's agreement (or a
system rule, not modelled) cancels. -/
def cancelEffective (c : Cancel) : Bool :=
  if c.orderAccepted then c.bankAgrees
  else (c.verifiedBySP || c.bankAgrees) && c.intime.value

/-- **Revoking a mandate does not recall an accepted wire.** Whatever the
customer's revocation says and however it is verified, once the bank has
accepted the order the cancellation needs the bank's consent. -/
theorem revoke_after_acceptance_needs_bank (v : Bool) (t : Determination Bool) :
    cancelEffective ⟨v, false, t, true⟩ = false := by
  simp [cancelEffective]

/-- And a revocation that is not itself verified under the security
procedure does not cancel even before acceptance, unless the bank agrees. -/
theorem unverified_revocation_ineffective (t : Determination Bool) :
    cancelEffective ⟨false, false, t, false⟩ = false := by
  simp [cancelEffective]

end Disola.US.UCC4A
