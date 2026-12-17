import PhComplianceLean.Model

/-!
  PhComplianceLean.Checks

  Legal prerequisite and fail-closed proofs.
  DISCLAIMER: Bounded model only — NOT official Philippine law or legal advice.
-/
namespace PhComplianceLean.Checks

open PhComplianceLean

theorem illegal_step_order_fails_check :
    checklistRespectsPrereqs [.birCorPrimary, .secOpc] = false := by decide

theorem suspended_overdue_badge_fails_prereq_check :
    checklistRespectsPrereqs [.dtiBn, .onlineBadgeOverdueTask] = false := by decide

theorem unknown_locality_never_emits_lgu_mayors_permit (p : FounderProfile)
    (h : p.locality = .unknown ∨ p.premisesUse = .unknown) :
    StepId.lguLocalityUnresolved ∈ generateChecklist p ∧
    StepId.lguMayorsPermit ∉ generateChecklist p := by
  have blocked : (p.locality == .resolved && p.premisesUse == .allowed) = false := by
    rcases h with h | h <;> simp [h]
  unfold generateChecklist checklistFor
  rw [blocked]
  cases p.entity <;> cases p.existingTin <;> cases requiresVat p <;>
    cases requiresNpcDpoRegistration p <;> decide

end PhComplianceLean.Checks
