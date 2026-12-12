import Disola.Source
import Disola.Date

/-!
# US BSA money services businesses: who is a money transmitter, who registers

31 CFR 1010.100(ff)(5) (definition of money transmitter, with its six
"only" limitations), 1010.100(ff)(1) (dealer in foreign exchange, $1,000
per person per day), 1022.380(a)(3) (agents) and (b)(3) (180-day initial
registration). eCFR text current as of 2026-12-09 (see lock.json).

What this does NOT model: FinCEN interpretive guidance (FIN-2019-G001 on
convertible virtual currency, which is where the "unhosted wallet" and
"non-custodial" positions actually live) is not in the corpus. Every
classification input below is a `Determination`, because the rule itself
says "Whether a person is a money transmitter ... is a matter of facts and
circumstances."
-/

namespace Disola.US.MSB

open Disola

def src_mt_def : Source :=
  { corpusId := "us-bsa-general", file := "regulations/us/us-bsa-general.xml"
    sha256 := "4586f5963633a7698c42e66aeb0e0b8eb09f9c1bcb50cefcb9edd041ea6d67c8"
    locator := "31 CFR 1010.100(ff)(5)(i)"
    quote := "means the acceptance of currency, funds, or other value that substitutes for currency from one person and the transmission of currency, funds, or other value that substitutes for currency to another location or person by any means" }

def src_mt_catchall : Source :=
  { corpusId := "us-bsa-general", file := "regulations/us/us-bsa-general.xml"
    sha256 := "4586f5963633a7698c42e66aeb0e0b8eb09f9c1bcb50cefcb9edd041ea6d67c8"
    locator := "31 CFR 1010.100(ff)(5)(i)(B)"
    quote := "(B) Any other person engaged in the transfer of funds." }

def src_mt_facts : Source :=
  { corpusId := "us-bsa-general", file := "regulations/us/us-bsa-general.xml"
    sha256 := "4586f5963633a7698c42e66aeb0e0b8eb09f9c1bcb50cefcb9edd041ea6d67c8"
    locator := "31 CFR 1010.100(ff)(5)(ii)"
    quote := "Whether a person is a money transmitter as described in this section is a matter of facts and circumstances. The term" }

def src_mt_processor : Source :=
  { corpusId := "us-bsa-general", file := "regulations/us/us-bsa-general.xml"
    sha256 := "4586f5963633a7698c42e66aeb0e0b8eb09f9c1bcb50cefcb9edd041ea6d67c8"
    locator := "31 CFR 1010.100(ff)(5)(ii)(B)"
    quote := "Acts as a payment processor to facilitate the purchase of, or payment of a bill for, a good or service through a clearance and settlement system by agreement with the creditor or seller" }

def src_mt_integral : Source :=
  { corpusId := "us-bsa-general", file := "regulations/us/us-bsa-general.xml"
    sha256 := "4586f5963633a7698c42e66aeb0e0b8eb09f9c1bcb50cefcb9edd041ea6d67c8"
    locator := "31 CFR 1010.100(ff)(5)(ii)(F)"
    quote := "Accepts and transmits funds only integral to the sale of goods or the provision of services, other than money transmission services, by the person who is accepting and transmitting the funds" }

def src_fx_dealer : Source :=
  { corpusId := "us-bsa-general", file := "regulations/us/us-bsa-general.xml"
    sha256 := "4586f5963633a7698c42e66aeb0e0b8eb09f9c1bcb50cefcb9edd041ea6d67c8"
    locator := "31 CFR 1010.100(ff)(1)"
    quote := "in an amount greater than $1,000 for any other person on any day in one or more transactions" }

def src_reg_agents : Source :=
  { corpusId := "us-bsa-msb", file := "regulations/us/us-bsa-msb.xml"
    sha256 := "fcd9c98d465b17ab3d88435373f0552b82d3bc6d9719a24702a892de27bfe627"
    locator := "31 CFR 1022.380(a)(3)"
    quote := "is not required to register under this section, but a money services business that engages in activities described in" }

def src_reg_due : Source :=
  { corpusId := "us-bsa-msb", file := "regulations/us/us-bsa-msb.xml"
    sha256 := "fcd9c98d465b17ab3d88435373f0552b82d3bc6d9719a24702a892de27bfe627"
    locator := "31 CFR 1022.380(b)(3)"
    quote := "The registration form for the initial registration period must be filed on or before the end of the 180-day period beginning on the day following the date the business is established." }

/-! ## Money transmitter (1010.100(ff)(5)) -/

/-- The six limitations in (ff)(5)(ii)(A)-(F). Each applies only if the person
"only" does that thing; whether that is so is part of the determination. -/
inductive Limitation where
  | networkAccess | paymentProcessor | clearingSettlement
  | armoredCar | prepaidAccess | integralToSale
  deriving DecidableEq, Repr

structure MTFacts where
  /-- (i)(A) first limb: accepts value from one person. -/
  acceptsValue : Determination Bool
  /-- (i)(A) second limb: transmits value to another location or person. -/
  transmitsValue : Determination Bool
  /-- (i)(B): "Any other person engaged in the transfer of funds." -/
  engagedInTransfer : Determination Bool
  /-- A limitation that applies, if the person *only* does that. -/
  limitation : Determination (Option Limitation)

def isMoneyTransmitter (f : MTFacts) : Bool :=
  f.limitation.value.isNone &&
    ((f.acceptsValue.value && f.transmitsValue.value) || f.engagedInTransfer.value)

/-- Not taking custody ("accepts" = false) does not by itself take a person out
of the definition: limb (B) is independent of acceptance. Any argument that a
non-custodial agent operator is not a money transmitter has to win on (B) or
on a limitation, and that is guidance-dependent (not in corpus). -/
theorem no_acceptance_insufficient :
    ∃ f : MTFacts, f.acceptsValue.value = false ∧ isMoneyTransmitter f = true :=
  ⟨{ acceptsValue := ⟨false, "x"⟩, transmitsValue := ⟨false, "x"⟩,
     engagedInTransfer := ⟨true, "x"⟩, limitation := ⟨none, "x"⟩ }, rfl, rfl⟩

/-- Under this model, not accepting value AND not being "engaged in the
transfer of funds" does exclude the person. The second input carries all
the weight. -/
theorem neither_limb_not_mt (f : MTFacts)
    (h1 : f.acceptsValue.value = false) (h2 : f.engagedInTransfer.value = false) :
    isMoneyTransmitter f = false := by
  simp [isMoneyTransmitter, h1, h2]

/-- Any applicable limitation excludes, regardless of the limbs. -/
theorem limitation_excludes (f : MTFacts) (l : Limitation)
    (h : f.limitation.value = some l) : isMoneyTransmitter f = false := by
  simp [isMoneyTransmitter, h]

/-! ## Dealer in foreign exchange (1010.100(ff)(1)) -/

/-- Cents exchanged for one other person on one day. "greater than $1,000":
strict. Daily aggregation across "one or more transactions" is the input's job. -/
def isFxDealerForDay (centsForPersonOnDay : Nat) : Bool := decide (centsForPersonOnDay > 100000)

theorem exactly_1000_not_dealer : isFxDealerForDay 100000 = false := by decide
theorem one_cent_over_is_dealer : isFxDealerForDay 100001 = true := by decide

/-! ## Registration (1022.380) -/

/-- (a)(3): a person that is an MSB *solely* as agent of another MSB need not
register; one that also acts on its own behalf must. -/
def mustRegister (isMsb soleAgent ownBehalfToo : Bool) : Bool :=
  isMsb && (!soleAgent || ownBehalfToo)

theorem agent_also_own_behalf_must_register : mustRegister true true true = true := by decide
theorem pure_agent_exempt : mustRegister true true false = false := by decide

/-- (b)(3): the 180-day period begins the day after establishment, so its last
day is establishment + 180 (day count). Weekends are not excluded. -/
def initialDeadline (established : Date) : Int := established.addDays 180

theorem deadline_example :
    initialDeadline ⟨2027, 1, 18⟩ = (Date.mk 2027 7 17).toDays := by decide

/-! ## Reporting: CTR (1010.311) and MSB SAR (1022.320) -/

def src_currency : Source :=
  { corpusId := "us-bsa-general", file := "regulations/us/us-bsa-general.xml"
    sha256 := "4586f5963633a7698c42e66aeb0e0b8eb09f9c1bcb50cefcb9edd041ea6d67c8"
    locator := "31 CFR 1010.100(m)"
    quote := "The coin and paper money of the United States or of any other country that is designated as legal tender" }

def src_ctr : Source :=
  { corpusId := "us-bsa-general", file := "regulations/us/us-bsa-general.xml"
    sha256 := "4586f5963633a7698c42e66aeb0e0b8eb09f9c1bcb50cefcb9edd041ea6d67c8"
    locator := "31 CFR 1010.311"
    quote := "which involves a transaction in currency of more than $10,000" }

def src_sar_2000 : Source :=
  { corpusId := "us-bsa-msb", file := "regulations/us/us-bsa-msb.xml"
    sha256 := "fcd9c98d465b17ab3d88435373f0552b82d3bc6d9719a24702a892de27bfe627"
    locator := "31 CFR 1022.320(a)(2)"
    quote := "involves or aggregates funds or other assets of at least $2,000" }

def src_sar_30 : Source :=
  { corpusId := "us-bsa-msb", file := "regulations/us/us-bsa-msb.xml"
    sha256 := "fcd9c98d465b17ab3d88435373f0552b82d3bc6d9719a24702a892de27bfe627"
    locator := "31 CFR 1022.320(b)(3)"
    quote := "no later than 30 calendar days after the date of the initial detection by the money services business of facts that may constitute a basis for filing a SAR" }

def src_renewal : Source :=
  { corpusId := "us-bsa-msb", file := "regulations/us/us-bsa-msb.xml"
    sha256 := "fcd9c98d465b17ab3d88435373f0552b82d3bc6d9719a24702a892de27bfe627"
    locator := "31 CFR 1022.380(b)(3)"
    quote := "The registration form for a renewal period must be filed on or before the last day of the calendar year preceding the renewal period." }

def src_agent_list : Source :=
  { corpusId := "us-bsa-msb", file := "regulations/us/us-bsa-msb.xml"
    sha256 := "fcd9c98d465b17ab3d88435373f0552b82d3bc6d9719a24702a892de27bfe627"
    locator := "31 CFR 1022.380(d)(1)"
    quote := "must be revised each January 1 for the immediately preceding 12-month period" }

inductive Medium where
  | cash | stablecoin | bankTransfer
  deriving DecidableEq, Repr

/-- CTR: only "currency" (coin and paper money). Cents. -/
def ctrRequired (m : Medium) (cents : Nat) : Bool := m == .cash && decide (cents > 1000000)

/-- A stablecoin is not "currency" in the 1010.100(m) sense, so a non-cash
service never files CTRs, at any size. SARs are the reporting duty that
bites. -/
theorem no_ctr_for_stablecoin (c : Nat) : ctrRequired .stablecoin c = false := by
  simp [ctrRequired]

/-- MSB SAR: ≥ $2,000 involved or aggregated AND knows/suspects/has reason
to suspect one of the listed grounds (a determination). Note: "at least",
inclusive, unlike the CTR's "more than". -/
def sarRequired (aggregateCents : Nat) (suspicion : Determination Bool) : Bool :=
  decide (aggregateCents ≥ 200000) && suspicion.value

theorem sar_boundary_inclusive : sarRequired 200000 ⟨true, "x"⟩ = true := by decide

/-- An agent that splits a suspicious $2,500 payment into five $500 legs is
still at the threshold: the test is "involves or aggregates". -/
theorem split_legs_aggregate : sarRequired (5 * 50000) ⟨true, "x"⟩ = true := by decide

/-- SAR filing deadline, days after initial detection. Unlike the bank SAR
rule, the MSB text has no extension for an unidentified suspect (checked
in 1022.320(b)(3)); violations needing immediate attention also require a
phone call to law enforcement, not modelled. -/
def sarDeadline (detectedDay : Nat) : Nat := detectedDay + 30

end Disola.US.MSB
