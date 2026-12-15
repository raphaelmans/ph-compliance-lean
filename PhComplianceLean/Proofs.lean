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

private theorem checklist_valid_for_branches
    (e : EntityType) (locOk : Bool) (tin : TinStatus) (v n k : Bool) :
    checklistRespectsPrereqs (
      [entityRegStep e] ++
      (if locOk then [.lguBarangay, .lguMayorsPermit] else [.lguLocalityUnresolved]) ++
      (let birBase : List StepId := match tin with
        | .absent => [.birCorPrimary, .birAtpInvoicing]
        | .existsStatusOnly => [.birRecordUpdate, .birAtpInvoicing]
        | .unknown => [.birTinStatusUnresolved]
       if v then birBase ++ [.birVatRegistration] else birBase) ++
      (if n then [.npcBaselineDpa, .npcDpoRegistration] else [.npcBaselineDpa]) ++
      (if k then [.gatewayKybReady] else [])
    ) = true := by
  cases e <;> cases locOk <;> cases tin <;> cases v <;> cases n <;> cases k <;> decide

/-- Theorem 6 (Universal Non-Linear Prerequisite Soundness): Every generated checklist respects all prerequisites. -/
theorem checklist_always_topologically_valid (p : FounderProfile) :
    checklistRespectsPrereqs (generateChecklist p) = true := by
  unfold generateChecklist
  exact checklist_valid_for_branches p.entity (p.locality == .resolved && p.premisesUse == .allowed)
    p.existingTin (requiresVat p) (requiresNpcDpoRegistration p) p.needsPhGatewayKyb

private theorem no_obsolete_or_overdue_for_branches
    (e : EntityType) (locOk : Bool) (tin : TinStatus) (v n k : Bool) (target : StepId)
    (ht : target = .legacyBirArf500 ∨ target = .onlineBadgeOverdueTask) :
    target ∉ (
      [entityRegStep e] ++
      (if locOk then [.lguBarangay, .lguMayorsPermit] else [.lguLocalityUnresolved]) ++
      (let birBase : List StepId := match tin with
        | .absent => [.birCorPrimary, .birAtpInvoicing]
        | .existsStatusOnly => [.birRecordUpdate, .birAtpInvoicing]
        | .unknown => [.birTinStatusUnresolved]
       if v then birBase ++ [.birVatRegistration] else birBase) ++
      (if n then [.npcBaselineDpa, .npcDpoRegistration] else [.npcBaselineDpa]) ++
      (if k then [.gatewayKybReady] else [])
    ) := by
  rcases ht with rfl | rfl <;>
    (cases e <;> cases locOk <;> cases tin <;> cases v <;> cases n <;> cases k <;> decide)

/-- Theorem 7 (EOPT Act R.A. 11976 §34): Legacy PHP 500 BIR Annual Registration Fee is never scheduled. -/
theorem bir_arf_500_never_scheduled (p : FounderProfile) :
    StepId.legacyBirArf500 ∉ generateChecklist p := by
  unfold generateChecklist
  exact no_obsolete_or_overdue_for_branches p.entity (p.locality == .resolved && p.premisesUse == .allowed)
    p.existingTin (requiresVat p) (requiresNpcDpoRegistration p) p.needsPhGatewayKyb .legacyBirArf500 (Or.inl rfl)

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

/-- Theorem 10 (Issue #1 — Unknown-Fact Guardrail): Any unknown relevant fact
    (locality, premises permission, TIN status, commencement date, or mixed/cross-border ambiguity)
    strictly prevents green preparation clearance. -/
theorem unknown_relevant_fact_never_produces_green_clearance (p : FounderProfile)
    (h : p.locality = .unknown ∨ p.premisesUse = .unknown ∨ p.existingTin = .unknown ∨
         p.commencement = .unknown ∨ p.hasMixedOrCrossBorderAmbiguity = true) :
    canEmitGreenClearance p = false := by
  unfold canEmitGreenClearance hasUnresolvedRelevantFact
  rcases h with h1 | h2 | h3 | h4 | h5
  · simp [h1]
  · simp [h2]
  · simp [h3]
  · simp [h4]
  · simp [h5]

/-- Theorem 11 (Issue #1 — Non-Linear BIR vs. LGU Timing per RMC 91-2024 Q3/Q8):
    BIR registration and existing-TIN record updates satisfy prerequisites directly after
    entity naming without waiting for any LGU Barangay or Mayor's Permit. -/
theorem bir_timing_never_blocked_on_all_lgu_permits (e : EntityType) :
    checklistRespectsPrereqs [entityRegStep e, .birCorPrimary] = true ∧
    checklistRespectsPrereqs [entityRegStep e, .birRecordUpdate] = true := by
  cases e <;> decide

/-- Theorem 12 (Issue #1 — RMC 113-2026 / 2026-10-26 BIR Statement):
    Suspended online registration-badge display never emits an overdue task. -/
theorem suspended_badge_deadline_never_marked_overdue (p : FounderProfile) :
    emitsOverdueBadgeTask onlineBadgeDisplayStatus = false ∧
    StepId.onlineBadgeOverdueTask ∉ generateChecklist p := by
  constructor
  · decide
  · unfold generateChecklist
    exact no_obsolete_or_overdue_for_branches p.entity (p.locality == .resolved && p.premisesUse == .allowed)
      p.existingTin (requiresVat p) (requiresNpcDpoRegistration p) p.needsPhGatewayKyb .onlineBadgeOverdueTask (Or.inr rfl)

/-- Theorem 13 (Issue #1 — RR 8-2024 Strict Micro Classification):
    Micro taxpayer is strictly `< 3,000,000` PHP; exactly `3,000,000` PHP is NOT Micro. -/
theorem micro_classification_strictly_below_3m (p : FounderProfile) :
    (isMicroTaxpayer p = true ↔ p.annualGrossSalesPhp < 3000000) ∧
    (p.annualGrossSalesPhp = 3000000 → isMicroTaxpayer p = false) := by
  unfold isMicroTaxpayer microThresholdPhp
  constructor
  · simp
  · intro h; simp [h]

/-- Theorem 14 (Issue #1 — Existing TIN Routing):
    When an existing TIN is already present (`existsStatusOnly`), the checklist routes to
    `birRecordUpdate` and never emits a duplicate new `birCorPrimary` registration task. -/
theorem existing_tin_routes_to_record_update_not_new_cor (p : FounderProfile)
    (h : p.existingTin = .existsStatusOnly) :
    StepId.birRecordUpdate ∈ generateChecklist p ∧ StepId.birCorPrimary ∉ generateChecklist p := by
  unfold generateChecklist
  rw [h]
  constructor
  · cases requiresVat p <;> simp
  · cases p.entity <;> cases (p.locality == .resolved && p.premisesUse == .allowed) <;>
      cases requiresVat p <;> cases requiresNpcDpoRegistration p <;> cases p.needsPhGatewayKyb <;> decide

end PhComplianceLean.Proofs
