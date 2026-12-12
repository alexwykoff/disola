import Disola.Source

/-!
# DORA: when is an ICT incident "major"? (Delegated Regulation 2024/1772)

Arts 8 and 9 of Commission Delegated Regulation (EU) 2024/1772 (RTS under
DORA Art 18(3)). Whether an incident is major is what starts the reporting
clock modelled in `Disola.EU.Incidents` (2025/301 Art 5).

Inputs that are judgments, not counts, are `Determination`s: reputational
impact (Art 2), "relevant" clients (Art 1(3)), adverse data-loss impact on
business objectives (Art 9(5)(a)), and whether the service is critical
(Art 6). Counts must be estimated where unknown (Art 1(5)); the model takes
whatever number the entity settles on.
-/

namespace Disola.EU.DORAMajor

open Disola

def src_8_1 : Source :=
  { corpusId := "eu-l2-2024-1772", file := "regulations/eu/level2/eu-l2-2024-1772.xhtml"
    sha256 := "ff97c2c669031563bfe256ae39a06f9d07b9136267577e447f1ac339265816c0"
    locator := "Delegated Reg 2024/1772 Art 8(1)"
    quote := "where it has affected critical services as referred to in Article 6 and where either of the following conditions is fulfilled: (a) the materiality threshold referred to in Article 9(5), point (b), is met; (b) two or more of the other materiality thresholds referred to in Articles 9(1) to (6) are met." }

def src_8_2 : Source :=
  { corpusId := "eu-l2-2024-1772", file := "regulations/eu/level2/eu-l2-2024-1772.xhtml"
    sha256 := "ff97c2c669031563bfe256ae39a06f9d07b9136267577e447f1ac339265816c0"
    locator := "Delegated Reg 2024/1772 Art 8(2)"
    quote := "they have occurred at least twice within 6 months" }

def src_9_1 : Source :=
  { corpusId := "eu-l2-2024-1772", file := "regulations/eu/level2/eu-l2-2024-1772.xhtml"
    sha256 := "ff97c2c669031563bfe256ae39a06f9d07b9136267577e447f1ac339265816c0"
    locator := "Delegated Reg 2024/1772 Art 9(1)(a)-(b)"
    quote := "the number of affected clients is higher than 10 % of all clients using the affected service; (b) the number of affected clients using the affected service is higher than 100 000" }

def src_9_1e : Source :=
  { corpusId := "eu-l2-2024-1772", file := "regulations/eu/level2/eu-l2-2024-1772.xhtml"
    sha256 := "ff97c2c669031563bfe256ae39a06f9d07b9136267577e447f1ac339265816c0"
    locator := "Delegated Reg 2024/1772 Art 9(1)(e)"
    quote := "the amount of affected transactions is higher than 10 % of the daily average value of transactions carried out by the financial entity related to the affected service" }

def src_9_3 : Source :=
  { corpusId := "eu-l2-2024-1772", file := "regulations/eu/level2/eu-l2-2024-1772.xhtml"
    sha256 := "ff97c2c669031563bfe256ae39a06f9d07b9136267577e447f1ac339265816c0"
    locator := "Delegated Reg 2024/1772 Art 9(3)"
    quote := "the duration of the incident is longer than 24 hours; (b) the service downtime is longer than 2 hours for ICT services that support critical or important functions" }

def src_9_5b : Source :=
  { corpusId := "eu-l2-2024-1772", file := "regulations/eu/level2/eu-l2-2024-1772.xhtml"
    sha256 := "ff97c2c669031563bfe256ae39a06f9d07b9136267577e447f1ac339265816c0"
    locator := "Delegated Reg 2024/1772 Art 9(5)(b)"
    quote := "any successful, malicious and unauthorised access not covered by point (a) occurs to network and information systems, where such access may result in data losses" }

def src_9_6 : Source :=
  { corpusId := "eu-l2-2024-1772", file := "regulations/eu/level2/eu-l2-2024-1772.xhtml"
    sha256 := "ff97c2c669031563bfe256ae39a06f9d07b9136267577e447f1ac339265816c0"
    locator := "Delegated Reg 2024/1772 Art 9(6)"
    quote := "have exceeded or are likely to exceed 100 000 euro" }

structure Incident where
  criticalServicesAffected : Determination Bool     -- Art 6
  -- Art 9(1) inputs
  clientsAffected : Nat
  clientsTotal : Nat
  counterpartsAffected : Nat
  counterpartsTotal : Nat
  txCountAffected : Nat
  txCountDailyAvg : Nat
  txValueAffected : Nat          -- euro cents
  txValueDailyAvg : Nat          -- euro cents
  relevantClientsAffected : Determination Bool      -- Art 1(3) / 9(1)(f)
  reputational : Determination Bool                 -- Art 2 / 9(2)
  durationMinutes : Nat
  downtimeMinutes : Nat
  supportsCriticalFunction : Bool                   -- 9(3)(b) qualifier
  memberStatesImpacted : Nat                        -- 9(4)
  dataLossAdverse : Determination Bool              -- 9(5)(a)
  maliciousUnauthorisedAccess : Bool                -- 9(5)(b)
  accessMayResultInDataLoss : Determination Bool    -- 9(5)(b) qualifier
  costsEurCents : Nat                               -- 9(6), without recoveries (Art 7(1))

/-- "higher than p %" of total, exact in integers: 100·x > p·total. -/
def over (pct x total : Nat) : Bool := decide (100 * x > pct * total)

def t_clients (i : Incident) : Bool :=
  over 10 i.clientsAffected i.clientsTotal || decide (i.clientsAffected > 100000)
  || over 30 i.counterpartsAffected i.counterpartsTotal
  || over 10 i.txCountAffected i.txCountDailyAvg
  || over 10 i.txValueAffected i.txValueDailyAvg
  || i.relevantClientsAffected.value
def t_reputation (i : Incident) : Bool := i.reputational.value
def t_duration (i : Incident) : Bool :=
  decide (i.durationMinutes > 24 * 60) || (i.supportsCriticalFunction && decide (i.downtimeMinutes > 120))
def t_geo (i : Incident) : Bool := decide (i.memberStatesImpacted ≥ 2)
def t_dataA (i : Incident) : Bool := i.dataLossAdverse.value
def t_economic (i : Incident) : Bool := decide (i.costsEurCents > 10000000)

/-- Art 9(5) is one criterion with two points. 8(1)(a) singles out point (b);
8(1)(b) counts "the other materiality thresholds". Reading adopted: the
"other" thresholds are 9(1), 9(2), 9(3), 9(4), 9(5)(a), 9(6) — six of them.
(Alternative: count 9(5) as one threshold including (b). Under 8(1)(a) the
difference never matters, because (b) alone already suffices.) -/
def otherCount (i : Incident) : Nat :=
  [t_clients i, t_reputation i, t_duration i, t_geo i, t_dataA i, t_economic i].countP id

def isMajor (i : Incident) : Bool :=
  i.criticalServicesAffected.value
    && ((i.maliciousUnauthorisedAccess && i.accessMayResultInDataLoss.value) || decide (otherCount i ≥ 2))

/-- Base: nothing happened except that a critical service was touched. -/
def quiet : Incident :=
  { criticalServicesAffected := ⟨true, "x"⟩, clientsAffected := 0, clientsTotal := 1000,
    counterpartsAffected := 0, counterpartsTotal := 10, txCountAffected := 0, txCountDailyAvg := 1000,
    txValueAffected := 0, txValueDailyAvg := 100000000, relevantClientsAffected := ⟨false, "x"⟩,
    reputational := ⟨false, "x"⟩, durationMinutes := 30, downtimeMinutes := 0,
    supportsCriticalFunction := true, memberStatesImpacted := 1, dataLossAdverse := ⟨false, "x"⟩,
    maliciousUnauthorisedAccess := false, accessMayResultInDataLoss := ⟨true, "x"⟩,
    costsEurCents := 0 }

/-- Art 6 is a gate: without critical services affected, nothing is major,
however large. -/
theorem not_critical_never_major (i : Incident) (h : i.criticalServicesAffected.value = false) :
    isMajor i = false := by
  simp [isMajor, h]

/-- An agent or solver getting malicious, unauthorised access to the systems
behind a critical service (e.g. bypassing the mandate check), where that
access may result in data losses (a determination, assumed true here), is
major on its own, with zero clients, zero euros and 30 minutes. That starts the 4h/24h
clock in `Disola.EU.Incidents`. -/
theorem malicious_access_alone_is_major :
    isMajor { quiet with maliciousUnauthorisedAccess := true } = true := by decide

/-- One threshold is never enough: every client of the service affected is
still not major if no other threshold is met... -/
theorem one_threshold_not_enough :
    isMajor { quiet with clientsAffected := 1000 } = false := by decide

/-- ...but adding the 2-hour downtime on a critical function makes it major. -/
theorem two_thresholds_major :
    isMajor { quiet with clientsAffected := 1000, downtimeMinutes := 121 } = true := by decide

/-- Strictness at the boundary: exactly 10 % of clients and exactly 2 hours of
downtime meet neither threshold. -/
theorem boundaries_strict :
    isMajor { quiet with clientsAffected := 100, downtimeMinutes := 120 } = false := by decide

/-- Art 8(2) recurring incidents: ≥ 2 within 6 months, same apparent root cause,
and collectively major. The "collective" incident is an input (how to
aggregate durations etc. is not specified in the text). Not applicable to
microenterprises and Art 16(1) entities. -/
def recurringMajor (occurrencesIn6Months : Nat) (sameRootCause : Determination Bool)
    (collective : Incident) (exempt : Bool) : Bool :=
  !exempt && decide (occurrencesIn6Months ≥ 2) && sameRootCause.value && isMajor collective

/-! ## Art 10: significant cyber threats (voluntary notification) -/

def src_10 : Source :=
  { corpusId := "eu-l2-2024-1772", file := "regulations/eu/level2/eu-l2-2024-1772.xhtml"
    sha256 := "ff97c2c669031563bfe256ae39a06f9d07b9136267577e447f1ac339265816c0"
    locator := "Delegated Reg 2024/1772 Art 10"
    quote := "a cyber threat shall be considered significant where all of the following conditions are fulfilled" }

/-- All three: (a) could affect critical functions or others, (b) high
probability, (c) could meet Art 6 criticality or the 9(1) or 9(4)
thresholds. (a) and (b) are judgments. Reporting is voluntary (DORA Art
19(2)), so this classifies; it imposes nothing. -/
def significantThreat (couldAffectCritical highProbability : Determination Bool)
    (wouldMeetCriticality wouldMeet91 wouldMeet94 : Bool) : Bool :=
  couldAffectCritical.value && highProbability.value && (wouldMeetCriticality || wouldMeet91 || wouldMeet94)

/-! ## Art 11: relevance to other Member States' authorities -/

def src_11 : Source :=
  { corpusId := "eu-l2-2024-1772", file := "regulations/eu/level2/eu-l2-2024-1772.xhtml"
    sha256 := "ff97c2c669031563bfe256ae39a06f9d07b9136267577e447f1ac339265816c0"
    locator := "Delegated Reg 2024/1772 Art 11"
    quote := "whether the incident has a root cause originating from another Member State or whether the incident has or has had a significant impact in another Member State" }

/-- For a vendor serving entities in several Member States (e.g. disola as
an ICT third party), an incident whose root cause sits in disola's home
Member State is "relevant" to every other Member State's authority whose
entities report it. -/
def relevantElsewhere (rootCauseInOtherMS : Bool) (significantImpactInOtherMS : Determination Bool) : Bool :=
  rootCauseInOtherMS || significantImpactInOtherMS.value

end Disola.EU.DORAMajor
