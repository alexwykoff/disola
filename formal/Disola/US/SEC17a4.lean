import Disola.Source

/-!
# SEC Rule 17a-4 (17 CFR 240.17a-4): retention and electronic records

Corpus item `us-sec-17a-4`, eCFR as of 2026-12-09. Applies to broker-dealers.
disola is not one; this is here because "audit log" requirements elsewhere
borrow its shape, and because a broker-dealer customer would bring it with them.

Formalized: the 6-year and 3-year periods with "first two years easily
accessible" (paragraphs (a), (b)), and paragraph (f)(2)(i)'s two alternatives:
a complete time-stamped audit trail of modifications, **or** a
non-rewriteable, non-erasable format. A model of an append-only log is proved
to meet the second alternative's core property (nothing already written
changes), and a hash chain is *not* modelled cryptographically.
-/

namespace Disola.US.SEC17a4

open Disola

def src_a : Source :=
  { corpusId := "us-sec-17a-4", file := "regulations/us/us-sec-17a-4.xml"
    sha256 := "e1e20733235b9d6e9fcfa54377120eb9e588899a00659847cb5f7574b8408292"
    locator := "17 CFR 240.17a-4(a)"
    quote := "must preserve for a period of not less than 6 years, the first two years in an easily accessible place" }

def src_f2 : Source :=
  { corpusId := "us-sec-17a-4", file := "regulations/us/us-sec-17a-4.xml"
    sha256 := "e1e20733235b9d6e9fcfa54377120eb9e588899a00659847cb5f7574b8408292"
    locator := "17 CFR 240.17a-4(f)(2)(i)(B)"
    quote := "Preserve the records exclusively in a non-rewriteable, non-erasable format" }

inductive RecordClass where
  | a  -- 17a-3(a)(1)-(3), (5), (21), (22): blotters, ledgers
  | b  -- paragraph (b) list
  deriving DecidableEq, Repr

def retentionYears : RecordClass → Nat
  | .a => 6
  | .b => 3

def easilyAccessibleYears : RecordClass → Nat := fun _ => 2

theorem accessible_within_retention (c : RecordClass) :
    easilyAccessibleYears c ≤ retentionYears c := by cases c <;> decide

/-! ## An append-only log -/

/-- The only operation is append. -/
def append {α : Type} (log : List α) (x : α) : List α := log ++ [x]

/-- Any sequence of appends preserves every earlier entry in place. -/
theorem append_preserves_prefix {α : Type} (log : List α) (xs : List α) :
    log <+: xs.foldl append log := by
  induction xs generalizing log with
  | nil => exact List.prefix_refl _
  | cons x xs ih =>
    simp only [List.foldl]
    exact List.IsPrefix.trans (List.prefix_append log [x]) (ih (append log x))

/-! What the model does **not** show: that the store enforces append-only.
disola's `audit_log` enforces it with a Postgres trigger and grants; a
database superuser can still drop the trigger. Whether that meets
"non-rewriteable, non-erasable" is a determination for an examiner, and the
SEC's 2022 adopting release (`us-fr-2022-22670`) is where to look. -/

end Disola.US.SEC17a4
