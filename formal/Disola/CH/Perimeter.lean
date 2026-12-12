import Disola.Source

/-!
# Switzerland: AML perimeter for money/value transfer; fintech licence

GwV (AMLO, SR 955.01) Art 4(2) (money or value transfer business, incl.
virtual currencies), Art 7(1) (general "berufsmässig" criteria), Art 9
(money or value transfer is always professional); BankG (SR 952.0) Art 1b
(fintech licence: public deposits up to CHF 100M, not invested, no interest).

German text only (DE is one of the authentic languages; the FR file is in the
corpus too and was not cross-checked). Whether an activity is a "Geld- oder
Wertübertragungsgeschäft" at all is a determination.
-/

namespace Disola.CH.Perimeter

open Disola

def src_gwv_4_2 : Source :=
  { corpusId := "ch-sr955_01", file := "regulations/ch/ch-sr955_01.deu.xml"
    sha256 := "a406dc93b18940b1e2f68a32f9e7a46a582f214a716aa20a61f15e94f69583f5"
    locator := "GwV Art. 4 Abs. 2"
    quote := "Als Geld- oder Wertübertragungsgeschäft gilt der Transfer von Vermögenswerten durch Entgegennahme von Bargeld, Edelmetallen, virtuellen Währungen, Schecks oder sonstigen Zahlungsmitteln und" }

def src_gwv_7_d : Source :=
  { corpusId := "ch-sr955_01", file := "regulations/ch/ch-sr955_01.deu.xml"
    sha256 := "a406dc93b18940b1e2f68a32f9e7a46a582f214a716aa20a61f15e94f69583f5"
    locator := "GwV Art. 7 Abs. 1 Bst. d"
    quote := "Transaktionen durchführt, deren Gesamtvolumen 2 Millionen Franken pro Kalenderjahr überschreitet" }

def src_gwv_9 : Source :=
  { corpusId := "ch-sr955_01", file := "regulations/ch/ch-sr955_01.deu.xml"
    sha256 := "a406dc93b18940b1e2f68a32f9e7a46a582f214a716aa20a61f15e94f69583f5"
    locator := "GwV Art. 9"
    quote := "Das Geld- oder Wertübertragungsgeschäft gilt immer als berufsmässig, es sei denn, die Tätigkeit erfolgt für eine nahestehende Person" }

def src_bankg_1b : Source :=
  { corpusId := "ch-sr952_0", file := "regulations/ch/ch-sr952_0.deu.xml"
    sha256 := "7f1c17e0f2bbf754ce629109fd696b8449c8922df7250b4c4bb376ee877ea584"
    locator := "BankG Art. 1b Abs. 1"
    quote := "diese Publikumseinlagen oder Vermögenswerte weder anlegen noch verzinsen" }

/-! ## Berufsmässigkeit (professional activity) -/

/-- Art 7(1) inputs, per calendar year; CHF in whole francs. -/
structure YearFacts where
  grossRevenue : Nat         -- (a) > 50 000
  newRelationships : Nat     -- (b) more than 20 new non-one-off relationships
  maintainedRelationships : Nat -- (b) at least 20 such relationships maintained
  maxPowerOverAssets : Nat   -- (c) > 5 000 000 at any time
  volume : Nat               -- (d) > 2 000 000 (inflows and intra-depot moves excluded, Abs 2)

def generalCriteria (y : YearFacts) : Bool :=
  decide (y.grossRevenue > 50000) || decide (y.newRelationships > 20) || decide (y.maintainedRelationships ≥ 20)
    || decide (y.maxPowerOverAssets > 5000000) || decide (y.volume > 2000000)

inductive Activity where
  | moneyOrValueTransfer | other
  deriving DecidableEq, Repr

/-- Art 9: money/value transfer is always professional, except for a closely
related person (Art 7(5)) with gross revenue ≤ CHF 50 000. -/
def professional (a : Activity) (y : YearFacts) (onlyForRelatedPersons : Bool) : Bool :=
  match a with
  | .moneyOrValueTransfer => !(onlyForRelatedPersons && decide (y.grossRevenue ≤ 50000))
  | .other => generalCriteria y

/-- A value-transfer service with one customer, CHF 1 of revenue and CHF 1 of
volume is already professional (and so subject to AMLA affiliation or
supervision). There is no de-minimis for this activity. -/
theorem transfer_no_de_minimis :
    professional .moneyOrValueTransfer ⟨1, 1, 1, 0, 1⟩ false = true := by decide

/-- Note the asymmetry in (b): 21 new trigger, but 20 maintained already does. -/
theorem maintained_20_triggers : professional .other ⟨0, 0, 20, 0, 0⟩ false = true := by decide

/-- The same numbers for another financial-intermediary activity are below
every Art 7 threshold. -/
theorem other_below_thresholds : professional .other ⟨1, 1, 1, 0, 1⟩ false = false := by decide

/-! ## BankG Art 1b fintech licence -/

/-- CHF in whole francs. "up to 100 Millionen" read as ≤. Whether funds are
"Publikumseinlagen" is a determination (BankV exceptions not in corpus). -/
def fintechEligible (publicDeposits : Nat) (invests paysInterest : Bool) : Bool :=
  decide (publicDeposits ≤ 100000000) && !invests && !paysInterest

/-- A yield-bearing balance takes an operator out of the fintech licence,
whatever its size. -/
theorem interest_excludes_fintech (d : Nat) (i : Bool) : fintechEligible d i true = false := by
  simp [fintechEligible]

end Disola.CH.Perimeter
