/-!
# Source anchors

Every formal clause in this library points at the exact passage of the
regulation corpus (`regulations/` at the repo root) it was read from.

A `Source` names the corpus item (its `id` in `regulations/manifest.json`), the
committed file, that file's SHA-256 as recorded in `regulations/lock.json`, a
human locator (article / paragraph) and a verbatim quote.

`scripts/check_formal_sources.py` checks, outside Lean, that

* the file's SHA-256 still equals both the value here and the one in `lock.json`;
* the quote occurs in the file once markup is stripped and whitespace collapsed.

That proves the quote is really in the cited version of the text. It does
**not** prove that the Lean definition next to it means what the quote means.
That step is human interpretation and is the weakest link; see `formal/README.md`.
-/

namespace Disola

structure Source where
  corpusId : String
  file : String
  sha256 : String
  locator : String
  quote : String
  deriving Repr

/- Amounts throughout are `Nat` in whole minor units (cents) of the stated
currency. A plain `Nat` (not an alias) so that `omega` and `decide` see it. -/

/-- A fact the rule depends on that the text leaves to judgment
("actual authority", "gross negligence", "adequate measures", "reasonable
period"). The model never computes these; they arrive as inputs that a human
(compliance officer, court) must determine. Wrapping them makes each such
dependency visible in a signature. -/
structure Determination (α : Type) where
  value : α
  /-- Who or what decided this, free text. Not checked. -/
  decidedBy : String := "unspecified"
  deriving Repr

end Disola
