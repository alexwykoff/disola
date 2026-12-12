import Disola.Source

/-!
# Japan Payment Services Act: funds transfer business types

Corpus items `jp-421AC0000000059` (資金決済に関する法律, Payment Services Act)
and `jp-422CO0000000019` (its Enforcement Order), e-Gov current revisions.
Japanese only; translation of the quoted text is mine.

Formalized: Art 36-2(1)-(3) types I, II and III of funds transfer business,
with the amounts fixed by Enforcement Order Art 12-2: type II up to an amount
equivalent to ¥1,000,000 per transfer, type III up to ¥50,000.

Relevance: a licensed agent-payment business in Japan would sit in one of
these types, and the type caps every single transfer it may carry out.
-/

namespace Disola.JP.FundsTransfer

open Disola

def src_36_2 : Source :=
  { corpusId := "jp-421AC0000000059", file := "regulations/jp/jp-421AC0000000059.xml"
    sha256 := "334835e507b8e8a603c086223ab0232759a666d78cda8a00578998b0f1187562"
    locator := "資金決済法 第三十六条の二第二項 (Art 36-2(2))"
    quote := "資金移動業のうち、少額として政令で定める額以下の資金の移動に係る為替取引のみを業として営むこと" }

def src_order_12_2 : Source :=
  { corpusId := "jp-422CO0000000019", file := "regulations/jp/jp-422CO0000000019.xml"
    sha256 := "71c633e9552f4563dfa9b1cd00aa33841c0df03027cb3c43feb5527f5d73bca3"
    locator := "資金決済法施行令 第十二条の二 (Enforcement Order Art 12-2)"
    quote := "法第三十六条の二第二項に規定する少額として政令で定める額は、百万円に相当する額とする。" }

def src_order_12_2_2 : Source :=
  { corpusId := "jp-422CO0000000019", file := "regulations/jp/jp-422CO0000000019.xml"
    sha256 := "71c633e9552f4563dfa9b1cd00aa33841c0df03027cb3c43feb5527f5d73bca3"
    locator := "資金決済法施行令 第十二条の二第二項 (Enforcement Order Art 12-2(2))"
    quote := "法第三十六条の二第三項に規定する特に少額として政令で定める額は、五万円に相当する額とする。" }

inductive Kind where
  | typeI | typeII | typeIII
  deriving DecidableEq, Repr

/-- Largest single transfer a type may carry out, in yen; `none` = no cap. -/
def cap : Kind → Option Nat
  | .typeI => none
  | .typeII => some 1000000
  | .typeIII => some 50000

def allowed (k : Kind) (yen : Nat) : Bool :=
  match cap k with
  | none => true
  | some c => decide (yen ≤ c)

/-- The smallest type that can carry a transfer of this size ("以下" = up to
and including). -/
def minimalType (yen : Nat) : Kind :=
  if yen ≤ 50000 then .typeIII else if yen ≤ 1000000 then .typeII else .typeI

theorem minimal_type_allows (yen : Nat) : allowed (minimalType yen) yen = true := by
  unfold minimalType
  by_cases h1 : yen ≤ 50000
  · simp [h1, allowed, cap]
  · by_cases h2 : yen ≤ 1000000
    · simp [h1, h2, allowed, cap]
    · simp [h1, h2, allowed, cap]

theorem boundary : minimalType 1000000 = .typeII ∧ minimalType 1000001 = .typeI := by decide

end Disola.JP.FundsTransfer
