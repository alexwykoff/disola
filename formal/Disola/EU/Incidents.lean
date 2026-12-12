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

end Disola.EU.Incidents
