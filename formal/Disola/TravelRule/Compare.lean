import Disola.Source
import Disola.US.TravelRule
import Disola.EU.TFR

/-!
# Travel rule across jurisdictions

One model of "what originator information must go with a crypto transfer,
and what extra checks apply to self-hosted wallets", for six regimes. Each
input value is in that jurisdiction's currency, minor units, supplied by the
caller; nothing converts currencies.

Sources (all quoted below and checked):
* US: 31 CFR 1010.410(f) (see `Disola.US.TravelRule`).
* EU: Reg 2023/1113 Art 14 (see `Disola.EU.TFR`).
* UK: Money Laundering Regulations 2017 regs 64C and 64G (fetch-on-demand).
* HK: Cap. 615 Sch. 2 s. 13A.
* JP: Act on Prevention of Transfer of Criminal Proceeds Arts 10-3, 10-5. The
  statute delegates *which* items to send to a ministerial ordinance
  (主務省令) that is not in the corpus; "full" for JP is an assumption.
* CH: AMLO-FINMA Art 10 (payment orders). That Art 10 covers crypto
  transfers rests on FINMA Guidance 02/2019, which is **not in the corpus**;
  treat the CH row as unverified. Art 10(2)'s domestic simplification is
  ignored.

Simplifications, stated once: one "basic" tier (names, account or transaction
id) and one "full" tier (adds address / ID number / date and place of birth);
cross-border vs domestic only where the text distinguishes it; batch rules,
intermediaries and beneficiary-side duties ignored.
-/

namespace Disola.TravelRule

open Disola

def src_uk_64c4 : Source :=
  { corpusId := "uk-mlrs-2017", file := "regulations/uk/uk-mlrs-2017.xml"
    sha256 := "e773d159697db8c848cf24b37521462bde7ec37708cbc900b204284b0f2174ba"
    locator := "SI 2017/692 reg 64C(4)"
    quote := "Where paragraph (3) does not apply and the transfer is equal to or exceeds the equivalent in cryptoassets of £800 in value" }

def src_uk_64g : Source :=
  { corpusId := "uk-mlrs-2017", file := "regulations/uk/uk-mlrs-2017.xml"
    sha256 := "e773d159697db8c848cf24b37521462bde7ec37708cbc900b204284b0f2174ba"
    locator := "SI 2017/692 reg 64G(1)"
    quote := "A cryptoasset business involved in an unhosted wallet transfer may request from its customer" }

def src_hk_13a3 : Source :=
  { corpusId := "hk-cap615", file := "regulations/hk/hk-cap615.en.xml"
    sha256 := "dfd14b85bccb9cdd56ed254d933594ae1769e9fc61228a3dc6d5130d0dceac6c"
    locator := "Cap. 615 Sch. 2 s. 13A(3)"
    quote := "Subsection (2)(c) does not apply to a virtual asset transfer involving virtual assets that amount to less than $8,000." }

def src_jp_10_5 : Source :=
  { corpusId := "jp-419AC0000000022", file := "regulations/jp/jp-419AC0000000022.xml"
    sha256 := "b83e7732ceee930145316a9a23f9c676093ad60dde76ae25ce4c2a3e16fc1cd8"
    locator := "犯罪収益移転防止法 第十条の五第一項 (Art 10-5(1))"
    quote := "暗号資産交換業者は、顧客から依頼を受けて暗号資産の移転を行う場合において" }

def src_jp_10_3 : Source :=
  { corpusId := "jp-419AC0000000022", file := "regulations/jp/jp-419AC0000000022.xml"
    sha256 := "b83e7732ceee930145316a9a23f9c676093ad60dde76ae25ce4c2a3e16fc1cd8"
    locator := "犯罪収益移転防止法 第十条の三第一項 (Art 10-3(1), electronic payment instruments)"
    quote := "電子決済手段等取引業者は、顧客から依頼を受けて電子決済手段の移転を行う場合において" }

def src_ch_10 : Source :=
  { corpusId := "ch-sr955_033_0", file := "regulations/ch/ch-sr955_033_0.deu.xml"
    sha256 := "050d0982b4e4feb283b01139b04705d6b4cb5761b001c1d36a4378a06f36d617"
    locator := "GwV-FINMA Art. 10 Abs. 1"
    quote := "Der Finanzintermediär der Auftraggeberin oder des Auftraggebers gibt bei Zahlungsaufträgen den Namen, die Kontonummer und die Adresse der Auftraggeberin oder des Auftraggebers sowie den Namen und die Kontonummer der begünstigten Person an." }

inductive Jur where
  | us | eu | uk | hk | jp | ch
  deriving DecidableEq, Repr

inductive Info where
  | nothing | basic | full
  deriving DecidableEq, Repr, Ord

structure Transfer where
  /-- Value in the jurisdiction's own currency, minor units. -/
  localValue : Nat
  /-- Counterparty is a regulated provider (vs a self-hosted / unhosted wallet). -/
  toProvider : Bool
  /-- UK only: every business in the chain is in the UK (reg 64C(3)). -/
  allDomestic : Bool

/-- Information the originator's provider must send to the beneficiary's
provider. For a self-hosted destination there is no one to send it to; see
`selfHostedDuty`. -/
def mustSend : Jur → Transfer → Info
  | .us, t => if t.localValue ≥ 300000 then .full else .nothing
  | .eu, t => if t.toProvider then .full else .nothing
  | .uk, t => if !t.toProvider then .nothing
               else if t.allDomestic then .basic
               else if t.localValue ≥ 80000 then .full else .basic
  | .hk, t => if !t.toProvider then .nothing
               else if t.localValue ≥ 800000 then .full else .basic
  | .jp, t => if t.toProvider then .full else .nothing
  | .ch, t => if t.toProvider then .full else .nothing

inductive SelfHostedDuty where
  | none | mayRequest | obtainHold | obtainHoldAssessOwnership
  deriving DecidableEq, Repr

/-- Duties for a transfer to a self-hosted wallet. US, HK, JP, CH texts in the
corpus impose none specific to self-hosted wallets in these provisions (other
CDD and sanctions duties still apply). -/
def selfHostedDuty : Jur → Transfer → SelfHostedDuty
  | .eu, t => if t.localValue > 100000 then .obtainHoldAssessOwnership else .obtainHold
  | .uk, _ => .mayRequest
  | _, _ => .none

/-- **No single threshold works.** For a one-unit transfer between providers,
the EU, JP and CH models want full information, the UK and HK want basic,
the US wants nothing. -/
theorem one_unit_transfer :
    let t : Transfer := ⟨1, true, false⟩
    mustSend .us t = .nothing ∧ mustSend .eu t = .full ∧ mustSend .uk t = .basic ∧
    mustSend .hk t = .basic ∧ mustSend .jp t = .full ∧ mustSend .ch t = .full := by decide

/-- The only uniform policy for provider-to-provider transfers that meets all
six models is to send full information always. -/
def sendFullAlways (_ : Transfer) : Info := .full

theorem send_full_always_sufficient (j : Jur) (t : Transfer) :
    mustSend j t = .nothing ∨ mustSend j t = .basic ∨ mustSend j t = sendFullAlways t := by
  cases j <;> simp only [mustSend, sendFullAlways] <;> split <;> (try split) <;> (try split) <;> simp

/-- Self-hosted wallets: the EU obliges, the UK permits, the others are
silent in these provisions. -/
theorem self_hosted_split :
    let t : Transfer := ⟨200000, false, false⟩
    selfHostedDuty .eu t = .obtainHoldAssessOwnership ∧ selfHostedDuty .uk t = .mayRequest ∧
    selfHostedDuty .jp t = .none := by decide

/-- Consistency with the per-jurisdiction modules. -/
theorem agrees_with_us_module (v : Nat) :
    (mustSend .us ⟨v, true, false⟩ = .full) ↔ Disola.US.TravelRule.requiredFields v false ≠ [] := by
  simp only [mustSend, Disola.US.TravelRule.requiredFields, Disola.US.TravelRule.threshold]
  by_cases h : 300000 ≤ v
  · simp [h, Disola.US.TravelRule.transmittorFields]
  · simp [h]

end Disola.TravelRule
