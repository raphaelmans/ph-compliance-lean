import PhComplianceLean.Model

/-!
  PhComplianceLean.Proofs

  DISCLAIMER: Kernel-checked mathematical proofs of internal model invariants only.
  NOT official Philippine law and NOT legal or tax advice.
-/

namespace PhComplianceLean.Proofs

open PhComplianceLean

/-- Theorem 1 (CREATE Act R.A. 11534 model): No OPC is ever classified into the individual 8% rate. -/
theorem opc_never_eligible_for_8pct (p : FounderProfile) (h : p.entity = .opc) :
    classifyTaxRegime p ≠ .opt8Percent := by
  unfold classifyTaxRegime
  rw [h]
  split <;> simp
  split <;> split <;> simp

/-- Theorem 2 (CREATE Act R.A. 11534 model): No Stock Corporation is ever classified into the individual 8% rate. -/
theorem corp_never_eligible_for_8pct (p : FounderProfile) (h : p.entity = .corp) :
    classifyTaxRegime p ≠ .opt8Percent := by
  unfold classifyTaxRegime
  rw [h]
  split <;> simp
  split <;> split <;> simp

/-- Theorem 3 (EOPT / NIRC ₱3M VAT threshold): Gross sales > 3,000,000 PHP always require VAT. -/
theorem above_3m_always_requires_vat (p : FounderProfile) (h : p.annualGrossSalesPhp > 3000000) :
    requiresVat p = true := by
  unfold requiresVat vatThresholdPhp
  simp [h]

/-- Theorem 4: Gross sales > 3,000,000 PHP always include BIR VAT registration in the checklist. -/
theorem above_3m_checklist_includes_vat (p : FounderProfile) (h : p.annualGrossSalesPhp > 3000000) :
    StepId.birVatRegistration ∈ generateChecklist p := by
  have hvat : requiresVat p = true := above_3m_always_requires_vat p h
  unfold generateChecklist
  simp [hvat]
  cases requiresNpcDpoRegistration p <;> cases p.needsPhGatewayKyb <;> simp

/-- Theorem 5 (NPC Circular 2022-04 model): Threshold triggers always include NPC DPO registration. -/
theorem npc_threshold_triggers_dpo_reg (p : FounderProfile)
    (h : p.employees ≥ 250 ∨ p.spiRecords ≥ 1000 ∨ p.highRiskCoreProcessing = true) :
    StepId.npcDpoRegistration ∈ generateChecklist p := by
  have hnpc : requiresNpcDpoRegistration p = true := by
    unfold requiresNpcDpoRegistration npcEmployeeThreshold npcSpiThreshold
    rcases h with h1 | h2 | h3
    · simp [h1]
    · simp [h2]
    · simp [h3]
  unfold generateChecklist
  simp [hnpc]
  cases p.needsPhGatewayKyb <;> simp

private theorem checklist_valid_for_branches (e : EntityType) (v n k : Bool) :
    checklistRespectsPrereqs (
      let base : List StepId := [entityRegStep e, .lguBarangay, .lguMayorsPermit, .birCorPrimary, .birAtpInvoicing]
      let withVat := if v then base ++ [.birVatRegistration] else base
      let withNpcBase := withVat ++ [.npcBaselineDpa]
      let withNpcReg := if n then withNpcBase ++ [.npcDpoRegistration] else withNpcBase
      if k then withNpcReg ++ [.gatewayKybReady] else withNpcReg
    ) = true := by
  cases e <;> cases v <;> cases n <;> cases k <;> decide

/-- Theorem 6 (Universal Topological Prerequisite Soundness): Every generated checklist respects all prerequisites. -/
theorem checklist_always_topologically_valid (p : FounderProfile) :
    checklistRespectsPrereqs (generateChecklist p) = true := by
  unfold generateChecklist
  exact checklist_valid_for_branches p.entity (requiresVat p) (requiresNpcDpoRegistration p) p.needsPhGatewayKyb

/-- Theorem 7 (EOPT Act R.A. 11976 §34): Legacy PHP 500 BIR Annual Registration Fee is never scheduled. -/
theorem bir_arf_500_never_scheduled (p : FounderProfile) :
    StepId.legacyBirArf500 ∉ generateChecklist p := by
  unfold generateChecklist
  cases p.entity <;> cases requiresVat p <;> cases requiresNpcDpoRegistration p <;> cases p.needsPhGatewayKyb <;> decide

/-- Theorem 8 (Non-UPL Safety Invariant): Ambiguous mixed/cross-border profiles always return `unknown`. -/
theorem ambiguous_profile_returns_unknown (p : FounderProfile)
    (h : p.hasMixedOrCrossBorderAmbiguity = true) :
    (classifyTaxRegime p).isUnknown = true := by
  unfold classifyTaxRegime
  simp [h, TaxRegimeResult.isUnknown]

/-- Theorem 9 (CPRA Canon II §17, Canon III §43 & BSP Circular 1198 guardrail invariant). -/
theorem guardrails_imply_cpra_bsp_compliance (f : PlatformFeatureFlags)
    (h : platformGuardrailsPass f = true) :
    f.allowsFeeSplitting = false ∧ f.allowsPaidFeaturedRank = false ∧ f.holdsEscrowOrPooledFunds = false := by
  unfold platformGuardrailsPass at h
  cases h1 : f.allowsFeeSplitting <;> cases h2 : f.allowsPaidFeaturedRank <;> cases h3 : f.holdsEscrowOrPooledFunds <;> simp_all

end PhComplianceLean.Proofs
