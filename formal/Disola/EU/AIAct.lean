import Disola.Source
import Disola.Date

/-!
# EU AI Act (Regulation (EU) 2024/1689): application dates, before and after
# the 2026 amendment

Art 113 in the original OJ text and in the consolidated text as of
2026-07-27, which incorporates Regulation (EU) 2026/1744 of 8 July 2026 (M1).
Annex III point 5(b) (creditworthiness) is quoted because it is the only
Annex III item close to disola's domain; whether disola's own scoring
(e.g. solver reputation, agent risk) is "creditworthiness of natural
persons" is a determination, and on a plain reading it is not.

Obligations themselves (high-risk requirements, Art 50 transparency) are
standards ("appropriate", "sufficient") and are not formalized.
-/

namespace Disola.EU.AIAct

open Disola

def src_113_orig_c : Source :=
  { corpusId := "eu-ai-act", file := "regulations/eu/eu-ai-act.xhtml"
    sha256 := "8f0b656302f9864cc87e040c371f209a9d65ae1a6cecc25ca5eb737e872d721a"
    locator := "AI Act Art 113(c), original OJ text"
    quote := "Article 6(1) and the corresponding obligations in this Regulation shall apply from 2 August 2027" }

def src_113_general : Source :=
  { corpusId := "eu-ai-act", file := "regulations/eu/eu-ai-act.xhtml"
    sha256 := "8f0b656302f9864cc87e040c371f209a9d65ae1a6cecc25ca5eb737e872d721a"
    locator := "AI Act Art 113, second paragraph, original OJ text"
    quote := "It shall apply from 2 August 2026. However:" }

def src_113_cons_c_i : Source :=
  { corpusId := "eu-ai-act", file := "regulations/eu/eu-ai-act.consolidated.xhtml"
    sha256 := "5e7719f77e8a606b257dc25958ee3222c4383300a5a34270a5b850a2ce8b8715"
    locator := "AI Act Art 113(c)(i), consolidated 2026-07-27 (as amended by 2026/1744)"
    quote := "2 December 2027 as regards AI systems classified as high-risk pursuant to Article 6(2) and Annex III" }

def src_113_cons_c_ii : Source :=
  { corpusId := "eu-ai-act", file := "regulations/eu/eu-ai-act.consolidated.xhtml"
    sha256 := "5e7719f77e8a606b257dc25958ee3222c4383300a5a34270a5b850a2ce8b8715"
    locator := "AI Act Art 113(c)(ii), consolidated 2026-07-27 (as amended by 2026/1744)"
    quote := "2 August 2028 as regards AI systems classified as high-risk pursuant to Article 6(1) and Annex I" }

def src_annex3_5b : Source :=
  { corpusId := "eu-ai-act", file := "regulations/eu/eu-ai-act.consolidated.xhtml"
    sha256 := "5e7719f77e8a606b257dc25958ee3222c4383300a5a34270a5b850a2ce8b8715"
    locator := "AI Act Annex III point 5(b)"
    quote := "AI systems intended to be used to evaluate the creditworthiness of natural persons or establish their credit score, with the exception of AI systems used for the purpose of detecting financial fraud" }

inductive Part where
  | chaptersI_II          -- definitions, AI literacy, prohibited practices
  | gpaiAndGovernance     -- Ch III s4, Ch V, VII, XII, Art 78 (except Art 101)
  | highRiskAnnexIII      -- Art 6(2): Annex III use cases
  | highRiskAnnexI        -- Art 6(1): products under Annex I legislation
  | rest                  -- everything else, incl. Art 50 transparency
  deriving DecidableEq, Repr

def appliesOriginal : Part → Date
  | .chaptersI_II => ⟨2025, 2, 2⟩
  | .gpaiAndGovernance => ⟨2025, 8, 2⟩
  | .highRiskAnnexIII => ⟨2026, 8, 2⟩   -- no specific date: falls under the general date
  | .highRiskAnnexI => ⟨2027, 8, 2⟩
  | .rest => ⟨2026, 8, 2⟩

/-- Consolidated text. Not modelled: the 2 December 2026 date for the new
Art 5(1)(ba)/(bb), (1a), (1b) prohibitions, and 27 July 2026 for Arts 102-110. -/
def appliesAmended : Part → Date
  | .highRiskAnnexIII => ⟨2027, 12, 2⟩
  | .highRiskAnnexI => ⟨2028, 8, 2⟩
  | p => appliesOriginal p

/-- Annex III high-risk obligations moved by 487 days (2026-08-02 → 2027-12-02). -/
theorem annexIII_delay :
    (appliesAmended .highRiskAnnexIII).toDays - (appliesOriginal .highRiskAnnexIII).toDays = 487 := by
  decide

/-- Annex I moved by exactly one year (366 days: 2028 is a leap year). -/
theorem annexI_delay :
    (appliesAmended .highRiskAnnexI).toDays - (appliesOriginal .highRiskAnnexI).toDays = 366 := by
  decide

/-- As of today (2026-12-12), the general date has passed but Annex III
obligations do not yet apply under the amended text. Anyone relying on the
original text, or on pre-July-2026 commentary, has the wrong date. -/
theorem today_annexIII_not_yet :
    (Date.le (appliesAmended .rest) ⟨2026, 12, 12⟩ = true) ∧
    (Date.le (appliesAmended .highRiskAnnexIII) ⟨2026, 12, 12⟩ = false) := by
  decide

end Disola.EU.AIAct
