import Disola.Source

/-!
# Japan Banking Act: electronic payment agency service (電子決済等代行業)

Banking Act (Act No. 59 of 1981) Art 2(21) definition and Art 52-61-2
registration. This is the Japanese category an AI agent (or its operator)
falls into when, on a depositor's instruction, it relays payment instructions
to a bank or pulls account information from a bank, via electronic means.

Not modelled: the Cabinet Office Ordinance that carves out low-risk acts
(the bracketed exclusion in Art 2(21), e.g. periodic payments to a specific
person) — not in the corpus, so the exclusion is an input; and the
contract-with-bank duties (Art 52-61-10). Japanese text only; translations
in comments are mine and unofficial.
-/

namespace Disola.JP.EPAgency

open Disola

def src_2_21_1 : Source :=
  { corpusId := "jp-356AC0000000059", file := "regulations/jp/jp-356AC0000000059.xml"
    sha256 := "afd5d7a085de6bb6b486854ac77bad427ffa7e54686248727bf52952aa4bcdfc"
    locator := "銀行法 第二条第二十一項第一号"
    quote := "当該口座に係る資金を移動させる為替取引を行うことの当該銀行に対する指図" }

def src_2_21_2 : Source :=
  { corpusId := "jp-356AC0000000059", file := "regulations/jp/jp-356AC0000000059.xml"
    sha256 := "afd5d7a085de6bb6b486854ac77bad427ffa7e54686248727bf52952aa4bcdfc"
    locator := "銀行法 第二条第二十一項第二号"
    quote := "当該銀行から当該口座に係る情報を取得し、これを当該預金者等に提供すること" }

def src_2_21_multi : Source :=
  { corpusId := "jp-356AC0000000059", file := "regulations/jp/jp-356AC0000000059.xml"
    sha256 := "afd5d7a085de6bb6b486854ac77bad427ffa7e54686248727bf52952aa4bcdfc"
    locator := "銀行法 第二条第二十一項第一号 (multi-tier mandate)"
    quote := "預金者の委託（二以上の段階にわたる委託を含む。）を受けて" }

def src_52_61_2 : Source :=
  { corpusId := "jp-356AC0000000059", file := "regulations/jp/jp-356AC0000000059.xml"
    sha256 := "afd5d7a085de6bb6b486854ac77bad427ffa7e54686248727bf52952aa4bcdfc"
    locator := "銀行法 第五十二条の六十一の二"
    quote := "電子決済等代行業は、内閣総理大臣の登録を受けた者でなければ、営むことができない。" }

structure Facts where
  /-- Acting on a depositor's mandate, including a mandate passed down two or
  more tiers (depositor → app → agent). -/
  onDepositorMandate : Bool
  electronic : Bool
  /-- Item 1: relays a funds-transfer instruction (or its content) to the bank. -/
  relaysPaymentInstruction : Bool
  /-- Item 2: obtains account information from the bank and provides it. -/
  obtainsAccountInfo : Bool
  /-- Ordinance carve-out (not in corpus). -/
  excludedByOrdinance : Determination Bool
  /-- "営業" (as a business): determination. -/
  asBusiness : Determination Bool

def isEPAgency (f : Facts) : Bool :=
  f.asBusiness.value && f.onDepositorMandate && f.electronic && !f.excludedByOrdinance.value
    && (f.relaysPaymentInstruction || f.obtainsAccountInfo)

/-- Art 52-61-2: carrying it on requires registration. -/
def lawful (f : Facts) (registered : Bool) : Bool := !isEPAgency f || registered

/-- The multi-tier clause means an agent further down a delegation chain is
not outside the definition just because the depositor's instruction reached
it through an intermediate app. Read-only access (item 2) suffices. -/
theorem read_only_agent_needs_registration :
    lawful { onDepositorMandate := true, electronic := true, relaysPaymentInstruction := false,
             obtainsAccountInfo := true, excludedByOrdinance := ⟨false, "x"⟩,
             asBusiness := ⟨true, "x"⟩ } false = false := by decide

end Disola.JP.EPAgency
