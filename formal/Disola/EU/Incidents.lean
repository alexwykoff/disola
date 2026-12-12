import Disola.Source

/-!
# Incident and breach notification clocks: DORA and GDPR

Corpus items `eu-l2-2025-301` (Commission Delegated Regulation (EU) 2025/301,
the DORA RTS on incident-report content and time limits, OJ original) and
`eu-gdpr` (Regulation (EU) 2016/679, OJ original).

Formalized: DORA RTS Art 5(1)(a) and 5(2) deadline for the initial
notification of a major ICT-related incident; Art 5(1)(b)-(c) intermediate and
final reports; GDPR Art 33(1) 72 hours. Times are whole hours.

Not formalized: what makes an incident "major" (Delegated Regulation
2024/1772, in the corpus), the weekend/holiday extension in Art 5(4)-(6), and
whether disola is a "financial entity" under DORA at all (it would more likely
be an ICT third-party service provider to one).
-/

namespace Disola.EU.Incidents

open Disola

def src_dora_5_1a : Source :=
  { corpusId := "eu-l2-2025-301", file := "regulations/eu/level2/eu-l2-2025-301.xhtml"
    sha256 := "052c6f97988fc7e0753c2fc64d7b9aa985b3aab309e4e6d7bfc54f11c4b83554"
    locator := "Delegated Reg (EU) 2025/301 Art 5(1)(a)"
    quote := "within four hours from the classification of the ICT-related incident as a major ICT-related incident and no later than 24 hours from the moment the financial entity has become aware of the ICT-related incident" }

def src_dora_5_2 : Source :=
  { corpusId := "eu-l2-2025-301", file := "regulations/eu/level2/eu-l2-2025-301.xhtml"
    sha256 := "052c6f97988fc7e0753c2fc64d7b9aa985b3aab309e4e6d7bfc54f11c4b83554"
    locator := "Delegated Reg (EU) 2025/301 Art 5(2)"
    quote := "Where the financial entity has not classified an ICT-related incident as major within 24 hours from the moment the financial entity has become aware" }

def src_gdpr_33 : Source :=
  { corpusId := "eu-gdpr", file := "regulations/eu/eu-gdpr.xhtml"
    sha256 := "962539af03738bf552319ff4ce42d69e5f95a576307c4dfed7bf87e81b646b9d"
    locator := "Reg (EU) 2016/679 Art 33(1)"
    quote := "not later than 72 hours after having become aware of it" }

/-! ## DORA initial notification -/

/-- Hours since awareness at which the incident was classified as major;
returns the deadline in hours since awareness. -/
def initialDeadline (classifiedAt : Nat) : Nat :=
  if classifiedAt ≤ 24 then min (classifiedAt + 4) 24 else classifiedAt + 4

theorem never_more_than_four_hours_after_classification (c : Nat) :
    initialDeadline c ≤ c + 4 := by
  unfold initialDeadline; split <;> omega

/-- **Finding: classifying later can buy time.** Classify at hour 23 and the
deadline is hour 24 (one hour to file). Classify at hour 25 and it is hour 29
(four hours). Classifying at hour 24 leaves zero hours. -/
theorem later_classification_later_deadline :
    initialDeadline 23 = 24 ∧ initialDeadline 25 = 29 ∧ initialDeadline 24 = 24 := by decide

/-- Hours left to file after classifying: 1 at hour 23, 4 at hour 25. A
runbook rule like "file within N hours of awareness" is wrong one way or the
other. -/
theorem time_left_jumps : initialDeadline 23 - 23 = 1 ∧ initialDeadline 25 - 25 = 4 := by decide

/-- Art 5(1)(b): intermediate report within 72 hours of the initial one. -/
def intermediateDeadline (initialSubmittedAt : Nat) : Nat := initialSubmittedAt + 72

/-! ## GDPR Art 33(1) -/

/-- Late notification is not forbidden outright: it must come with reasons.
"where feasible" leaves the 72 hours soft. -/
def gdprNeedsReasons (notifiedAt : Nat) : Bool := decide (notifiedAt > 72)

/-- A breach that is also a major ICT incident runs two clocks from the same
awareness: the DORA initial notification is never later than the GDPR one
when classified within 68 hours. -/
theorem dora_before_gdpr (c : Nat) (h : c ≤ 68) : initialDeadline c ≤ 72 := by
  unfold initialDeadline; split <;> omega

/-! ## 2025/301 Art 5(4)-(6): weekends and bank holidays -/

def src_dora_5_4 : Source :=
  { corpusId := "eu-l2-2025-301", file := "regulations/eu/level2/eu-l2-2025-301.xhtml"
    sha256 := "052c6f97988fc7e0753c2fc64d7b9aa985b3aab309e4e6d7bfc54f11c4b83554"
    locator := "Delegated Reg (EU) 2025/301 Art 5(4)"
    quote := "the financial entity may submit the initial notification, intermediate or final reports by noon of the next working day" }

def src_dora_5_5 : Source :=
  { corpusId := "eu-l2-2025-301", file := "regulations/eu/level2/eu-l2-2025-301.xhtml"
    sha256 := "052c6f97988fc7e0753c2fc64d7b9aa985b3aab309e4e6d7bfc54f11c4b83554"
    locator := "Delegated Reg (EU) 2025/301 Art 5(5)"
    quote := "Paragraph 4 shall not apply for the submission of an initial notification or an intermediate report by credit institutions, central counterparties, operators of trading venues, and other financial entities identified as essential or important entities" }

inductive Report where
  | initial | intermediate | final
  deriving DecidableEq, Repr

/-- Effective deadline (an absolute hour index). `deadline` is the Art 5(1)
deadline; `onNonWorkingDay` whether it falls on a weekend or national bank
holiday; `nextWorkingNoon` the hour index of noon on the next working day
(calendar facts are inputs). `excluded` = credit institution, CCP, trading
venue, NIS2 essential/important entity (5(5)), or designated by the NCA (5(6)). -/
def effectiveDeadline (r : Report) (deadline : Nat) (onNonWorkingDay : Bool) (nextWorkingNoon : Nat)
    (excluded : Bool) : Nat :=
  if onNonWorkingDay && (r == .final || !excluded) then max deadline nextWorkingNoon else deadline

/-- A payment institution whose 4-hour deadline lands at Saturday 03:00
(hour 3) may file by Monday noon (hour 60); a credit institution may not. -/
theorem weekend_relief_not_for_banks :
    effectiveDeadline .initial 3 true 60 false = 60 ∧ effectiveDeadline .initial 3 true 60 true = 3 := by
  decide

/-- The final report always gets the relief (5(5) names only initial and
intermediate). -/
theorem final_always_relieved (d n : Nat) (ex : Bool) :
    effectiveDeadline .final d true n ex = max d n := by
  simp [effectiveDeadline]

/-! ## GDPR Art 12(3): data subject requests; Art 34 notifying people -/

def src_gdpr_12_3 : Source :=
  { corpusId := "eu-gdpr", file := "regulations/eu/eu-gdpr.xhtml"
    sha256 := "962539af03738bf552319ff4ce42d69e5f95a576307c4dfed7bf87e81b646b9d"
    locator := "Reg (EU) 2016/679 Art 12(3)"
    quote := "within one month of receipt of the request. That period may be extended by two further months where necessary, taking into account the complexity and number of the requests" }

def src_gdpr_34 : Source :=
  { corpusId := "eu-gdpr", file := "regulations/eu/eu-gdpr.xhtml"
    sha256 := "962539af03738bf552319ff4ce42d69e5f95a576307c4dfed7bf87e81b646b9d"
    locator := "Reg (EU) 2016/679 Art 34(1)"
    quote := "When the personal data breach is likely to result in a high risk to the rights and freedoms of natural persons, the controller shall communicate the personal data breach to the data subject without undue delay." }

/-- Months after receipt within which to respond to an access/erasure/etc.
request. The extension needs (i) necessity (a determination) and (ii)
telling the person within the first month. -/
def responseMonths (extensionNecessary : Determination Bool) (toldWithinFirstMonth : Bool) : Nat :=
  if extensionNecessary.value && toldWithinFirstMonth then 3 else 1

/-- Missing the first-month notice forfeits the extension, however complex
the request. -/
theorem late_extension_notice_forfeits : responseMonths ⟨true, "x"⟩ false = 1 := rfl

/-- Art 34: individuals are told only on "likely ... high risk" (a
determination), with no fixed clock; the authority (Art 33) unless the
breach is unlikely to result in a risk, within 72 hours. -/
def notifyIndividuals (highRisk : Determination Bool) : Bool := highRisk.value

end Disola.EU.Incidents
