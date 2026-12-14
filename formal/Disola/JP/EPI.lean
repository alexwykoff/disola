import Disola.Source

/-!
# Japan Payment Services Act: electronic payment instruments (電子決済手段)

Act No. 59 of 2009, Art 2(5) (definition), Art 2(10) (電子決済手段等取引業:
dealing, intermediation/brokerage/agency, management for others), Art 62-3
(registration). This is the Japanese stablecoin-intermediary regime.
Translations in comments are mine and unofficial. The Cabinet Office
Ordinance carve-outs (e.g. from "management") are not in the corpus.
-/

namespace Disola.JP.EPI

open Disola

def src_2_10_2 : Source :=
  { corpusId := "jp-421AC0000000059", file := "regulations/jp/jp-421AC0000000059.xml"
    sha256 := "334835e507b8e8a603c086223ab0232759a666d78cda8a00578998b0f1187562"
    locator := "資金決済法 第二条第十項第一号・第二号"
    quote := "電子決済手段の売買又は他の電子決済手段との交換二前号に掲げる行為の媒介、取次ぎ又は代理" }

def src_2_10_3 : Source :=
  { corpusId := "jp-421AC0000000059", file := "regulations/jp/jp-421AC0000000059.xml"
    sha256 := "334835e507b8e8a603c086223ab0232759a666d78cda8a00578998b0f1187562"
    locator := "資金決済法 第二条第十項第三号"
    quote := "他人のために電子決済手段の管理をすること" }

def src_62_3 : Source :=
  { corpusId := "jp-421AC0000000059", file := "regulations/jp/jp-421AC0000000059.xml"
    sha256 := "334835e507b8e8a603c086223ab0232759a666d78cda8a00578998b0f1187562"
    locator := "資金決済法 第六十二条の三"
    quote := "電子決済手段等取引業は、内閣総理大臣の登録を受けた者でなければ、行ってはならない。" }

structure Facts where
  /-- (1) buys/sells or exchanges EPIs (as a business). -/
  deals : Bool
  /-- (2) intermediates, brokers (取次ぎ) or acts as agent (代理) for (1). -/
  intermediatesOrActsAsAgent : Bool
  /-- (3) manages EPIs for others, unless carved out by ordinance (input). -/
  managesForOthers : Bool
  managementCarvedOut : Determination Bool
  /-- 業として: as a business (determination). -/
  asBusiness : Determination Bool

def isEPIBusiness (f : Facts) : Bool :=
  f.asBusiness.value &&
    (f.deals || f.intermediatesOrActsAsAgent || (f.managesForOthers && !f.managementCarvedOut.value))

/-- An AI agent service that buys a stablecoin *as agent* (代理) for its users,
without ever holding it, is inside Art 2(10)(2) and needs Art 62-3
registration. Non-custody does not help: (2) does not depend on holding. -/
theorem agent_purchase_needs_registration :
    isEPIBusiness { deals := false, intermediatesOrActsAsAgent := true, managesForOthers := false,
                    managementCarvedOut := ⟨false, "x"⟩, asBusiness := ⟨true, "x"⟩ } = true := by decide

end Disola.JP.EPI
