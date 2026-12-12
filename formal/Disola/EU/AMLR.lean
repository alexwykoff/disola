import Disola.Source

/-!
# EU Anti-Money Laundering Regulation (Regulation (EU) 2024/1624), Article 19

Corpus item `eu-amlr`, Official Journal original. **Applies from 10 July 2027**
(Art 90); until then AMLD4 as transposed nationally applies, which is not
formalized here.

Formalized: when customer due diligence (CDD) is triggered (Art 19(1), (3)),
for a crypto-asset service provider (CASP), including aggregation of linked
transactions.

Not formalized: what CDD consists of (Art 20), "suspicion", "doubts", and
which transactions are "linked". Those are `Determination`s.
-/

namespace Disola.EU.AMLR

open Disola

def src_19_1f : Source :=
  { corpusId := "eu-amlr", file := "regulations/eu/eu-amlr.xhtml"
    sha256 := "83a2e2e277276cc26b2b0a980382e38f2beee4b6c06446710e8bf2d4f56f3512"
    locator := "Reg (EU) 2024/1624 Art 19(1)(f)"
    quote := "when there are doubts as to whether the person they interact with is the customer or person authorised to act on behalf of the customer" }

def src_19_3 : Source :=
  { corpusId := "eu-amlr", file := "regulations/eu/eu-amlr.xhtml"
    sha256 := "83a2e2e277276cc26b2b0a980382e38f2beee4b6c06446710e8bf2d4f56f3512"
    locator := "Reg (EU) 2024/1624 Art 19(3)"
    quote := "apply customer due diligence measures when carrying out an occasional transaction that amounts to a value of at least EUR 1 000" }

def src_90 : Source :=
  { corpusId := "eu-amlr", file := "regulations/eu/eu-amlr.xhtml"
    sha256 := "83a2e2e277276cc26b2b0a980382e38f2beee4b6c06446710e8bf2d4f56f3512"
    locator := "Reg (EU) 2024/1624 Art 90"
    quote := "It shall apply from 10 July 2027" }

inductive CDD where
  | none
  /-- At least Art 20(1)(a): identify and verify. -/
  | identification
  | full
  deriving DecidableEq, Repr

structure Situation where
  businessRelationship : Bool
  suspicion : Determination Bool
  doubtsAboutIdData : Determination Bool
  /-- 19(1)(f): doubt whether the counterpart is the customer or someone
  authorised to act for them. For an AI agent acting for a customer, this is
  the question. -/
  doubtsAboutWhoIsActing : Determination Bool
  /-- Values of this occasional transaction and the ones treated as linked to
  it, EUR cents. -/
  linkedValues : List Nat

def total (s : Situation) : Nat := s.linkedValues.foldl (· + ·) 0

/-- CASP CDD under Art 19(1) and (3). -/
def caspCdd (s : Situation) : CDD :=
  if s.businessRelationship || s.suspicion.value || s.doubtsAboutIdData.value
     || s.doubtsAboutWhoIsActing.value || decide (total s ≥ 100000) then .full
  else .identification

/-- A CASP never carries out an occasional transaction with no CDD at all:
below EUR 1,000 it still identifies the customer (19(3)(b)). -/
theorem casp_never_none (s : Situation) : caspCdd s ≠ .none := by
  unfold caspCdd; split <;> simp

/-- Splitting does not avoid full CDD **if** the parts are treated as linked:
four EUR 300 parts total EUR 1,200. Detecting the linkage is the hard part
and is outside the model. -/
theorem split_linked_still_full :
    caspCdd { businessRelationship := false, suspicion := ⟨false, "x"⟩,
              doubtsAboutIdData := ⟨false, "x"⟩, doubtsAboutWhoIsActing := ⟨false, "x"⟩,
              linkedValues := [30000, 30000, 30000, 30000] } = .full := by decide

/-- Doubt about whether an agent is authorised triggers full CDD at any
amount. -/
theorem agent_doubt_full (s : Situation) (h : s.doubtsAboutWhoIsActing.value = true) :
    caspCdd s = .full := by simp [caspCdd, h]

/-! ## Art 26(2): how stale customer information may get -/

def src_26_2 : Source :=
  { corpusId := "eu-amlr", file := "regulations/eu/eu-amlr.xhtml"
    sha256 := "83a2e2e277276cc26b2b0a980382e38f2beee4b6c06446710e8bf2d4f56f3512"
    locator := "Reg 2024/1624 Art 26(2)"
    quote := "for higher risk customers to which measures under Section 4 of this Chapter apply, 1 year; (b) for all other customers, 5 years" }

/-- Maximum months between updates of customer information. Higher risk
(enhanced due diligence applies) is a determination. -/
def maxRefreshMonths (higherRisk : Determination Bool) : Nat := if higherRisk.value then 12 else 60

/-! ## Art 79(1): no anonymous crypto-asset accounts -/

def src_79_1 : Source :=
  { corpusId := "eu-amlr", file := "regulations/eu/eu-amlr.xhtml"
    sha256 := "83a2e2e277276cc26b2b0a980382e38f2beee4b6c06446710e8bf2d4f56f3512"
    locator := "Reg 2024/1624 Art 79(1)"
    quote := "any account otherwise allowing for the anonymisation of the customer account holder or the anonymisation or increased obfuscation of transactions, including through anonymity-enhancing coins" }

/-- Binds credit institutions, financial institutions and CASPs. Recital 160
says self-hosted wallet hardware/software providers without access or
control are outside it; the article text itself does not say so (the
recital is not binding). Whether an account "allows increased
obfuscation" is a determination. -/
def accountProhibited (isObligedCaspOrFi : Bool) (allowsObfuscation : Determination Bool) : Bool :=
  isObligedCaspOrFi && allowsObfuscation.value

end Disola.EU.AMLR
