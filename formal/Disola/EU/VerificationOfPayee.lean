import Disola.Source

/-!
# Verification of payee (Instant Payments Regulation (EU) 2024/886)

Corpus item `eu-ipr`, OJ original. The IPR inserts Article 5c into Regulation
(EU) No 260/2012 (SEPA). Euro-area PSPs comply from 9 October 2025; others from
9 July 2027 (Art 5c(9)).

Formalized: Art 5c(1)(a)-(b) match outcomes and Art 5c(8) liability
allocation for a credit transfer to an unintended payee.

Why it matters to disola: 5c(1)(b) lets a legal-person payee be matched by
LEI, which is the identifier disola's allowlist uses. And the rule's
protection depends on what the payer does with a "no match" warning; an AI
agent is the one reading that warning.
-/

namespace Disola.EU.VoP

open Disola

def src_5c_8 : Source :=
  { corpusId := "eu-ipr", file := "regulations/eu/eu-ipr.xhtml"
    sha256 := "eb87077a794a31ec63c5b52c817d1184eed1da9f100ec8d33bc3bf0206bbadd8"
    locator := "Reg (EU) No 260/2012 Art 5c(8), as inserted by Reg (EU) 2024/886"
    quote := "A PSP shall not be held liable for the execution of a credit transfer to an unintended payee on the basis of an incorrect unique identifier" }

def src_5c_1b : Source :=
  { corpusId := "eu-ipr", file := "regulations/eu/eu-ipr.xhtml"
    sha256 := "eb87077a794a31ec63c5b52c817d1184eed1da9f100ec8d33bc3bf0206bbadd8"
    locator := "Reg (EU) No 260/2012 Art 5c(1)(b)"
    quote := "such as a fiscal number, a European unique identifier as referred to in Article 16(1), second subparagraph, of Directive (EU) 2017/1132 of the European Parliament and of the Council" }

inductive Match where
  | yes | almost | no | notPossible
  deriving DecidableEq, Repr

inductive Bearer where
  | payerPsp | payer
  deriving DecidableEq, Repr

structure Facts where
  /-- Payer's PSP performed verification as Art 5c(1) requires. -/
  pspComplied : Determination Bool
  result : Match
  /-- The payer (or its agent) authorised despite a mismatch notification. -/
  authorisedDespiteWarning : Bool

/-- Who bears a payment to an unintended payee, by 5c(8). The further
recovery from the payee's PSP and contract-law compensation are ignored. -/
def bearer (f : Facts) : Bearer :=
  if !f.pspComplied.value then .payerPsp else .payer

/-- **The agent case.** Once the PSP has run verification correctly, the
payer bears a payment to the wrong payee, whatever the match result was and
whether or not the agent went ahead after a "no match". The warning is the
only protection, and it is addressed to whoever authorises: here, the agent. -/
theorem payer_bears_whenever_psp_complied (f : Facts) (h : f.pspComplied.value = true) :
    bearer f = .payer := by simp [bearer, h]

theorem warning_ignored_changes_nothing (f : Facts) :
    bearer f = bearer { f with authorisedDespiteWarning := !f.authorisedDespiteWarning } := rfl

theorem psp_failure_psp_bears (f : Facts) (h : f.pspComplied.value = false) :
    bearer f = .payerPsp := by simp [bearer, h]

/-! ## Instant credit transfers: 10 seconds (Art 5a(2)(c), (e)) -/

def src_5a_10s : Source :=
  { corpusId := "eu-ipr", file := "regulations/eu/eu-ipr.xhtml"
    sha256 := "eb87077a794a31ec63c5b52c817d1184eed1da9f100ec8d33bc3bf0206bbadd8"
    locator := "Reg 260/2012 Art 5a(2)(c) (as amended by 2024/886)"
    quote := "within 10 seconds of the time of receipt of the payment order for an instant credit transfer by the payer’s PSP, make the amount of the payment transaction available on the payee’s payment account" }

/-- Outcome of an instant credit transfer by elapsed milliseconds until the
payee PSP's confirmation (none = never). Under (e), no confirmation within
10 s means the payer's PSP must unblock/re-credit the payer. -/
inductive Outcome where
  | completed | reversedToPayer
  deriving DecidableEq, Repr

def outcome (confirmMs : Option Nat) : Outcome :=
  match confirmMs with
  | some ms => if ms ≤ 10000 then .completed else .reversedToPayer
  | none => .reversedToPayer

theorem late_confirmation_reverses : outcome (some 10001) = .reversedToPayer := rfl

/-! ## Sanctions screening for instant transfers (Art 5d) -/

def src_5d_1 : Source :=
  { corpusId := "eu-ipr", file := "regulations/eu/eu-ipr.xhtml"
    sha256 := "eb87077a794a31ec63c5b52c817d1184eed1da9f100ec8d33bc3bf0206bbadd8"
    locator := "Reg 260/2012 Art 5d(1)"
    quote := "and at least once every calendar day" }

def src_5d_2 : Source :=
  { corpusId := "eu-ipr", file := "regulations/eu/eu-ipr.xhtml"
    sha256 := "eb87077a794a31ec63c5b52c817d1184eed1da9f100ec8d33bc3bf0206bbadd8"
    locator := "Reg 260/2012 Art 5d(2)"
    quote := "During the execution of an instant credit transfer, the payer’s PSP and the payee’s PSP involved in the execution of that instant credit transfer shall not verify whether the payer or the payee" }

/-- When EU instant-payment PSPs screen their users: on each new or amended
listing ("immediately") and daily; never per transaction (Art 5d(2)
forbids it). Contrast OFAC, where the US model (`Disola.US.OFAC`) is
per-transaction blocking. -/
def screensDuringExecution : Bool := false

/-- "at least once every calendar day" is per calendar day, not per 24 hours:
a run at 00:00 on day 1 and the next at 23:59 on day 2 complies. Given
the hour-of-day of two consecutive daily runs, the gap can approach 48 h. -/
def gapHours (runHourDay1 runHourDay2 : Nat) : Nat := (24 - runHourDay1) + runHourDay2

theorem daily_is_not_every_24h : gapHours 0 23 = 47 := rfl

end Disola.EU.VoP
