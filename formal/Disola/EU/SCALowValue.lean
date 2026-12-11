import Disola.Source
import Disola.EU.PSD2

/-!
# SCA RTS (Delegated Regulation (EU) 2018/389), Article 16: low-value remote payments

Corpus item `eu-sca-rts`. Quote checked against the original Official Journal
text (authentic). The quote also occurs verbatim in the consolidated version as
of 2023-09-12 (checked once by script); the rest of Art 16 was compared by eye.

The article lists "(a) ... and (b) ... or (c) ...". That can be read two ways.
Formalizing forces a choice, so both readings are written down and proved to
differ. Reading A, conditions (a) and either (b) or (c), is my reading and is
used downstream. I have **not** verified which reading the EBA or national
authorities take.
-/

namespace Disola.EU.SCA

open Disola

def src_16 : Source :=
  { corpusId := "eu-sca-rts", file := "regulations/eu/eu-sca-rts.xhtml"
    sha256 := "b90d806ea3f85de420e9d203d68012563c3f37eab7bfe8bb70ab6fb5b6bfa376"
    locator := "Delegated Regulation 2018/389 Art 16"
    quote := "the amount of the remote electronic payment transaction does not exceed EUR 30" }

structure RemoteTx where
  amount : Nat
  /-- Cumulative amount of previous remote transactions since the last SCA. -/
  cumulativeSinceSca : Nat
  /-- Number of previous remote transactions since the last SCA. -/
  countSinceSca : Nat

def condA (t : RemoteTx) : Bool := decide (t.amount ≤ 3000)
def condB (t : RemoteTx) : Bool := decide (t.cumulativeSinceSca ≤ 10000)
def condC (t : RemoteTx) : Bool := decide (t.countSinceSca ≤ 5)

/-- Reading A: (a) ∧ ((b) ∨ (c)). -/
def exemptA (t : RemoteTx) : Bool := condA t && (condB t || condC t)
/-- Reading B: ((a) ∧ (b)) ∨ (c). -/
def exemptB (t : RemoteTx) : Bool := (condA t && condB t) || condC t

/-- The readings are not equivalent: under B a EUR 10,000 first payment would
be exempt. -/
theorem readings_differ : exemptA ⟨1000000, 0, 0⟩ = false ∧ exemptB ⟨1000000, 0, 0⟩ = true := by
  decide

/-- Under reading A no exempt transaction exceeds EUR 30. -/
theorem exemptA_amount_le_30 (t : RemoteTx) (h : exemptA t = true) : t.amount ≤ 3000 := by
  simp [exemptA, condA] at h; exact h.1

/-- Art 16 *permits* skipping SCA; it never forbids SCA. If the PSP uses the
exemption, PSD2 Art 74(2) applies: absent fraud the payer bears no loss. My
reading is that using an exemption counts as "does not require strong customer
authentication"; that is an interpretation, not checked against EBA Q&A. -/
theorem exemption_shifts_loss_to_psp (f : Disola.EU.PSD2.LossFacts)
    (hfraud : f.payerFraud.value = false) (hNoSca : f.pspRequiredSca = false) :
    Disola.EU.PSD2.payerMax f = 0 :=
  Disola.EU.PSD2.no_sca_no_loss f hfraud hNoSca

end Disola.EU.SCA
