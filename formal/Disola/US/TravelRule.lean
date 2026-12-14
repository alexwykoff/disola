import Disola.Source

/-!
# BSA funds-transfer recordkeeping and travel rule (31 CFR 1010.410(e)-(f), 1010.430(d))

Corpus item `us-bsa-general`, eCFR XML up to date as of 2026-12-09.

Formalized: the $3,000 threshold, the fields a transmittor's financial
institution must include under (f)(1), and the five-year retention period.

Not formalized: the (e)(6) exception list (one boolean input), the Fedwire
safe harbour in (f)(3), established-customer rules in (e)(2)-(3), and whether
a stablecoin transfer is a "transmittal of funds" at all. That last point rests
on FinCEN guidance, which the corpus holds as a link only; it is **assumed**
here. Converting a token amount to dollars is also an input, not modelled.
-/

namespace Disola.US.TravelRule

open Disola

def src_f : Source :=
  { corpusId := "us-bsa-general", file := "regulations/us/us-bsa-general.xml"
    sha256 := "4586f5963633a7698c42e66aeb0e0b8eb09f9c1bcb50cefcb9edd041ea6d67c8"
    locator := "31 CFR 1010.410(f)"
    quote := "shall include in any transmittal order for a transmittal of funds in the amount of $3,000 or more, information as required in this paragraph (f)" }

def src_430d : Source :=
  { corpusId := "us-bsa-general", file := "regulations/us/us-bsa-general.xml"
    sha256 := "4586f5963633a7698c42e66aeb0e0b8eb09f9c1bcb50cefcb9edd041ea6d67c8"
    locator := "31 CFR 1010.430(d)"
    quote := "All records that are required to be retained by this chapter shall be retained for a period of five years." }

/-- "$3,000 or more": inclusive. -/
def threshold : Nat := 300000

inductive Field where
  | transmittorName | transmittorAccount | transmittorAddress
  | amount | executionDate | recipientInstitution
  | recipientIdentifiersAsReceived | transmittorInstitution
  deriving DecidableEq, Repr

/-- (f)(1)(i)-(vii) for a transmittor's financial institution. "Account number
... if the payment is ordered from an account" and "as many of the following
items as are received" are collapsed into one entry each. -/
def transmittorFields : List Field :=
  [.transmittorName, .transmittorAccount, .transmittorAddress, .amount,
   .executionDate, .recipientInstitution, .recipientIdentifiersAsReceived,
   .transmittorInstitution]

/-- Fields the transmittor's institution must include. `usdValue` is the
dollar value of the transfer, supplied by the caller. -/
def requiredFields (usdValue : Nat) (exceptedUnderE6 : Bool) : List Field :=
  if threshold ≤ usdValue && !exceptedUnderE6 then transmittorFields else []

theorem below_threshold_nothing (v : Nat) (e : Bool) (h : v < threshold) :
    requiredFields v e = [] := by
  have : ¬ threshold ≤ v := Nat.not_le.mpr h
  simp [requiredFields, this]

/-- Boundary: exactly $3,000.00 is covered. -/
theorem exactly_3000_covered : requiredFields 300000 false = transmittorFields := by
  decide

/-- One cent less is not. -/
theorem just_below_not_covered : requiredFields 299999 false = [] := by decide

/-- Retention, in years. -/
def retentionYears : Nat := 5

/-- FinCEN and the Federal Reserve withdrew, as of 2026-11-09, the 2020
proposal to cut the threshold to $250 for cross-border transfers and to
state in the rule that "money" covers convertible virtual currency. So the
$3,000 threshold modelled here stands, and the rule text still does not say
on its face that it reaches stablecoin transfers; that position rests on
FinCEN guidance (not in corpus). Withdrawal of a proposal is not a ruling
either way. -/
def src_withdrawal : Source :=
  { corpusId := "us-fr-2026-22809", file := "regulations/us/us-fr-2026-22809.htm"
    sha256 := "613dbeeddfba4e6617caa9db777f5ed306e9c1294b1c0b03a718e57e4814a5d8"
    locator := "91 FR (2026-11-09), FinCEN/Board withdrawal of 85 FR 68005"
    quote := "The NPRM would have reduced this threshold from $3,000 to $250 for funds transfers and transmittals of funds that begin or end outside the United States." }

end Disola.US.TravelRule
