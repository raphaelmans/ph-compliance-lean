import PhComplianceLean.Modules.SenaConciliation
import UseCases.Contract

/-!
  UseCases.DismissalSenaPrep

  Bounded synthetic/review-only SEnA preparation use case (`ph.scenario.dismissal_sena_prep.v1`)
  composing `PhComplianceLean.Modules.SenaConciliation` into `ScenarioEvaluationResult` v1.

  DISCLAIMER: Synthetic/review-only Tier 2 model — NOT public legal guidance, NOT legal advice,
  and NOT reviewed by independent IBP counsel. No merits ruling, forum choice, conciliation
  clock/deadline computation, or real filing authorization is ever produced.
-/
namespace UseCases.DismissalSenaPrep

open PhComplianceLean
open PhComplianceLean.Modules.SenaConciliation

def scenarioId : String := "ph.scenario.dismissal_sena_prep.v1"
def schemaVersion : Nat := 1
def leanModule : String := "UseCases.DismissalSenaPrep"

private def aStatutory : SourceAnchor := SenaRule.statutoryConciliation.sourceAnchor
private def aDole : SourceAnchor := SenaRule.doleSenaIrr.sourceAnchor
private def aExclusion : SourceAnchor := SenaRule.exclusionBoundary.sourceAnchor
private def aStageU : SourceAnchor := SenaRule.stageUnresolved.sourceAnchor
private def aClassU : SourceAnchor := SenaRule.classificationUncertainty.sourceAnchor
private def aMeritsU : SourceAnchor := SenaRule.meritsOutOfScope.sourceAnchor

private def buildSteps (f : SenaFacts) : List ScenarioStep :=
  let hasConcern := f.hasDismissalConcern || f.hasPayOrFinalPayConcern
  let sGather : ScenarioStep := {
    id := "sena_gather_concern_facts"
    groupId := "preparation"
    status := if hasConcern then .ready else .unknown
    requirementKind := .baselineReview
    prerequisiteIds := []
    prerequisiteGroups := []
    missingFactIds := if hasConcern then [] else ["concernScope"]
    layer := if hasConcern then aDole.layer else .unresolved
    citationId := aDole.citationId
    citationIds := [aDole.citationId, aStatutory.citationId]
    ruleStatus := aDole.status
    effectiveDate := aDole.effectiveDate }
  let sOptional : ScenarioStep := {
    id := "sena_organize_optional_evidence"
    groupId := "preparation"
    status := if f.hasOptionalEvidenceNotes then .completed else .ready
    requirementKind := .optionalPreparation
    prerequisiteIds := ["sena_gather_concern_facts"]
    prerequisiteGroups := [["sena_gather_concern_facts"]]
    missingFactIds := []
    layer := aDole.layer
    citationId := aDole.citationId
    citationIds := [aDole.citationId]
    ruleStatus := aDole.status
    effectiveDate := aDole.effectiveDate }
  let sExclusion : ScenarioStep := {
    id := "sena_check_exclusion_boundary"
    groupId := "review_boundaries"
    status := if f.hasExclusionOrCbaFlag then .unknown else .needsReview
    requirementKind := .unresolvedCheck
    prerequisiteIds := []
    prerequisiteGroups := []
    missingFactIds := if f.hasExclusionOrCbaFlag then ["hasExclusionOrCbaFlag"] else []
    layer := .unresolved
    citationId := aExclusion.citationId
    citationIds := [aExclusion.citationId, aStatutory.citationId]
    ruleStatus := aExclusion.status
    effectiveDate := aExclusion.effectiveDate }
  let sClassification : ScenarioStep := {
    id := "sena_review_worker_classification"
    groupId := "review_boundaries"
    status := if f.classification == .reportedEmployee then .needsReview else .unknown
    requirementKind := .unresolvedCheck
    prerequisiteIds := []
    prerequisiteGroups := []
    missingFactIds := if f.classification == .reportedEmployee then [] else ["classification"]
    layer := .unresolved
    citationId := aClassU.citationId
    citationIds := [aClassU.citationId]
    ruleStatus := aClassU.status
    effectiveDate := aClassU.effectiveDate }
  let rfaPrereqs :=
    if f.hasExclusionOrCbaFlag then
      ["sena_gather_concern_facts", "sena_check_exclusion_boundary"]
    else
      ["sena_gather_concern_facts"]
  let rfaStatus : StepStatus :=
    match f.stage with
    | .notSubmitted => if f.hasExclusionOrCbaFlag then .blocked else .ready
    | .submittedAwaitingValidation | .conferenceScheduled | .referralIssued => .completed
    | .unknown => .unknown
  let rfaMissing :=
    (if f.stage == .unknown then ["stage"] else []) ++
    (if f.hasExclusionOrCbaFlag then ["hasExclusionOrCbaFlag"] else [])
  let sRfa : ScenarioStep := {
    id := "sena_prepare_or_submit_rfa"
    groupId := "sena_process"
    status := rfaStatus
    requirementKind := .conditionalReview
    prerequisiteIds := rfaPrereqs
    prerequisiteGroups := rfaPrereqs.map (fun p => [p])
    missingFactIds := rfaMissing
    layer := if rfaStatus == .unknown then .unresolved else aStatutory.layer
    citationId := aStatutory.citationId
    citationIds := [aStatutory.citationId, aDole.citationId]
    ruleStatus := aStatutory.status
    effectiveDate := aStatutory.effectiveDate }
  let valStatus : StepStatus :=
    match f.stage with
    | .notSubmitted => .blocked
    | .submittedAwaitingValidation => .needsReview
    | .conferenceScheduled | .referralIssued => .completed
    | .unknown => .unknown
  let sValidation : ScenarioStep := {
    id := "sena_await_rfa_validation"
    groupId := "sena_process"
    status := valStatus
    requirementKind := .conditionalReview
    prerequisiteIds := ["sena_prepare_or_submit_rfa"]
    prerequisiteGroups := [["sena_prepare_or_submit_rfa"]]
    missingFactIds := if f.stage == .unknown then ["stage"] else []
    layer := if valStatus == .unknown then .unresolved else aDole.layer
    citationId := aDole.citationId
    citationIds := [aDole.citationId, aStatutory.citationId]
    ruleStatus := aDole.status
    effectiveDate := aDole.effectiveDate }
  let confStatus : StepStatus :=
    match f.stage with
    | .conferenceScheduled => .ready
    | .referralIssued => .completed
    | .notSubmitted | .submittedAwaitingValidation => .blocked
    | .unknown => .unknown
  let sConference : ScenarioStep := {
    id := "sena_attend_conciliation_conference"
    groupId := "sena_process"
    status := confStatus
    requirementKind := .conditionalReview
    prerequisiteIds := ["sena_await_rfa_validation"]
    prerequisiteGroups := [["sena_await_rfa_validation"]]
    missingFactIds := if f.stage == .unknown then ["stage"] else []
    layer := if confStatus == .unknown then .unresolved else aDole.layer
    citationId := aDole.citationId
    citationIds := [aDole.citationId, aStatutory.citationId]
    ruleStatus := aDole.status
    effectiveDate := aDole.effectiveDate }
  let refStatus : StepStatus :=
    match f.stage with
    | .referralIssued => .needsReview
    | .unknown => .unknown
    | _ => .blocked
  let refMissing :=
    (if f.stage == .unknown then ["stage"] else []) ++
    (if f.referralRequested && f.stage != .referralIssued then ["issuedReferralDocument"] else [])
  let sReferral : ScenarioStep := {
    id := "sena_verify_issued_referral"
    groupId := "sena_process"
    status := refStatus
    requirementKind := .conditionalReview
    prerequisiteIds := ["sena_attend_conciliation_conference"]
    prerequisiteGroups := [["sena_attend_conciliation_conference"]]
    missingFactIds := refMissing
    layer := if refStatus == .unknown then .unresolved else aStatutory.layer
    citationId := aStatutory.citationId
    citationIds := [aStatutory.citationId, aDole.citationId, aMeritsU.citationId]
    ruleStatus := aStatutory.status
    effectiveDate := aStatutory.effectiveDate }
  [sGather, sOptional, sExclusion, sClassification, sRfa, sValidation, sConference, sReferral]

private def collectMissingFacts (f : SenaFacts) : List MissingFact :=
  let stageM : List MissingFact :=
    if f.stage == .unknown then
      [{ factId := "stage", layer := .unresolved,
         blockingStepIds := ["sena_prepare_or_submit_rfa", "sena_await_rfa_validation",
                             "sena_attend_conciliation_conference", "sena_verify_issued_referral"],
         affectedStepIds := ["sena_prepare_or_submit_rfa", "sena_await_rfa_validation",
                             "sena_attend_conciliation_conference", "sena_verify_issued_referral"],
         citationIds := [aStageU.citationId] }]
    else []
  let concernM : List MissingFact :=
    if !f.hasDismissalConcern && !f.hasPayOrFinalPayConcern then
      [{ factId := "concernScope", layer := .unresolved,
         blockingStepIds := [], affectedStepIds := ["sena_gather_concern_facts"],
         citationIds := [aMeritsU.citationId] }]
    else []
  let classM : List MissingFact :=
    if f.classification != .reportedEmployee then
      [{ factId := "classification", layer := .unresolved,
         blockingStepIds := [], affectedStepIds := ["sena_review_worker_classification"],
         citationIds := [aClassU.citationId] }]
    else []
  let exclM : List MissingFact :=
    if f.hasExclusionOrCbaFlag then
      [{ factId := "hasExclusionOrCbaFlag", layer := .unresolved,
         blockingStepIds := ["sena_prepare_or_submit_rfa"],
         affectedStepIds := ["sena_check_exclusion_boundary", "sena_prepare_or_submit_rfa"],
         citationIds := [aExclusion.citationId, aStatutory.citationId] }]
    else []
  let refM : List MissingFact :=
    if f.referralRequested && f.stage != .referralIssued then
      [{ factId := "issuedReferralDocument", layer := .unresolved,
         blockingStepIds := ["sena_verify_issued_referral"],
         affectedStepIds := ["sena_verify_issued_referral"],
         citationIds := [aStatutory.citationId, aStageU.citationId] }]
    else []
  stageM ++ concernM ++ classM ++ exclM ++ refM

private def computeNextStepIds (f : SenaFacts) : List String :=
  match f.stage with
  | .notSubmitted =>
    if f.hasExclusionOrCbaFlag then
      ["sena_check_exclusion_boundary"]
    else
      ["sena_gather_concern_facts", "sena_prepare_or_submit_rfa"]
  | .submittedAwaitingValidation => ["sena_await_rfa_validation"]
  | .conferenceScheduled => ["sena_attend_conciliation_conference"]
  | .referralIssued => ["sena_verify_issued_referral"]
  | .unknown => ["sena_gather_concern_facts", "sena_prepare_or_submit_rfa"]

def evaluate (f : SenaFacts) : ScenarioResult :=
  let stageInfo : StageInfo :=
    match f.stage with
    | .unknown =>
      { id := f.stage.code, layer := .unresolved, citationIds := [aStageU.citationId] }
    | _ =>
      { id := f.stage.code, layer := .lawRegulator,
        citationIds := [aStatutory.citationId, aDole.citationId] }
  { scenarioId := scenarioId
    schemaVersion := schemaVersion
    leanModule := leanModule
    syntheticReviewOnly := true
    currentStage := stageInfo
    nextStepIds := computeNextStepIds f
    steps := buildSteps f
    missingFacts := collectMissingFacts f
    guards := defaultGuards }

def scenarioCitationIds : List String :=
  allSenaRules.map (·.sourceAnchor.citationId)

/-! ### Universal Theorems (Tier 2 Internal Model Consistency) -/

theorem dismissalSena_guards_always_false (f : SenaFacts) :
    (evaluate f).guards.allFalse = true := rfl

theorem dismissalSena_always_synthetic_review_only (f : SenaFacts) :
    (evaluate f).syntheticReviewOnly = true := rfl

theorem dismissalSena_graph_always_valid (f : SenaFacts) :
    (evaluate f).graphValid = true := by
  cases f with
  | mk st rr cls hd hp he ho =>
    cases st <;> cases rr <;> cases cls <;> cases hd <;> cases hp <;> cases he <;> cases ho <;> decide

/-- Negative Invariant 1 (Scenario): Submitted, scheduled, or referred requests never recommend
    duplicate RFA filing (`sena_prepare_or_submit_rfa` is completed and absent from `nextStepIds`). -/
theorem dismissalSena_submitted_never_recommends_duplicate_rfa (f : SenaFacts)
    (h : f.stage = .submittedAwaitingValidation ∨ f.stage = .conferenceScheduled ∨
         f.stage = .referralIssued) :
    "sena_prepare_or_submit_rfa" ∉ (evaluate f).nextStepIds ∧
    ((evaluate f).steps.find? (·.id == "sena_prepare_or_submit_rfa")).map (·.status) =
      some .completed := by
  rcases h with h | h | h <;> simp [evaluate, computeNextStepIds, buildSteps, h]

/-- Negative Invariant 2 (Scenario): No conciliation clock or deadline is ever computed. -/
theorem dismissalSena_never_computes_conciliation_clock (f : SenaFacts) :
    (evaluate f).guards.deadlineComputed = false ∧
    (evaluate f).guards.meritsDecided = false ∧
    (evaluate f).guards.forumSelected = false ∧
    (evaluate f).guards.realFilingAuthorized = false := by
  exact ⟨rfl, rfl, rfl, rfl⟩

/-- Negative Invariant 3 (Scenario): A referral request without an actually issued referral
    never unlocks `sena_verify_issued_referral` and records `issuedReferralDocument` as missing. -/
theorem dismissalSena_referral_request_is_not_issued_referral (f : SenaFacts)
    (hreq : f.referralRequested = true) (hnot : f.stage ≠ .referralIssued) :
    "sena_verify_issued_referral" ∉ (evaluate f).nextStepIds ∧
    "issuedReferralDocument" ∈ (evaluate f).missingFacts.map (·.factId) := by
  cases hst : f.stage with
  | referralIssued => exact absurd hst hnot
  | notSubmitted =>
    cases he : f.hasExclusionOrCbaFlag <;> simp [evaluate, computeNextStepIds, collectMissingFacts, hst, hreq, he]
  | submittedAwaitingValidation =>
    simp [evaluate, computeNextStepIds, collectMissingFacts, hst, hreq]
  | conferenceScheduled =>
    simp [evaluate, computeNextStepIds, collectMissingFacts, hst, hreq]
  | unknown =>
    simp [evaluate, computeNextStepIds, collectMissingFacts, hst, hreq]

/-- Negative Invariant 4 (Scenario): Uncertain or disputed classification never causes blanket
    denial of assistance — `nextStepIds` stays non-empty and `classification` is surfaced as
    a non-blocking review item. -/
theorem dismissalSena_uncertain_classification_never_denies_assistance (f : SenaFacts)
    (h : f.classification = .disputedOrUncertain ∨ f.classification = .unknown) :
    !(evaluate f).nextStepIds.isEmpty ∧
    "classification" ∈ (evaluate f).missingFacts.map (·.factId) ∧
    ((evaluate f).steps.find? (·.id == "sena_prepare_or_submit_rfa")).map (·.status) ≠
      some .notApplicable := by
  cases hst : f.stage <;> cases he : f.hasExclusionOrCbaFlag <;> rcases h with hc | hc <;>
    simp [evaluate, computeNextStepIds, collectMissingFacts, buildSteps, hst, he, hc]

/-- Optional evidence is always marked `optionalPreparation`, never mandatory. -/
theorem dismissalSena_optional_evidence_never_mandatory (f : SenaFacts) :
    ((evaluate f).steps.find? (·.id == "sena_organize_optional_evidence")).map (·.requirementKind) =
      some .optionalPreparation := by
  simp [evaluate, buildSteps]

end UseCases.DismissalSenaPrep
