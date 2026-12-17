import PhComplianceLean.Registration
import UseCases.Contract

/-!
  UseCases.BusinessRegistration

  Composes `PhComplianceLean.Registration` and `PhComplianceLean.Model` into the shared
  `ScenarioEvaluationResult` v1 contract (`ph.scenario.business_registration.v1`).
  Tier 2 formal consistency only — pending independent Tier 1 IBP counsel & PRC CPA review.
-/
namespace UseCases.BusinessRegistration

open PhComplianceLean
open PhComplianceLean.Registration

def scenarioId : String := "ph.scenario.business_registration.v1"
def schemaVersion : Nat := 1
def leanModule : String := "UseCases.BusinessRegistration"

private def stepMissingFacts (f : Registration.Facts) (s : StepId) : List String :=
  match s with
  | .lguLocalityUnresolved =>
    (if f.locality != .resolved then ["locality"] else []) ++
    (if f.premisesUse != .allowed then ["premisesUse"] else [])
  | .birTinStatusUnresolved => ["existingTin"]
  | .birCorPrimary | .birRecordUpdate =>
    if f.commencement == .unknown then ["commencement"] else []
  | _ => []

private def toScenarioStep (f : Registration.Facts) (s : StepId) : ScenarioStep :=
  let prereqs := (Registration.branchPrerequisiteSteps f s).map StepId.code
  let a := s.sourceAnchor
  let status : StepStatus :=
    match s with
    | .lguLocalityUnresolved | .birTinStatusUnresolved => .unknown
    | _ => if prereqs.isEmpty then .ready else .blocked
  let reqKind : RequirementKind :=
    match s with
    | .lguLocalityUnresolved | .birTinStatusUnresolved => .unresolvedCheck
    | .npcBaselineDpa => .baselineReview
    | _ => .conditionalReview
  let layer := if status == .unknown then .unresolved else a.layer
  { id := s.code
    groupId := s.lane.code
    status := status
    requirementKind := reqKind
    prerequisiteIds := prereqs
    prerequisiteGroups := if prereqs.isEmpty then [] else [prereqs]
    missingFactIds := stepMissingFacts f s
    layer := layer
    citationId := a.citationId
    citationIds := [a.citationId]
    ruleStatus := a.status
    effectiveDate := a.effectiveDate }

private def taxScreenStep (f : Registration.Facts) : ScenarioStep :=
  let t := Registration.taxScreen f
  let anchors := Registration.taxRegimeAnchors f
  let primary := anchors.headD
    (if f.entity == .soleProp then Registration.electionAnchor else Registration.corporateAnchor)
  let cits := anchors.map SourceAnchor.citationId
  let missing :=
    (match f.annualGrossSalesPhp with | .unknown => ["annualGrossSalesPhp"] | .known _ => []) ++
    (if f.hasMixedOrCrossBorderAmbiguity then ["hasMixedOrCrossBorderAmbiguity"] else [])
  let status : StepStatus := if t.regime.isUnknown then .unknown else .needsReview
  let layer := if t.regime.isUnknown then .unresolved else primary.layer
  { id := "tax_regime_screen"
    groupId := "bir_tax"
    status := status
    requirementKind := if t.regime.isUnknown then .unresolvedCheck else .conditionalReview
    prerequisiteIds := []
    prerequisiteGroups := []
    missingFactIds := missing
    layer := layer
    citationId := primary.citationId
    citationIds := cits
    ruleStatus := primary.status
    effectiveDate := primary.effectiveDate }

private def collectMissingFacts (f : Registration.Facts) : List MissingFact :=
  let taxCits := Registration.taxRegimeCitationIds f
  let salesMissing : List MissingFact :=
    match f.annualGrossSalesPhp with
    | .unknown =>
      [{ factId := "annualGrossSalesPhp", layer := .unresolved,
         blockingStepIds := [], affectedStepIds := ["tax_regime_screen"],
         citationIds := taxCits }]
    | .known _ => []
  let ambMissing : List MissingFact :=
    if f.hasMixedOrCrossBorderAmbiguity then
      [{ factId := "hasMixedOrCrossBorderAmbiguity", layer := .unresolved,
         blockingStepIds := [], affectedStepIds := ["tax_regime_screen"],
         citationIds := taxCits }]
    else []
  let locMissing : List MissingFact :=
    if f.locality != .resolved then
      [{ factId := "locality", layer := .unresolved,
         blockingStepIds := ["lgu_locality_unresolved"],
         affectedStepIds := ["lgu_locality_unresolved"],
         citationIds := [StepId.lguLocalityUnresolved.sourceAnchor.citationId] }]
    else []
  let premMissing : List MissingFact :=
    if f.premisesUse != .allowed then
      [{ factId := "premisesUse", layer := .unresolved,
         blockingStepIds := ["lgu_locality_unresolved"],
         affectedStepIds := ["lgu_locality_unresolved"],
         citationIds := [StepId.lguLocalityUnresolved.sourceAnchor.citationId] }]
    else []
  let tinMissing : List MissingFact :=
    if f.existingTin == .unknown then
      [{ factId := "existingTin", layer := .unresolved,
         blockingStepIds := ["bir_tin_status_unresolved"],
         affectedStepIds := ["bir_tin_status_unresolved"],
         citationIds := [StepId.birTinStatusUnresolved.sourceAnchor.citationId] }]
    else []
  let birTarget : String :=
    match f.existingTin with
    | .absent => StepId.birCorPrimary.code
    | .existsStatusOnly => StepId.birRecordUpdate.code
    | .unknown => StepId.birTinStatusUnresolved.code
  let commMissing : List MissingFact :=
    if f.commencement == .unknown then
      [{ factId := "commencement", layer := .unresolved,
         blockingStepIds := [], affectedStepIds := [birTarget],
         citationIds := [StepId.birCorPrimary.sourceAnchor.citationId] }]
    else []
  salesMissing ++ ambMissing ++ locMissing ++ premMissing ++ tinMissing ++ commMissing

def evaluate (f : Registration.Facts) : ScenarioResult :=
  let regSteps := (Registration.steps f).map (toScenarioStep f)
  let allSteps := regSteps ++ [taxScreenStep f]
  let missing := collectMissingFacts f
  let stage : StageInfo :=
    if missing.isEmpty then
      { id := "preparation_ready"
        layer := .lawRegulator
        citationIds := [(entityRegStep f.entity).sourceAnchor.citationId,
                        StepId.birCorPrimary.sourceAnchor.citationId] }
    else
      { id := "facts_incomplete"
        layer := .unresolved
        citationIds := (missing.flatMap (·.citationIds)).eraseDups }
  let nextIds := (allSteps.filter fun s =>
    s.status == .ready || s.status == .unknown).map (·.id)
  { scenarioId := scenarioId
    schemaVersion := schemaVersion
    leanModule := leanModule
    syntheticReviewOnly := false
    currentStage := stage
    nextStepIds := nextIds
    steps := allSteps
    missingFacts := missing
    guards := defaultGuards }

def scenarioCitationIds : List String :=
  (([StepId.dtiBn, .secOpc, .secCorp, .lguLocalityUnresolved, .lguBarangay, .lguMayorsPermit,
     .birCorPrimary, .birRecordUpdate, .birTinStatusUnresolved, .birAtpInvoicing,
     .birVatRegistration, .npcBaselineDpa, .npcDpoRegistration].map StepId.sourceAnchor) ++
    [Registration.microAnchor, Registration.corporateAnchor, Registration.electionAnchor]).map
    SourceAnchor.citationId |>.eraseDups

/-! ### Universal Theorems -/

theorem businessRegistration_guards_always_false (f : Registration.Facts) :
    (evaluate f).guards.allFalse = true := rfl

theorem businessRegistration_unknown_sales_surfaces_missing_fact (f : Registration.Facts)
    (h : f.annualGrossSalesPhp = .unknown) :
    "annualGrossSalesPhp" ∈ (evaluate f).missingFacts.map (·.factId) ∧
    (evaluate f).currentStage.id = "facts_incomplete" ∧
    (evaluate f).currentStage.layer = .unresolved := by
  simp [evaluate, collectMissingFacts, h]

theorem businessRegistration_next_steps_subset (f : Registration.Facts) :
    (evaluate f).nextStepsValid = true := by
  unfold evaluate ScenarioResult.nextStepsValid ScenarioResult.stepIds
  simp only [List.all_eq_true, List.mem_map, List.mem_filter]
  intro id ⟨s, ⟨hs, _⟩, hid⟩
  rw [← hid]
  exact List.contains_iff_mem.mpr (List.mem_map_of_mem hs)

theorem businessRegistration_step_ids_unique (f : Registration.Facts) :
    (evaluate f).stepIdsUnique = true := by
  have hids : (evaluate f).stepIds = (Registration.steps f).map StepId.code ++ ["tax_regime_screen"] := by
    simp [evaluate, ScenarioResult.stepIds, toScenarioStep, taxScreenStep, List.map_map, Function.comp_def]
  unfold ScenarioResult.stepIdsUnique
  rw [hids]
  unfold Registration.steps checklistFor
  cases f.entity <;> cases (f.locality == .resolved && f.premisesUse == .allowed) <;>
    cases f.existingTin <;> cases ((Registration.taxScreen f).vatProxy == some true) <;>
    cases Registration.npcReview f <;> decide

theorem businessRegistration_prereqs_valid (f : Registration.Facts) :
    (evaluate f).prereqIdsValid = true := by
  have hids : (evaluate f).stepIds = (Registration.steps f).map StepId.code ++ ["tax_regime_screen"] := by
    simp [evaluate, ScenarioResult.stepIds, toScenarioStep, taxScreenStep, List.map_map, Function.comp_def]
  unfold ScenarioResult.prereqIdsValid
  rw [hids]
  unfold evaluate
  simp only [List.all_append, List.all_map, List.all_cons, List.all_nil, Bool.and_true,
    Function.comp_def, toScenarioStep, taxScreenStep]
  unfold Registration.branchPrerequisiteSteps Registration.steps checklistFor
  cases f.entity <;> cases (f.locality == .resolved && f.premisesUse == .allowed) <;>
    cases f.existingTin <;> cases ((Registration.taxScreen f).vatProxy == some true) <;>
    cases Registration.npcReview f <;> decide

private theorem mem_stepIds_of_mem_steps {f : Registration.Facts} {s : StepId}
    (hs : s ∈ Registration.steps f) : s.code ∈ (evaluate f).stepIds := by
  unfold evaluate ScenarioResult.stepIds
  simp only [List.map_append, List.map_map, List.mem_append, List.mem_map]
  exact Or.inl ⟨s, hs, rfl⟩

private theorem tax_screen_mem_stepIds (f : Registration.Facts) :
    "tax_regime_screen" ∈ (evaluate f).stepIds := by
  unfold evaluate ScenarioResult.stepIds taxScreenStep
  simp

private theorem lgu_unresolved_mem_steps (f : Registration.Facts)
    (h : f.locality ≠ .resolved ∨ f.premisesUse ≠ .allowed) :
    .lguLocalityUnresolved ∈ Registration.steps f :=
  (Registration.locality_requires_positive_facts f h).1

private theorem bir_target_mem_steps (f : Registration.Facts) :
    (match f.existingTin with
      | .absent => StepId.birCorPrimary
      | .existsStatusOnly => StepId.birRecordUpdate
      | .unknown => StepId.birTinStatusUnresolved) ∈ Registration.steps f := by
  unfold Registration.steps checklistFor
  cases f.existingTin <;> cases ((Registration.taxScreen f).vatProxy == some true) <;> simp

private theorem taxRegimeCitationIds_ne_nil (f : Registration.Facts) :
    Registration.taxRegimeCitationIds f ≠ [] := by
  unfold Registration.taxRegimeCitationIds Registration.taxRegimeAnchors
  cases (Registration.taxScreen f).regime <;> cases f.entity <;> simp

theorem businessRegistration_missing_fact_refs_valid (f : Registration.Facts) :
    (evaluate f).missingFactRefsValid = true := by
  have hTax := taxRegimeCitationIds_ne_nil f
  have hTaxMem := tax_screen_mem_stepIds f
  have hBirMem :
      (match f.existingTin with
        | .absent => StepId.birCorPrimary.code
        | .existsStatusOnly => StepId.birRecordUpdate.code
        | .unknown => StepId.birTinStatusUnresolved.code) ∈ (evaluate f).stepIds := by
    have hm := mem_stepIds_of_mem_steps (bir_target_mem_steps f)
    cases htin : f.existingTin <;> simpa [htin] using hm
  unfold ScenarioResult.missingFactRefsValid
  change (collectMissingFacts f).all _ = true
  unfold collectMissingFacts
  simp only [List.all_append, Bool.and_eq_true]
  refine ⟨⟨⟨⟨⟨?_, ?_⟩, ?_⟩, ?_⟩, ?_⟩, ?_⟩
  · cases f.annualGrossSalesPhp <;> simp [hTax, hTaxMem]
  · cases f.hasMixedOrCrossBorderAmbiguity <;> simp [hTax, hTaxMem]
  · by_cases h : f.locality = .resolved
    · simp [h]
    · have hl := mem_stepIds_of_mem_steps (lgu_unresolved_mem_steps f (Or.inl h))
      simp [StepId.code] at hl
      simp [h, hl, StepId.sourceAnchor]
  · by_cases h : f.premisesUse = .allowed
    · simp [h]
    · have hp := mem_stepIds_of_mem_steps (lgu_unresolved_mem_steps f (Or.inr h))
      simp [StepId.code] at hp
      simp [h, hp, StepId.sourceAnchor]
  · cases htin : f.existingTin
    · simp
    · simp
    · have ht := hBirMem; simp [htin, StepId.code] at ht
      simp [ht, StepId.sourceAnchor]
  · cases f.commencement <;> simp [hBirMem, StepId.sourceAnchor]

theorem businessRegistration_citations_non_empty (f : Registration.Facts) :
    (evaluate f).citationsNonEmpty = true := by
  have hTaxHead : ∀ a,
      (let anchors := Registration.taxRegimeAnchors f
       let primary := anchors.headD a
       let cits := anchors.map SourceAnchor.citationId
       !cits.isEmpty && cits.contains primary.citationId) = true := by
    intro a
    unfold Registration.taxRegimeAnchors
    cases (Registration.taxScreen f).regime <;> cases f.entity <;>
      simp [electionAnchor, corporateAnchor, microAnchor, StepId.sourceAnchor]
  have hMfNonEmpty : ∀ mf ∈ collectMissingFacts f, mf.citationIds ≠ [] := by
    have hAll := businessRegistration_missing_fact_refs_valid f
    unfold ScenarioResult.missingFactRefsValid at hAll
    rw [List.all_eq_true] at hAll
    intro mf hmf
    have h := hAll mf hmf
    simp only [Bool.and_eq_true, Bool.not_eq_true', List.isEmpty_eq_false_iff] at h
    exact h.1.1
  have hStageNonEmpty : (!(evaluate f).currentStage.citationIds.isEmpty) = true := by
    unfold evaluate
    dsimp only
    split
    · cases f.entity <;> simp [entityRegStep, StepId.sourceAnchor]
    · rename_i hne
      cases hm : collectMissingFacts f with
      | nil => simp [hm] at hne
      | cons mf rest =>
        have h1 : mf.citationIds ≠ [] := hMfNonEmpty mf (by simp [hm])
        cases hc : mf.citationIds with
        | nil => exact absurd hc h1
        | cons c cs =>
          have hmem : c ∈ ((mf :: rest).flatMap (·.citationIds)).eraseDups := by
            rw [List.mem_eraseDups]
            simp [List.mem_flatMap, hc]
          have hne' : ((mf :: rest).flatMap (·.citationIds)).eraseDups ≠ [] := by
            intro heq; rw [heq] at hmem; cases hmem
          simpa [List.isEmpty_eq_false_iff] using hne'
  unfold ScenarioResult.citationsNonEmpty
  rw [hStageNonEmpty, Bool.true_and]
  unfold evaluate
  simp only [List.all_append, List.all_map, List.all_cons, List.all_nil, Bool.and_true, Bool.and_eq_true]
  constructor
  · rw [List.all_eq_true]
    intro s _
    simp [toScenarioStep]
  · simpa [taxScreenStep] using hTaxHead _

theorem businessRegistration_graph_always_valid (f : Registration.Facts) :
    (evaluate f).graphValid = true := by
  unfold ScenarioResult.graphValid
  rw [businessRegistration_guards_always_false,
      businessRegistration_step_ids_unique,
      businessRegistration_next_steps_subset,
      businessRegistration_prereqs_valid,
      businessRegistration_missing_fact_refs_valid,
      businessRegistration_citations_non_empty]
  rfl

end UseCases.BusinessRegistration
