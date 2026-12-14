import Disola.Source

/-!
# Hong Kong Stablecoins Ordinance (Cap. 656)

s. 4 (specified stablecoin), s. 5(1)(a) (regulated stablecoin activity),
s. 8 (licensing offence), s. 9 (offering offence and its four exceptions),
Sch. 2 s. 5(2) (reserve pool at market value ≥ par at all times) and the
HK$25,000,000 paid-up capital criterion (Sch. 2 s. 4(2)). English text, version 2026-09-10.

Not modelled: HKMA guidelines (redemption timing, reserve composition),
Gazette notices under s. 4(2) and s. 9(3) (none in the corpus, so the set of
"specified" classes of offerees is treated as an input), and what counts as
an "offer" (determination).
-/

namespace Disola.HK.Stablecoin

open Disola

def src_s4 : Source :=
  { corpusId := "hk-cap656", file := "regulations/hk/hk-cap656.en.xml"
    sha256 := "d31629f86cf475d5a835646dd7dfe0f75e6ae2f4eaffe171ebe9ecb593f9dd4f"
    locator := "Cap. 656 s. 4(1)(a)"
    quote := "a stablecoin that purports to maintain a stable value with reference wholly to" }

def src_s5 : Source :=
  { corpusId := "hk-cap656", file := "regulations/hk/hk-cap656.en.xml"
    sha256 := "d31629f86cf475d5a835646dd7dfe0f75e6ae2f4eaffe171ebe9ecb593f9dd4f"
    locator := "Cap. 656 s. 5(1)(a)(ii)"
    quote := "the person issues a specified stablecoin in a place outside Hong Kong in the course of business, and the specified stablecoin purports to maintain a stable value with reference (whether wholly or partly) to Hong Kong dollars" }

def src_s8 : Source :=
  { corpusId := "hk-cap656", file := "regulations/hk/hk-cap656.en.xml"
    sha256 := "d31629f86cf475d5a835646dd7dfe0f75e6ae2f4eaffe171ebe9ecb593f9dd4f"
    locator := "Cap. 656 s. 8(2)(a)"
    quote := "a person licensed for the regulated stablecoin activity" }

def src_s9_1 : Source :=
  { corpusId := "hk-cap656", file := "regulations/hk/hk-cap656.en.xml"
    sha256 := "d31629f86cf475d5a835646dd7dfe0f75e6ae2f4eaffe171ebe9ecb593f9dd4f"
    locator := "Cap. 656 s. 9(1)"
    quote := "A person must not— (a) offer a specified stablecoin; or (b) hold the person out as offering a specified stablecoin." }

def src_s9_2a : Source :=
  { corpusId := "hk-cap656", file := "regulations/hk/hk-cap656.en.xml"
    sha256 := "d31629f86cf475d5a835646dd7dfe0f75e6ae2f4eaffe171ebe9ecb593f9dd4f"
    locator := "Cap. 656 s. 9(2)(a)(ii)"
    quote := "the issue of the specified stablecoin is authorized by a licence (whether or not held by the person)" }

def src_s9_2b : Source :=
  { corpusId := "hk-cap656", file := "regulations/hk/hk-cap656.en.xml"
    sha256 := "d31629f86cf475d5a835646dd7dfe0f75e6ae2f4eaffe171ebe9ecb593f9dd4f"
    locator := "Cap. 656 s. 9(2)(b)(iii)"
    quote := "the person to whom the specified stablecoin is offered is a person, or a person of a class, specified under subsection (3)" }

def src_reserve : Source :=
  { corpusId := "hk-cap656", file := "regulations/hk/hk-cap656.en.xml"
    sha256 := "d31629f86cf475d5a835646dd7dfe0f75e6ae2f4eaffe171ebe9ecb593f9dd4f"
    locator := "Cap. 656 Sch. 2 s. 5(2)"
    quote := "must at all times be at least equal to the par value of the outstanding specified stablecoins of the type in circulation" }

def src_capital : Source :=
  { corpusId := "hk-cap656", file := "regulations/hk/hk-cap656.en.xml"
    sha256 := "d31629f86cf475d5a835646dd7dfe0f75e6ae2f4eaffe171ebe9ecb593f9dd4f"
    locator := "Cap. 656 Sch. 2 s. 4(2)(a)(i)"
    quote := "the paid-up share capital of the licensee is not less than— (i) $25,000,000" }

/-! ## s. 4 and s. 5(1)(a) -/

inductive Reference where
  | hkd | otherFiat | mixedWithHkd | nonFiat
  deriving DecidableEq, Repr

/-- s. 4(1)(a) restricted to official currencies (units of account / stores of
value specified by Gazette are not in corpus, so `nonFiat` is "not
specified"). -/
def isSpecified : Reference → Bool
  | .nonFiat => false
  | _ => true

/-- s. 5(1)(a)(i)/(ii): issuing in HK, or issuing abroad a coin referencing HKD
wholly or partly. (iii) (activities specified by notice) is not modelled. -/
def regulatedIssue (r : Reference) (issuedInHK : Determination Bool) : Bool :=
  isSpecified r &&
    (issuedInHK.value || r == .hkd || r == .mixedWithHkd)

theorem offshore_hkd_regulated : regulatedIssue .hkd ⟨false, "x"⟩ = true := by decide
theorem offshore_usd_not_regulated : regulatedIssue .otherFiat ⟨false, "x"⟩ = false := by decide

/-! ## s. 9: offering a specified stablecoin -/

structure OfferFacts where
  permittedOfferor : Bool          -- s. 9(5): licensee, VATP, SVF, Type 1 LC, AI
  issueLicensed : Bool             -- s. 9(2)(a)(ii): issue authorized by an HKMA licence
  issueProhibitedBy8 : Bool        -- s. 9(2)(b)(ii): issue is an unlicensed regulated activity
  offereeSpecified : Bool          -- s. 9(2)(b)(iii): Gazette class (input)
  ownIssueExempt : Bool            -- s. 9(2)(c): issuer exempt under s. 13(1)(a)
  offeringExempt : Bool            -- s. 9(2)(d): exempt under s. 13(3)(a)

def mayOffer (f : OfferFacts) : Bool :=
  (f.permittedOfferor && f.issueLicensed)
  || (f.permittedOfferor && !f.issueProhibitedBy8 && f.offereeSpecified)
  || f.ownIssueExempt
  || f.offeringExempt

/-- A licensed VA platform (a permitted offeror) offering an offshore,
non-HKD fiat stablecoin with no HKMA licence (its issue is therefore not
prohibited by s. 8, see `offshore_usd_not_regulated`) may offer it only to
persons in a Gazette-specified class. To anyone else the offer is an offence
under s. 9(1). For an agent acting for HK users this is the binding
constraint, not the issuer-side licence. -/
theorem unlicensed_offshore_coin_restricted :
    mayOffer { permittedOfferor := true, issueLicensed := false, issueProhibitedBy8 := false,
               offereeSpecified := false, ownIssueExempt := false, offeringExempt := false } = false := by
  decide

/-- A non-permitted offeror (e.g. an unlicensed agent operator) cannot rely on
(a) or (b), even for a licensed issuer's coin; only exemptions remain. -/
theorem non_permitted_needs_exemption (f : OfferFacts)
    (h1 : f.permittedOfferor = false) (h2 : f.ownIssueExempt = false) (h3 : f.offeringExempt = false) :
    mayOffer f = false := by
  simp [mayOffer, h1, h2, h3]

/-! ## Sch. 2: reserves and capital (amounts in cents of the reference asset / HKD) -/

def reserveOk (marketValue parOutstanding : Nat) : Bool := decide (marketValue ≥ parOutstanding)

/-- "at all times": a check at one moment is not compliance over an interval.
A trace is compliant only if every observation is. -/
def reserveOkOverTrace (obs : List (Nat × Nat)) : Bool := obs.all (fun p => reserveOk p.1 p.2)

theorem one_dip_breaks : reserveOkOverTrace [(100, 100), (99, 100), (100, 100)] = false := by decide

/-- Sch. 2 s. 4(2) applies only to a licensee that is not an authorized
institution (s. 2(2)), and (a) paid-up capital is an alternative to (b)
"other financial resources as approved by the Monetary Authority". The
approval in (b) is a determination. -/
def capitalOk (isAuthorizedInstitution : Bool) (paidUpHkdCents : Nat)
    (otherResourcesApproved : Determination Bool) : Bool :=
  isAuthorizedInstitution || decide (paidUpHkdCents ≥ 2500000000) || otherResourcesApproved.value

theorem capital_boundary :
    capitalOk false 2500000000 ⟨false, "x"⟩ = true ∧ capitalOk false 2499999999 ⟨false, "x"⟩ = false := by decide

/-! ## Sch. 2 s. 6: redemption -/

def src_red_2 : Source :=
  { corpusId := "hk-cap656", file := "regulations/hk/hk-cap656.en.xml"
    sha256 := "d31629f86cf475d5a835646dd7dfe0f75e6ae2f4eaffe171ebe9ecb593f9dd4f"
    locator := "Cap. 656 Sch. 2 s. 6(2)"
    quote := "honour the request as soon as practicable by paying the holder the par value of the specified stablecoin, after deducting any fees mentioned in subsection (1)(c)" }

/-- Amount paid on a valid request (cents of the reference asset): par less
a fee that must be "reasonable" (a determination). An unreasonable fee
is a breach; the model returns `none` for that case. Timing is "as soon
as practicable": no fixed clock, unlike the OCC rule's 2 business days
(`Disola.US.OCCStablecoin`). -/
def redemptionPayout (par fee : Nat) (feeReasonable : Determination Bool) : Option Nat :=
  if feeReasonable.value then some (par - fee) else none

end Disola.HK.Stablecoin
