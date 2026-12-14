import Disola.Source
import Disola.US.SEC17a4

/-!
# MiCA CASP record-keeping (Delegated Regulation 2025/1140)

Art 2(1)(b)-(c): corrections must be ascertainable with the prior content,
and records must not be alterable. Art 4: client-agreement documents kept
five years from termination, up to seven on the authority's request.

The record-by-record catalogue in the Annex is not modelled.
-/

namespace Disola.EU.MiCARecords

open Disola

def src_2_1 : Source :=
  { corpusId := "eu-l2-2025-1140", file := "regulations/eu/level2/eu-l2-2025-1140.xhtml"
    sha256 := "aafa897fb8be64f492361d6de215658962815366d4112856a460bb09c93eea59"
    locator := "Delegated Reg 2025/1140 Art 2(1)(b)-(c)"
    quote := "it is possible to easily ascertain any corrections or other amendments to the records, and the contents of the records prior to such corrections or amendments; (c) it is not possible to manipulate or alter the records" }

def src_4_1 : Source :=
  { corpusId := "eu-l2-2025-1140", file := "regulations/eu/level2/eu-l2-2025-1140.xhtml"
    sha256 := "aafa897fb8be64f492361d6de215658962815366d4112856a460bb09c93eea59"
    locator := "Delegated Reg 2025/1140 Art 4(1)"
    quote := "for a period of five years from the termination of the agreement to provide services" }

def src_4_2 : Source :=
  { corpusId := "eu-l2-2025-1140", file := "regulations/eu/level2/eu-l2-2025-1140.xhtml"
    sha256 := "aafa897fb8be64f492361d6de215658962815366d4112856a460bb09c93eea59"
    locator := "Delegated Reg 2025/1140 Art 4(2)"
    quote := "for a period of up to seven years from the date of termination of the agreement to provide crypto-asset services" }

/-- Years after termination that agreement documents must be kept. The
extension must be requested before the five years run out; its length (up
to 7) is the authority's choice. -/
def agreementRetentionYears (authorityRequestedBeforeExpiry : Bool) (requested : Nat) : Nat :=
  if authorityRequestedBeforeExpiry then max 5 (min requested 7) else 5

theorem never_beyond_seven (b : Bool) (r : Nat) : agreementRetentionYears b r ≤ 7 := by
  cases b <;> simp [agreementRetentionYears] <;> omega

/-- A correction made by appending a new entry (never overwriting) keeps the
pre-correction contents, which is what Art 2(1)(b) asks for. This reuses
the 17a-4 append-only model: the same log design meets both. It does not
show (c) "not possible to manipulate": that is a property of the storage,
not of the data structure. -/
theorem correction_by_append_keeps_prior {α : Type} (log : List α) (corrections : List α) :
    log <+: corrections.foldl Disola.US.SEC17a4.append log :=
  Disola.US.SEC17a4.append_preserves_prefix log corrections

end Disola.EU.MiCARecords
