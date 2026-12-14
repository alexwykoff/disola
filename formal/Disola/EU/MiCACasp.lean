import Disola.Source
import Disola.Date

/-!
# MiCA: custody, client funds, custody liability, EMT fund investment,
# CASP transition

Regulation (EU) 2023/1114 (consolidated text in corpus): Art 3(1)(17),
Art 54, Art 70(3), Art 75(8), Art 143(3). Remainders of `eu-mica` not
covered by `Disola.EU.MiCA`.
-/

namespace Disola.EU.MiCACasp

open Disola

def src_3_17 : Source :=
  { corpusId := "eu-mica", file := "regulations/eu/eu-mica.consolidated.xhtml"
    sha256 := "078da6ed766fe117be60ff63536f25101ec21f2dec175394eef7bf82c02ffe19"
    locator := "MiCA Art 3(1)(17)"
    quote := "means the safekeeping or controlling, on behalf of clients, of crypto-assets or of the means of access to such crypto-assets, where applicable in the form of private cryptographic keys" }

def src_54a : Source :=
  { corpusId := "eu-mica", file := "regulations/eu/eu-mica.consolidated.xhtml"
    sha256 := "078da6ed766fe117be60ff63536f25101ec21f2dec175394eef7bf82c02ffe19"
    locator := "MiCA Art 54(a)"
    quote := "at least 30 % of the funds received is always deposited in separate accounts in credit institutions" }

def src_70_3 : Source :=
  { corpusId := "eu-mica", file := "regulations/eu/eu-mica.consolidated.xhtml"
    sha256 := "078da6ed766fe117be60ff63536f25101ec21f2dec175394eef7bf82c02ffe19"
    locator := "MiCA Art 70(3)"
    quote := "by the end of the business day following the day on which clients’ funds other than e-money tokens were received, place those funds with a credit institution or a central bank" }

def src_75_8 : Source :=
  { corpusId := "eu-mica", file := "regulations/eu/eu-mica.consolidated.xhtml"
    sha256 := "078da6ed766fe117be60ff63536f25101ec21f2dec175394eef7bf82c02ffe19"
    locator := "MiCA Art 75(8)"
    quote := "The liability of the crypto-asset service provider shall be capped at the market value of the crypto-asset that was lost, at the time the loss occurred." }

def src_143_3 : Source :=
  { corpusId := "eu-mica", file := "regulations/eu/eu-mica.consolidated.xhtml"
    sha256 := "078da6ed766fe117be60ff63536f25101ec21f2dec175394eef7bf82c02ffe19"
    locator := "MiCA Art 143(3)"
    quote := "may continue to do so until 1 July 2026 or until they are granted or refused an authorisation pursuant to Article 63, whichever is sooner" }

/-! ## Art 3(1)(17): custody -/

/-- "controlling ... the means of access" counts, not only safekeeping.
"on behalf of clients" is a determination. -/
def providesCustody (safekeeps controlsAccess : Bool) (onBehalfOfClients : Determination Bool) : Bool :=
  (safekeeps || controlsAccess) && onBehalfOfClients.value

/-- An operator that holds the agent key of a `MandateVault` (a key that can
move the funds alone, within the mandate; the principal's `withdraw` is the
other) controls a means of access. Whether that is
"on behalf of clients" decides whether it is MiCA custody; it does not
matter that the operator never holds the assets in its own wallet. -/
theorem controlling_key_is_enough :
    providesCustody false true ⟨true, "x"⟩ = true := rfl

/-! ## Art 54: EMT funds -/

/-- Percentages in basis points of funds received. "always": a trace check. -/
def depositFloorOk (depositedBp : Nat) : Bool := decide (depositedBp ≥ 3000)

/-! ## Art 70(3): client fiat placed by end of next business day -/

/-- Business days after receipt at which the funds were placed. -/
def placedInTime (businessDaysAfterReceipt : Nat) : Bool := decide (businessDaysAfterReceipt ≤ 1)

/-! ## Art 75(8): custody liability -/

/-- Liability for an attributable loss, capped at market value at the time
of loss (cents). Attributability is a determination. -/
def liability (attributable : Determination Bool) (claimed valueAtLoss : Nat) : Nat :=
  if attributable.value then min claimed valueAtLoss else 0

/-- A client cannot recover later appreciation: whatever is claimed, the cap
is the value at the time of loss. -/
theorem no_upside_recovery (a : Determination Bool) (claimed v : Nat) :
    liability a claimed v ≤ v := by
  unfold liability; split <;> omega

/-! ## Art 143(3): the transitional period is over -/

def transitionEnd : Date := ⟨2026, 7, 1⟩

/-- "whichever is sooner": the latest any pre-2025 CASP could operate
without a MiCA authorisation decision was 1 July 2026 (Member States could
shorten it). As of 2026-12-12 there is no transitional cover anywhere. -/
theorem no_transition_today : Date.le transitionEnd ⟨2026, 12, 12⟩ = true := by decide

end Disola.EU.MiCACasp
