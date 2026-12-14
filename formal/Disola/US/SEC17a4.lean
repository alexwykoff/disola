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

/-! ## (f)(2)(i)(A): the audit-trail alternative -/

def src_f2iA : Source :=
  { corpusId := "us-sec-17a-4", file := "regulations/us/us-sec-17a-4.xml"
    sha256 := "e1e20733235b9d6e9fcfa54377120eb9e588899a00659847cb5f7574b8408292"
    locator := "17 CFR 240.17a-4(f)(2)(i)(A)"
    quote := "will permit re-creation of the original record if it is modified or deleted" }

inductive Op where
  | create | modify | delete
  deriving DecidableEq, Repr

/-- One audit-trail entry: action, timestamp, actor (if applicable), content after. -/
structure Entry (α : Type) where
  op : Op
  time : Nat
  actor : Option String
  content : Option α

/-- The original record: the content of the first `create`. -/
def original {α : Type} : List (Entry α) → Option α
  | [] => none
  | e :: rest => if e.op == .create then e.content else original rest

/-- If the trail is only ever appended to, later modifications and deletions
never change what `original` returns. That is what lets the
audit-trail alternative allow edits to the live record while still meeting
"re-creation of the original record". -/
theorem original_stable {α : Type} (trail later : List (Entry α)) (o : α)
    (h : original trail = some o) : original (trail ++ later) = some o := by
  induction trail with
  | nil => simp [original] at h
  | cons e rest ih =>
    simp only [List.cons_append, original] at h ⊢
    split
    · next hc => simp [hc] at h; exact h
    · next hc => simp [hc] at h; exact ih h

/-! ## (f)(2)(v)(A): undertaking -/

/-- The undertaking must be signed by a designated executive officer or a
designated third party (not affiliated). Content is a fixed text; filing
is a one-off fact, not modelled beyond this. -/
inductive Signer where
  | designatedExecutiveOfficer | designatedThirdParty | other
  deriving DecidableEq, Repr

def undertakingValid (s : Signer) : Bool := s != .other

end Disola.US.SEC17a4
