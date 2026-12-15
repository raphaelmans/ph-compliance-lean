import PhComplianceLean.Model

/-!
  PhComplianceLean.Checks

  Synthetic documentation firewall, citation-graph & negative fail-closed proofs.
  DISCLAIMER: Synthetic research fixtures only — NOT official Philippine law or legal advice.
-/
namespace PhComplianceLean.Checks

open PhComplianceLean

def sampleRegistry : List CitationEntry := [
  { id := "CIT-RA-863", docSlug := "entity-tax-overview", headingAnchor := "entity-options", status := .active },
  { id := "CIT-RA-11232", docSlug := "entity-tax-overview", headingAnchor := "entity-options", status := .active },
  { id := "CIT-RA-11534", docSlug := "entity-tax-overview", headingAnchor := "tax-tiers", status := .active },
  { id := "CIT-RA-11976", docSlug := "entity-tax-overview", headingAnchor := "tax-tiers", status := .active },
  { id := "CIT-RA-10173", docSlug := "data-privacy-overview", headingAnchor := "baseline", status := .active },
  { id := "CIT-NPC-2022-04", docSlug := "data-privacy-overview", headingAnchor := "registration", status := .active },
  { id := "CIT-BSP-1198", docSlug := "platform-guardrails", headingAnchor := "payment-boundaries", status := .active },
  { id := "CIT-BIR-ARF-500-LEGACY", docSlug := "entity-tax-overview", headingAnchor := "tax-tiers", status := .superseded }
]

def samplePublishedDocs : List ResearchDoc := [
  {
    slug := "entity-tax-overview", isPublic := true,
    anchors := ["entity-options", "tax-tiers"],
    citedIds := ["CIT-RA-863", "CIT-RA-11232", "CIT-RA-11534", "CIT-RA-11976"],
    reviewedBy := none, claimsCounselVerified := false
  },
  {
    slug := "data-privacy-overview", isPublic := true,
    anchors := ["baseline", "registration"],
    citedIds := ["CIT-RA-10173", "CIT-NPC-2022-04"],
    reviewedBy := none, claimsCounselVerified := false
  },
  {
    slug := "platform-guardrails", isPublic := true,
    anchors := ["payment-boundaries"],
    citedIds := ["CIT-BSP-1198"],
    reviewedBy := none, claimsCounselVerified := false
  }
]

theorem sample_firewall_holds : firewallPasses samplePublishedDocs = true := by decide
theorem sample_citations_all_resolve_active : citationsPass sampleRegistry samplePublishedDocs = true := by decide
theorem sample_review_attribution_honest : reviewAttributionHonest samplePublishedDocs = true := by decide

/-- Negative checks proved as theorems: defective bundles and obsolete/suspended steps MUST evaluate to `false`. -/
theorem private_doc_fails_firewall :
    firewallPasses [{ slug := "internal-draft", isPublic := false, anchors := [], citedIds := [], reviewedBy := none, claimsCounselVerified := false }] = false := by decide

theorem superseded_citation_fails_check :
    citationsPass sampleRegistry [{ slug := "entity-tax-overview", isPublic := true, anchors := ["tax-tiers"], citedIds := ["CIT-BIR-ARF-500-LEGACY"], reviewedBy := none, claimsCounselVerified := false }] = false := by decide

theorem illegal_step_order_fails_check :
    checklistRespectsPrereqs [.birCorPrimary, .secOpc] = false := by decide

theorem suspended_overdue_badge_fails_prereq_check :
    checklistRespectsPrereqs [.dtiBn, .onlineBadgeOverdueTask] = false := by decide

theorem unknown_locality_never_emits_lgu_mayors_permit :
    let demo : FounderProfile := {
      entity := .soleProp, annualGrossSalesPhp := 1200000, netTaxableIncomePhp := 800000,
      totalAssetsExclLandPhp := 500000, elects8Percent := true, employees := 0, spiRecords := 0,
      highRiskCoreProcessing := false, needsPhGatewayKyb := true, hasMixedOrCrossBorderAmbiguity := false,
      locality := .unknown, premisesUse := .unknown, existingTin := .existsStatusOnly, commencement := .notYet
    }
    (StepId.lguLocalityUnresolved ∈ generateChecklist demo) ∧
    (StepId.lguMayorsPermit ∉ generateChecklist demo) ∧
    (StepId.birRecordUpdate ∈ generateChecklist demo) := by decide

end PhComplianceLean.Checks
