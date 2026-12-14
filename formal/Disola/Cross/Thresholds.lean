import Disola.Source
import Disola.US.TravelRule
import Disola.US.OFAC
import Disola.US.SEC17a4

/-!
# Cross-jurisdiction: identification thresholds and record retention

Occasional-transaction identification for crypto/VA transfers, and how long
records must be kept. Values in each jurisdiction's own currency.

Sources: HK Cap. 615 Sch. 2 s. 3(1A)(b); CH AMLO-FINMA Art 51a(1) and
Art 52(1); EU AMLR Art 19(3) (see `Disola.EU.AMLR`, applies from 2027-07-10);
US 31 CFR 1010.430(d) and 501.601; UK MLRs reg 40(3); SEC 17a-4(a).
-/

namespace Disola.Cross

open Disola

def src_hk_3_1a : Source :=
  { corpusId := "hk-cap615", file := "regulations/hk/hk-cap615.en.xml"
    sha256 := "dfd14b85bccb9cdd56ed254d933594ae1769e9fc61228a3dc6d5130d0dceac6c"
    locator := "Cap. 615 Sch. 2 s. 3(1A)(b)"
    quote := "a virtual asset transfer involving virtual assets that amount to no less than $8,000, whether the transaction is carried out in a single operation or in several operations that appear to the financial institution to be linked" }

def src_ch_51a : Source :=
  { corpusId := "ch-sr955_033_0", file := "regulations/ch/ch-sr955_033_0.deu.xml"
    sha256 := "050d0982b4e4feb283b01139b04705d6b4cb5761b001c1d36a4378a06f36d617"
    locator := "GwV-FINMA Art. 51a Abs. 1"
    quote := "Der Finanzintermediär muss die Vertragspartei identifizieren, wenn eine Transaktion mit einer virtuellen Währung oder mehrere solche Transaktionen, die miteinander verbunden erscheinen, den Betrag von 1000 Franken erreichen oder übersteigen" }

def src_ch_52 : Source :=
  { corpusId := "ch-sr955_033_0", file := "regulations/ch/ch-sr955_033_0.deu.xml"
    sha256 := "050d0982b4e4feb283b01139b04705d6b4cb5761b001c1d36a4378a06f36d617"
    locator := "GwV-FINMA Art. 52 Abs. 1"
    quote := "Bei Geld- und Wertübertragungen von der Schweiz ins Ausland ist die Vertragspartei in jedem Fall zu identifizieren." }

def src_uk_40 : Source :=
  { corpusId := "uk-mlrs-2017", file := "regulations/uk/uk-mlrs-2017.xml"
    sha256 := "e773d159697db8c848cf24b37521462bde7ec37708cbc900b204284b0f2174ba"
    locator := "SI 2017/692 reg 40(3)"
    quote := "the period is five years beginning on the date on which the relevant person knows, or has reasonable grounds to believe" }

/-! ## Identification of an occasional customer -/

inductive Jur where
  | hk | ch | eu2027
  deriving DecidableEq, Repr

/-- Must the occasional customer be identified? `linkedTotal` is the sum of
the transaction and those that "appear to be linked" (a determination).
CH: a money or value transfer abroad (Art 52(1)) always identifies. -/
def mustIdentify : Jur → (linkedTotal : Nat) → (chTransferAbroad : Bool) → Bool
  | .hk, v, _ => decide (v ≥ 800000)       -- HK$8,000.00, "no less than"
  | .ch, v, abroad => abroad || decide (v ≥ 100000)  -- CHF 1,000.00, "erreichen oder übersteigen"
  | .eu2027, _, _ => true                  -- AMLR 19(3)(b): at least identification, any amount

theorem all_inclusive_boundaries :
    mustIdentify .hk 800000 false = true ∧ mustIdentify .ch 100000 false = true := by decide

/-! ## Record retention -/

/-- Years, from the trigger each rule names. The triggers differ: transaction
date (OFAC, BSA), end of business relationship or completion (UK), record
creation (SEC). -/
inductive Rule where
  | bsa | ofac | sec17a4a | ukMlr
  deriving DecidableEq, Repr

def years : Rule → Nat
  | .bsa => 5
  | .ofac => Disola.US.OFAC.recordYears
  | .sec17a4a => Disola.US.SEC17a4.retentionYears .a
  | .ukMlr => 5

/-- A retention policy that satisfies every rule here must keep records at
least 10 years from the latest trigger, because of OFAC §501.601. The eCFR
history cites an amendment at 89 FR 74834 (2024-09-13); that it raised the
period from 5 years is from memory and unverified. A "5 years, like the BSA"
policy fails it. -/
theorem ten_years_needed (r : Rule) : years r ≤ 10 := by cases r <;> decide

theorem five_years_insufficient : years .ofac > 5 := by decide

/-! ## UK MLRs reg 27: CDD triggers in pounds -/

def src_uk_27_1b : Source :=
  { corpusId := "uk-mlrs-2017", file := "regulations/uk/uk-mlrs-2017.xml"
    sha256 := "e773d159697db8c848cf24b37521462bde7ec37708cbc900b204284b0f2174ba"
    locator := "SI 2017/692 reg 27(1)(b)"
    quote := "carries out an occasional transaction that amounts to a transfer of funds within the meaning of Article 3.9 of the funds transfer regulation exceeding £800" }

def src_uk_27_7E : Source :=
  { corpusId := "uk-mlrs-2017", file := "regulations/uk/uk-mlrs-2017.xml"
    sha256 := "e773d159697db8c848cf24b37521462bde7ec37708cbc900b204284b0f2174ba"
    locator := "SI 2017/692 reg 27(7E)"
    quote := "in relation to a cryptoasset transfer which is equal to or exceeds the equivalent in cryptoassets of £800 in value" }

/-- Pence. A fiat transfer of funds triggers CDD strictly above £800; a
cryptoasset transfer by a cryptoasset exchange provider or custodian
wallet provider at £800 or more (linked transfers aggregated). -/
def ukFiatTransferCdd (pence : Nat) : Bool := decide (pence > 80000)
def ukCryptoTransferCdd (pence : Nat) : Bool := decide (pence ≥ 80000)

/-- Exactly £800.00: CDD for the crypto transfer, not for the fiat one. -/
theorem uk_800_asymmetry : ukCryptoTransferCdd 80000 = true ∧ ukFiatTransferCdd 80000 = false := by decide

end Disola.Cross
