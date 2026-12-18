import PhComplianceLean.Modules.NlrcComplaintCatalog
import UseCases.Contract

/-!
  UseCases.NlrcLaborComplaint

  Bounded synthetic/review-only NLRC & Labor Complaint Catalog scenario
  (`ph.scenario.nlrc_labor_complaint.v1`) composing
  `PhComplianceLean.Modules.NlrcComplaintCatalog` into `ScenarioEvaluationResult` v1.

  DISCLAIMER: Synthetic/review-only Tier 2 formal consistency model — NOT public legal
  guidance, NOT legal advice, and NOT reviewed by independent IBP counsel. No merits
  ruling, forum selection, statutory deadline, monetary amount/entitlement, or real
  filing authorization is ever produced.
-/
namespace UseCases.NlrcLaborComplaint

open PhComplianceLean
open PhComplianceLean.Modules.NlrcComplaintCatalog

def scenarioId : String := "ph.scenario.nlrc_labor_complaint.v1"
def schemaVersion : Nat := 1
def leanModule : String := "UseCases.NlrcLaborComplaint"

private def aLaJurisdiction : SourceAnchor := NlrcRule.laJurisdiction.sourceAnchor
private def aDoleVisitorial : SourceAnchor := NlrcRule.doleVisitorial.sourceAnchor
private def aDoleSmallClaims : SourceAnchor := NlrcRule.doleSmallClaims.sourceAnchor
private def aAppealExec : SourceAnchor := NlrcRule.appealExecution.sourceAnchor
private def aBlrUnion : SourceAnchor := NlrcRule.blrUnion.sourceAnchor
private def aCompromise : SourceAnchor := NlrcRule.compromiseBar.sourceAnchor
private def aSenaStatutory : SourceAnchor := NlrcRule.senaStatutory.sourceAnchor
private def aDoleSena : SourceAnchor := NlrcRule.doleSenaIrr.sourceAnchor
private def aNlrcRules : SourceAnchor := NlrcRule.nlrcRules2025.sourceAnchor
private def aUlp : SourceAnchor := NlrcRule.ulpBoundary.sourceAnchor
private def aCbaVa : SourceAnchor := NlrcRule.cbaVaBoundary.sourceAnchor
private def aStrikeLockout : SourceAnchor := NlrcRule.strikeLockoutBoundary.sourceAnchor
private def aTermination : SourceAnchor := NlrcRule.terminationCauses.sourceAnchor
private def aWages : SourceAnchor := NlrcRule.wagesContracting.sourceAnchor
private def aThirteenth : SourceAnchor := NlrcRule.thirteenthMonth.sourceAnchor
private def aDoleContracting : SourceAnchor := NlrcRule.doleContractingFinalPay.sourceAnchor
private def aPrescription : SourceAnchor := NlrcRule.prescriptionBoundary.sourceAnchor
private def aOfwSplit : SourceAnchor := NlrcRule.ofwSplit.sourceAnchor
private def aSeafarerHold : SourceAnchor := NlrcRule.seafarerHold.sourceAnchor
private def aKasambahay : SourceAnchor := NlrcRule.kasambahayBoundary.sourceAnchor
private def aCorpOfficer : SourceAnchor := NlrcRule.corpOfficerBoundary.sourceAnchor
private def aDoleNlrc : SourceAnchor := NlrcRule.doleNlrcBoundary.sourceAnchor
private def aQuitclaim : SourceAnchor := NlrcRule.quitclaimBoundary.sourceAnchor
private def aWorkerControlU : SourceAnchor := NlrcRule.workerControlU.sourceAnchor
private def aSenaExclU : SourceAnchor := NlrcRule.senaExclusionU.sourceAnchor
private def aSenaStageU : SourceAnchor := NlrcRule.senaStageU.sourceAnchor
private def aMeritsU : SourceAnchor := NlrcRule.meritsOutOfScopeU.sourceAnchor

private def regimeCitationIds : SpecialRegime → List String
  | .privateGeneral => []
  | .cbaOrUnionOrStrike =>
    [aBlrUnion.citationId, aUlp.citationId, aCbaVa.citationId, aStrikeLockout.citationId]
  | .ofwOrSeafarer => [aOfwSplit.citationId, aSeafarerHold.citationId]
  | .kasambahay => [aKasambahay.citationId]
  | .publicSectorCsc => [aLaJurisdiction.citationId]
  | .corporateOfficer => [aCorpOfficer.citationId, aLaJurisdiction.citationId]
  | .nonEerCivil => [aLaJurisdiction.citationId]
  | .unknown => [aLaJurisdiction.citationId, aDoleNlrc.citationId]

private def claimCitationIds (f : NlrcComplaintFacts) : List String :=
  aLaJurisdiction.citationId :: (
    (if f.claimDismissalOrSuspension then [aTermination.citationId] else []) ++
    (if f.claimWagesOrBenefits || f.claimIllegalDeduction then
       [aWages.citationId, aThirteenth.citationId] else []) ++
    (if f.claimFinalPayOrCoe then [aDoleContracting.citationId] else []) ++
    (if f.claimSettlementBreachOrQuitclaim then
       [aCompromise.citationId, aQuitclaim.citationId] else []) ++
    (if f.claimMissingContributions then [aSenaExclU.citationId] else []) ++
    [aMeritsU.citationId])

private def forumWarningCitationIds (f : NlrcComplaintFacts) (hasDoleBoundary : Bool) : List String :=
  aSenaExclU.citationId :: aPrescription.citationId :: aSenaStatutory.citationId :: (
    (if hasDoleBoundary then
       [aDoleVisitorial.citationId, aDoleSmallClaims.citationId, aDoleNlrc.citationId]
     else []) ++
    regimeCitationIds f.specialRegime)

private def buildSteps (f : NlrcComplaintFacts) : List ScenarioStep :=
  let a := evaluateNlrcComplaint f
  let hasHold := a.hasExclusionHold || a.hasSpecialRegimeCarveOut
  let missingReferral := a.referralRequestPendingOnly || a.nonSettledWithoutReferral
  -- 1. Intake: scope concerns and claims
  let sScope : ScenarioStep := {
    id := "nlrc_scope_concerns_and_claims"
    groupId := "intake_concerns"
    status := if a.hasAnyClaim then .ready else .unknown
    requirementKind := .baselineReview
    prerequisiteIds := []
    prerequisiteGroups := []
    missingFactIds := if a.hasAnyClaim then [] else ["claimScope"]
    layer := if a.hasAnyClaim then aLaJurisdiction.layer else .unresolved
    citationId := aLaJurisdiction.citationId
    citationIds := claimCitationIds f
    ruleStatus := aLaJurisdiction.status
    effectiveDate := aLaJurisdiction.effectiveDate }
  -- 2. Intake: optional evidence (ALWAYS optionalPreparation)
  let sOptional : ScenarioStep := {
    id := "nlrc_organize_optional_evidence"
    groupId := "intake_concerns"
    status := if f.hasOptionalEvidenceNotes then .completed else .ready
    requirementKind := .optionalPreparation
    prerequisiteIds := ["nlrc_scope_concerns_and_claims"]
    prerequisiteGroups := [["nlrc_scope_concerns_and_claims"]]
    missingFactIds := []
    layer := aDoleSena.layer
    citationId := aDoleSena.citationId
    citationIds := [aDoleSena.citationId, aNlrcRules.citationId]
    ruleStatus := aDoleSena.status
    effectiveDate := aDoleSena.effectiveDate }
  -- 3. Eligibility boundaries: worker status / classification review
  let workerCits : List String :=
    aWorkerControlU.citationId ::
      (if f.classification == .contractorOrAgency then
         [aWages.citationId, aDoleContracting.citationId] else [])
  let sWorker : ScenarioStep := {
    id := "nlrc_review_worker_status"
    groupId := "eligibility_boundaries"
    status := if a.classificationReviewNeeded then .unknown else .needsReview
    requirementKind := .unresolvedCheck
    prerequisiteIds := []
    prerequisiteGroups := []
    missingFactIds := if a.classificationReviewNeeded then ["classification"] else []
    layer := .unresolved
    citationId := aWorkerControlU.citationId
    citationIds := workerCits
    ruleStatus := aWorkerControlU.status
    effectiveDate := aWorkerControlU.effectiveDate }
  -- 4. Route warnings: forum boundaries, DOLE Art. 128-129, carve-outs, prescription
  let forumMissing : List String :=
    (if hasHold then ["specialRegimeOrExclusion"] else []) ++
    (if a.hasDoleVsNlrcBoundary then ["moneyClaimBandOrContinuity"] else [])
  let sForum : ScenarioStep := {
    id := "nlrc_check_forum_and_exclusions"
    groupId := "route_warnings"
    status := if hasHold then .unknown else .needsReview
    requirementKind := .unresolvedCheck
    prerequisiteIds := []
    prerequisiteGroups := []
    missingFactIds := forumMissing
    layer := .unresolved
    citationId := aSenaExclU.citationId
    citationIds := forumWarningCitationIds f a.hasDoleVsNlrcBoundary
    ruleStatus := aSenaExclU.status
    effectiveDate := aSenaExclU.effectiveDate }
  -- 4b. Route warnings: statutory SSS/PhilHealth/Pag-IBIG contributions out of Art. 224(a)(6) scope
  let sContrib : ScenarioStep := {
    id := "nlrc_route_statutory_contributions_out_of_scope"
    groupId := "route_warnings"
    status := if a.hasStatutoryContributionsOutOfScope then .unknown else .notApplicable
    requirementKind := .unresolvedCheck
    prerequisiteIds := ["nlrc_scope_concerns_and_claims"]
    prerequisiteGroups := [["nlrc_scope_concerns_and_claims"]]
    missingFactIds := if a.hasStatutoryContributionsOutOfScope then ["statutoryContributionsAgencyScope"] else []
    layer := .unresolved
    citationId := aLaJurisdiction.citationId
    citationIds := [aLaJurisdiction.citationId, aSenaExclU.citationId]
    ruleStatus := aLaJurisdiction.status
    effectiveDate := aLaJurisdiction.effectiveDate }
  -- 5. SEnA process: prepare or submit RFA
  let rfaPrereqs : List String :=
    if hasHold then
      ["nlrc_scope_concerns_and_claims", "nlrc_check_forum_and_exclusions"]
    else
      ["nlrc_scope_concerns_and_claims"]
  let rfaStatus : StepStatus :=
    match f.stage with
    | .notSubmitted => if hasHold then .blocked else .ready
    | .senaSubmittedAwaitingValidation | .senaConferenceScheduled | .senaReferralIssued
    | .nlrcDocketedOrPending | .postDecisionOrExecution => .completed
    | .unknown => .unknown
  let rfaMissing : List String :=
    (if f.stage == .unknown then ["stage"] else []) ++
    (if hasHold then ["specialRegimeOrExclusion"] else [])
  let sRfa : ScenarioStep := {
    id := "nlrc_prepare_or_submit_sena_rfa"
    groupId := "sena_process"
    status := rfaStatus
    requirementKind := .conditionalReview
    prerequisiteIds := rfaPrereqs
    prerequisiteGroups := rfaPrereqs.map (fun p => [p])
    missingFactIds := rfaMissing
    layer := if rfaStatus == .unknown then .unresolved else aSenaStatutory.layer
    citationId := aSenaStatutory.citationId
    citationIds := [aSenaStatutory.citationId, aDoleSena.citationId]
    ruleStatus := aSenaStatutory.status
    effectiveDate := aSenaStatutory.effectiveDate }
  -- 6. SEnA process: track validation and conference
  let trackStatus : StepStatus :=
    match f.stage with
    | .notSubmitted => .blocked
    | .senaSubmittedAwaitingValidation => .needsReview
    | .senaConferenceScheduled => .ready
    | .senaReferralIssued | .nlrcDocketedOrPending | .postDecisionOrExecution => .completed
    | .unknown => .unknown
  let sTrack : ScenarioStep := {
    id := "nlrc_track_sena_validation_and_conference"
    groupId := "sena_process"
    status := trackStatus
    requirementKind := .conditionalReview
    prerequisiteIds := ["nlrc_prepare_or_submit_sena_rfa"]
    prerequisiteGroups := [["nlrc_prepare_or_submit_sena_rfa"]]
    missingFactIds := if f.stage == .unknown then ["stage"] else []
    layer := if trackStatus == .unknown then .unresolved else aDoleSena.layer
    citationId := aDoleSena.citationId
    citationIds := [aDoleSena.citationId, aSenaStatutory.citationId]
    ruleStatus := aDoleSena.status
    effectiveDate := aDoleSena.effectiveDate }
  -- 7. SEnA process: verify officer-issued referral
  let refStatus : StepStatus :=
    match f.stage with
    | .nlrcDocketedOrPending | .postDecisionOrExecution => .completed
    | .senaReferralIssued => .needsReview
    | .unknown => .unknown
    | .notSubmitted | .senaSubmittedAwaitingValidation | .senaConferenceScheduled =>
      if a.referralActuallyIssued then .needsReview else .blocked
  let refMissing : List String :=
    (if f.stage == .unknown then ["stage"] else []) ++
    (if missingReferral then ["issuedReferralDocument"] else [])
  let sReferral : ScenarioStep := {
    id := "nlrc_verify_issued_sena_referral"
    groupId := "sena_process"
    status := refStatus
    requirementKind := .conditionalReview
    prerequisiteIds := ["nlrc_track_sena_validation_and_conference"]
    prerequisiteGroups := [["nlrc_track_sena_validation_and_conference"]]
    missingFactIds := refMissing
    layer := if refStatus == .unknown then .unresolved else aSenaStatutory.layer
    citationId := aSenaStatutory.citationId
    citationIds := [aSenaStatutory.citationId, aDoleSena.citationId, aSenaStageU.citationId]
    ruleStatus := aSenaStatutory.status
    effectiveDate := aSenaStatutory.effectiveDate }
  -- 8. NLRC preparation: verified complaint and position paper
  let prepStatus : StepStatus :=
    match f.stage with
    | .nlrcDocketedOrPending => .needsReview
    | .postDecisionOrExecution => .completed
    | .unknown => .unknown
    | .notSubmitted | .senaSubmittedAwaitingValidation | .senaConferenceScheduled
    | .senaReferralIssued =>
      if a.referralActuallyIssued && !hasHold then .ready else .blocked
  let prepMissing : List String :=
    (if f.stage == .unknown then ["stage"] else []) ++
    (if missingReferral then ["issuedReferralDocument"] else []) ++
    (if hasHold then ["specialRegimeOrExclusion"] else [])
  let sPrep : ScenarioStep := {
    id := "nlrc_prepare_verified_complaint_and_position_paper"
    groupId := "nlrc_preparation"
    status := prepStatus
    requirementKind := .conditionalReview
    prerequisiteIds := ["nlrc_verify_issued_sena_referral"]
    prerequisiteGroups := [["nlrc_verify_issued_sena_referral"]]
    missingFactIds := prepMissing
    layer := if prepStatus == .unknown then .unresolved else aLaJurisdiction.layer
    citationId := aLaJurisdiction.citationId
    citationIds := [aLaJurisdiction.citationId, aNlrcRules.citationId, aMeritsU.citationId]
    ruleStatus := aLaJurisdiction.status
    effectiveDate := aLaJurisdiction.effectiveDate }
  -- 9. Post-decision / settlement review: settlement or quitclaim check
  let settleStatus : StepStatus :=
    if a.settlementOrQuitclaimReviewNeeded then
      if f.claimSettlementBreachOrQuitclaim then .unknown else .needsReview
    else .notApplicable
  let sSettlement : ScenarioStep := {
    id := "nlrc_review_settlement_or_quitclaim"
    groupId := "post_decision_review"
    status := settleStatus
    requirementKind := .unresolvedCheck
    prerequisiteIds := ["nlrc_scope_concerns_and_claims"]
    prerequisiteGroups := [["nlrc_scope_concerns_and_claims"]]
    missingFactIds := if a.settlementOrQuitclaimReviewNeeded then ["settlementOrQuitclaimTerms"] else []
    layer := .unresolved
    citationId := aQuitclaim.citationId
    citationIds := [aQuitclaim.citationId, aCompromise.citationId]
    ruleStatus := aQuitclaim.status
    effectiveDate := aQuitclaim.effectiveDate }
  -- 10. Post-decision review: appeal and execution review
  let postStatus : StepStatus :=
    match f.stage with
    | .postDecisionOrExecution => .needsReview
    | .unknown => .unknown
    | _ => .blocked
  let sPostDecision : ScenarioStep := {
    id := "nlrc_review_post_decision_appeal_and_execution"
    groupId := "post_decision_review"
    status := postStatus
    requirementKind := .unresolvedCheck
    prerequisiteIds := ["nlrc_prepare_verified_complaint_and_position_paper"]
    prerequisiteGroups := [["nlrc_prepare_verified_complaint_and_position_paper"]]
    missingFactIds := if f.stage == .unknown then ["stage"] else []
    layer := if postStatus == .unknown then .unresolved else aAppealExec.layer
    citationId := aAppealExec.citationId
    citationIds := [aAppealExec.citationId, aNlrcRules.citationId, aPrescription.citationId]
    ruleStatus := aAppealExec.status
    effectiveDate := aAppealExec.effectiveDate }
  [sScope, sOptional, sWorker, sForum, sContrib, sRfa, sTrack, sReferral, sPrep, sSettlement, sPostDecision]

private def collectMissingFacts (f : NlrcComplaintFacts) : List MissingFact :=
  let a := evaluateNlrcComplaint f
  let hasHold := a.hasExclusionHold || a.hasSpecialRegimeCarveOut
  let missingReferral := a.referralRequestPendingOnly || a.nonSettledWithoutReferral
  let stageM : List MissingFact :=
    if f.stage == .unknown then
      [{ factId := "stage", layer := .unresolved,
         blockingStepIds := ["nlrc_prepare_or_submit_sena_rfa",
                             "nlrc_track_sena_validation_and_conference",
                             "nlrc_verify_issued_sena_referral",
                             "nlrc_prepare_verified_complaint_and_position_paper",
                             "nlrc_review_post_decision_appeal_and_execution"],
         affectedStepIds := ["nlrc_prepare_or_submit_sena_rfa",
                             "nlrc_track_sena_validation_and_conference",
                             "nlrc_verify_issued_sena_referral",
                             "nlrc_prepare_verified_complaint_and_position_paper",
                             "nlrc_review_post_decision_appeal_and_execution"],
         citationIds := [aSenaStageU.citationId] }]
    else []
  let claimM : List MissingFact :=
    if !a.hasAnyClaim then
      [{ factId := "claimScope", layer := .unresolved,
         blockingStepIds := [],
         affectedStepIds := ["nlrc_scope_concerns_and_claims"],
         citationIds := [aMeritsU.citationId, aLaJurisdiction.citationId] }]
    else []
  let classM : List MissingFact :=
    if a.classificationReviewNeeded then
      [{ factId := "classification", layer := .unresolved,
         blockingStepIds := [],
         affectedStepIds := ["nlrc_review_worker_status"],
         citationIds := [aWorkerControlU.citationId] }]
    else []
  let regimeM : List MissingFact :=
    if hasHold then
      [{ factId := "specialRegimeOrExclusion", layer := .unresolved,
         blockingStepIds := ["nlrc_prepare_or_submit_sena_rfa"],
         affectedStepIds := ["nlrc_check_forum_and_exclusions", "nlrc_prepare_or_submit_sena_rfa",
                             "nlrc_prepare_verified_complaint_and_position_paper"],
         citationIds := aSenaExclU.citationId :: aSenaStatutory.citationId :: regimeCitationIds f.specialRegime }]
    else []
  let contribM : List MissingFact :=
    if a.hasStatutoryContributionsOutOfScope then
      [{ factId := "statutoryContributionsAgencyScope", layer := .unresolved,
         blockingStepIds := [],
         affectedStepIds := ["nlrc_route_statutory_contributions_out_of_scope"],
         citationIds := [aLaJurisdiction.citationId, aSenaExclU.citationId] }]
    else []
  let refM : List MissingFact :=
    if missingReferral then
      [{ factId := "issuedReferralDocument", layer := .unresolved,
         blockingStepIds := ["nlrc_verify_issued_sena_referral",
                             "nlrc_prepare_verified_complaint_and_position_paper"],
         affectedStepIds := ["nlrc_verify_issued_sena_referral",
                             "nlrc_prepare_verified_complaint_and_position_paper"],
         citationIds := [aSenaStatutory.citationId, aSenaStageU.citationId] }]
    else []
  let doleBoundaryM : List MissingFact :=
    if a.hasDoleVsNlrcBoundary then
      [{ factId := "moneyClaimBandOrContinuity", layer := .unresolved,
         blockingStepIds := [],
         affectedStepIds := ["nlrc_check_forum_and_exclusions"],
         citationIds := [aDoleVisitorial.citationId, aDoleSmallClaims.citationId, aDoleNlrc.citationId] }]
    else []
  let settleM : List MissingFact :=
    if a.settlementOrQuitclaimReviewNeeded then
      [{ factId := "settlementOrQuitclaimTerms", layer := .unresolved,
         blockingStepIds := [],
         affectedStepIds := ["nlrc_review_settlement_or_quitclaim"],
         citationIds := [aQuitclaim.citationId, aCompromise.citationId] }]
    else []
  stageM ++ claimM ++ classM ++ regimeM ++ contribM ++ refM ++ doleBoundaryM ++ settleM

private def computeNextStepIds (f : NlrcComplaintFacts) : List String :=
  let a := evaluateNlrcComplaint f
  let hasHold := a.hasExclusionHold || a.hasSpecialRegimeCarveOut
  match f.stage with
  | .notSubmitted =>
    if hasHold then
      ["nlrc_check_forum_and_exclusions"]
    else
      ["nlrc_scope_concerns_and_claims", "nlrc_prepare_or_submit_sena_rfa"]
  | .senaSubmittedAwaitingValidation =>
    if hasHold then
      ["nlrc_check_forum_and_exclusions", "nlrc_track_sena_validation_and_conference"]
    else
      ["nlrc_track_sena_validation_and_conference"]
  | .senaConferenceScheduled =>
    if a.referralActuallyIssued then
      ["nlrc_verify_issued_sena_referral"]
    else
      ["nlrc_track_sena_validation_and_conference"]
  | .senaReferralIssued =>
    if hasHold then
      ["nlrc_check_forum_and_exclusions", "nlrc_verify_issued_sena_referral"]
    else
      ["nlrc_verify_issued_sena_referral", "nlrc_prepare_verified_complaint_and_position_paper"]
  | .nlrcDocketedOrPending =>
    if hasHold then
      ["nlrc_check_forum_and_exclusions", "nlrc_prepare_verified_complaint_and_position_paper"]
    else
      ["nlrc_prepare_verified_complaint_and_position_paper"]
  | .postDecisionOrExecution =>
    if a.settlementOrQuitclaimReviewNeeded then
      ["nlrc_review_post_decision_appeal_and_execution", "nlrc_review_settlement_or_quitclaim"]
    else
      ["nlrc_review_post_decision_appeal_and_execution"]
  | .unknown =>
    if hasHold then
      ["nlrc_check_forum_and_exclusions", "nlrc_scope_concerns_and_claims"]
    else
      ["nlrc_scope_concerns_and_claims", "nlrc_check_forum_and_exclusions"]

def evaluate (f : NlrcComplaintFacts) : ScenarioResult :=
  let stageInfo : StageInfo :=
    match f.stage with
    | .unknown =>
      { id := f.stage.code, layer := .unresolved, citationIds := [aSenaStageU.citationId] }
    | .nlrcDocketedOrPending =>
      { id := f.stage.code, layer := aLaJurisdiction.layer,
        citationIds := [aLaJurisdiction.citationId, aNlrcRules.citationId] }
    | .postDecisionOrExecution =>
      { id := f.stage.code, layer := aAppealExec.layer,
        citationIds := [aAppealExec.citationId, aLaJurisdiction.citationId] }
    | _ =>
      { id := f.stage.code, layer := aSenaStatutory.layer,
        citationIds := [aSenaStatutory.citationId, aDoleSena.citationId] }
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
  (allNlrcRules.map (·.sourceAnchor.citationId)).eraseDups.mergeSort

/-! ### Universal O(1) Structural Theorems (Tier 2 Internal Model Consistency) -/

private def canonicalStepIds : List String :=
  ["nlrc_scope_concerns_and_claims",
   "nlrc_organize_optional_evidence",
   "nlrc_review_worker_status",
   "nlrc_check_forum_and_exclusions",
   "nlrc_route_statutory_contributions_out_of_scope",
   "nlrc_prepare_or_submit_sena_rfa",
   "nlrc_track_sena_validation_and_conference",
   "nlrc_verify_issued_sena_referral",
   "nlrc_prepare_verified_complaint_and_position_paper",
   "nlrc_review_settlement_or_quitclaim",
   "nlrc_review_post_decision_appeal_and_execution"]

private theorem evaluate_stepIds_eq (f : NlrcComplaintFacts) :
    (evaluate f).stepIds = canonicalStepIds := by
  rfl

theorem nlrcLaborComplaint_guards_always_false (f : NlrcComplaintFacts) :
    (evaluate f).guards.allFalse = true := rfl

theorem nlrcLaborComplaint_always_synthetic_review_only (f : NlrcComplaintFacts) :
    (evaluate f).syntheticReviewOnly = true := rfl

private theorem nlrcLaborComplaint_step_ids_unique (f : NlrcComplaintFacts) :
    (evaluate f).stepIdsUnique = true := by
  unfold ScenarioResult.stepIdsUnique
  rw [evaluate_stepIds_eq]
  decide

private theorem nlrcLaborComplaint_next_steps_valid (f : NlrcComplaintFacts) :
    (evaluate f).nextStepsValid = true := by
  unfold ScenarioResult.nextStepsValid
  rw [evaluate_stepIds_eq]
  unfold evaluate computeNextStepIds
  dsimp only
  cases f.stage <;>
    cases ((evaluateNlrcComplaint f).hasExclusionHold || (evaluateNlrcComplaint f).hasSpecialRegimeCarveOut) <;>
    cases (evaluateNlrcComplaint f).referralActuallyIssued <;>
    cases (evaluateNlrcComplaint f).settlementOrQuitclaimReviewNeeded <;>
    decide

private theorem nlrcLaborComplaint_prereqs_valid (f : NlrcComplaintFacts) :
    (evaluate f).prereqIdsValid = true := by
  unfold ScenarioResult.prereqIdsValid
  rw [evaluate_stepIds_eq]
  unfold evaluate buildSteps
  simp only [List.all_cons, List.all_nil, Bool.and_true]
  cases ((evaluateNlrcComplaint f).hasExclusionHold || (evaluateNlrcComplaint f).hasSpecialRegimeCarveOut) <;>
    decide

private theorem nlrcLaborComplaint_missing_fact_refs_valid (f : NlrcComplaintFacts) :
    (evaluate f).missingFactRefsValid = true := by
  unfold ScenarioResult.missingFactRefsValid
  rw [evaluate_stepIds_eq]
  change (collectMissingFacts f).all _ = true
  unfold collectMissingFacts
  dsimp only
  simp only [List.all_append, Bool.and_eq_true]
  refine ⟨⟨⟨⟨⟨⟨⟨?_, ?_⟩, ?_⟩, ?_⟩, ?_⟩, ?_⟩, ?_⟩, ?_⟩
  · cases (f.stage == .unknown) <;> decide
  · cases (evaluateNlrcComplaint f).hasAnyClaim <;> decide
  · cases (evaluateNlrcComplaint f).classificationReviewNeeded <;> decide
  · cases ((evaluateNlrcComplaint f).hasExclusionHold || (evaluateNlrcComplaint f).hasSpecialRegimeCarveOut) <;>
      simp [canonicalStepIds]
  · cases (evaluateNlrcComplaint f).hasStatutoryContributionsOutOfScope <;> decide
  · cases ((evaluateNlrcComplaint f).referralRequestPendingOnly || (evaluateNlrcComplaint f).nonSettledWithoutReferral) <;>
      decide
  · cases (evaluateNlrcComplaint f).hasDoleVsNlrcBoundary <;> decide
  · cases (evaluateNlrcComplaint f).settlementOrQuitclaimReviewNeeded <;> decide

private theorem nlrcLaborComplaint_citations_non_empty (f : NlrcComplaintFacts) :
    (evaluate f).citationsNonEmpty = true := by
  unfold ScenarioResult.citationsNonEmpty evaluate
  dsimp only
  have hStage : (!(match f.stage with
      | .unknown =>
        ({ id := f.stage.code, layer := .unresolved, citationIds := [aSenaStageU.citationId] } : StageInfo)
      | .nlrcDocketedOrPending =>
        { id := f.stage.code, layer := aLaJurisdiction.layer,
          citationIds := [aLaJurisdiction.citationId, aNlrcRules.citationId] }
      | .postDecisionOrExecution =>
        { id := f.stage.code, layer := aAppealExec.layer,
          citationIds := [aAppealExec.citationId, aLaJurisdiction.citationId] }
      | _ =>
        { id := f.stage.code, layer := aSenaStatutory.layer,
          citationIds := [aSenaStatutory.citationId, aDoleSena.citationId] }).citationIds.isEmpty) = true := by
    cases f.stage <;> decide
  rw [hStage, Bool.true_and]
  unfold buildSteps claimCitationIds forumWarningCitationIds
  simp [aLaJurisdiction, aDoleSena, aWorkerControlU, aSenaExclU, aSenaStatutory, aQuitclaim, aAppealExec]

theorem nlrcLaborComplaint_graph_always_valid (f : NlrcComplaintFacts) :
    (evaluate f).graphValid = true := by
  unfold ScenarioResult.graphValid
  rw [nlrcLaborComplaint_guards_always_false,
      nlrcLaborComplaint_step_ids_unique,
      nlrcLaborComplaint_next_steps_valid,
      nlrcLaborComplaint_prereqs_valid,
      nlrcLaborComplaint_missing_fact_refs_valid,
      nlrcLaborComplaint_citations_non_empty]
  rfl

/-- Stage Invariant (Scenario): once submitted, scheduled, referred, docketed, or post-decision,
    `nlrc_prepare_or_submit_sena_rfa` is completed and never appears in `nextStepIds`. -/
theorem nlrcLaborComplaint_submitted_or_docketed_never_next_rfa (f : NlrcComplaintFacts)
    (h : f.stage = .senaSubmittedAwaitingValidation ∨ f.stage = .senaConferenceScheduled ∨
         f.stage = .senaReferralIssued ∨ f.stage = .nlrcDocketedOrPending ∨
         f.stage = .postDecisionOrExecution) :
    "nlrc_prepare_or_submit_sena_rfa" ∉ (evaluate f).nextStepIds ∧
    ((evaluate f).steps.find? (·.id == "nlrc_prepare_or_submit_sena_rfa")).map (·.status) =
      some .completed := by
  rcases h with h | h | h | h | h <;>
    simp [evaluate, computeNextStepIds, buildSteps, h] <;>
    split <;> simp

/-- Referral Invariant (Scenario): a party referral request without an officer-issued referral
    prior to referral issuance or docketing never unlocks verified-complaint preparation and
    records `issuedReferralDocument` in `missingFacts`. -/
theorem nlrcLaborComplaint_referral_request_never_unlocks_docketed_prep (f : NlrcComplaintFacts)
    (hreq : f.referral = .requestedByParty)
    (h1 : f.stage ≠ .senaReferralIssued)
    (h2 : f.stage ≠ .nlrcDocketedOrPending)
    (h3 : f.stage ≠ .postDecisionOrExecution) :
    "nlrc_prepare_verified_complaint_and_position_paper" ∉ (evaluate f).nextStepIds ∧
    "issuedReferralDocument" ∈ (evaluate f).missingFacts.map (·.factId) ∧
    ((evaluate f).steps.find? (·.id == "nlrc_prepare_verified_complaint_and_position_paper")).map (·.status) ≠
      some .ready ∧
    ((evaluate f).steps.find? (·.id == "nlrc_prepare_verified_complaint_and_position_paper")).map (·.status) ≠
      some .needsReview := by
  have hRef : (evaluateNlrcComplaint f).referralActuallyIssued = false ∧
              (evaluateNlrcComplaint f).referralRequestPendingOnly = true :=
    nlrc_referral_request_is_not_issued_referral f hreq h1 h2 h3
  cases hst : f.stage with
  | senaReferralIssued => exact absurd hst h1
  | nlrcDocketedOrPending => exact absurd hst h2
  | postDecisionOrExecution => exact absurd hst h3
  | notSubmitted | senaSubmittedAwaitingValidation | senaConferenceScheduled | unknown =>
    simp [evaluate, computeNextStepIds, collectMissingFacts, buildSteps, hst, hRef.1, hRef.2]
    try (split <;> simp)

/-- Classification Invariant (Scenario): disputed, contractor/agency, or unknown worker status
    surfaces `classification` as a non-blocking review item while preserving non-empty next steps
    and never marking SEnA RFA preparation `not_applicable`. -/
theorem nlrcLaborComplaint_uncertain_classification_preserves_assistance (f : NlrcComplaintFacts)
    (h : f.classification ≠ .reportedEmployee) :
    !(evaluate f).nextStepIds.isEmpty ∧
    "classification" ∈ (evaluate f).missingFacts.map (·.factId) ∧
    ((evaluate f).steps.find? (·.id == "nlrc_prepare_or_submit_sena_rfa")).map (·.status) ≠
      some .notApplicable := by
  have hCls : (evaluateNlrcComplaint f).classificationReviewNeeded = true :=
    (nlrc_uncertain_classification_never_denies_assistance f h).2
  cases hst : f.stage <;>
    simp [evaluate, computeNextStepIds, collectMissingFacts, buildSteps, hst, hCls] <;>
    (try constructor) <;> (try split <;> simp)

/-- Optional evidence is always marked `optionalPreparation`, never mandatory. -/
theorem nlrcLaborComplaint_optional_evidence_never_mandatory (f : NlrcComplaintFacts) :
    ((evaluate f).steps.find? (·.id == "nlrc_organize_optional_evidence")).map (·.requirementKind) =
      some .optionalPreparation := by
  simp [evaluate, buildSteps]

/-- Carve-out / Exclusion Invariant (Scenario): any urgent OSH/exclusion flag or non-private-general
    special regime prevents defaulting to `nlrc_prepare_or_submit_sena_rfa` as a next step or ready step. -/
theorem nlrcLaborComplaint_carveout_never_recommends_default_rfa (f : NlrcComplaintFacts)
    (h : f.hasUrgentOshOrExclusionFlag = true ∨ f.specialRegime ≠ .privateGeneral) :
    "nlrc_prepare_or_submit_sena_rfa" ∉ (evaluate f).nextStepIds ∧
    ((evaluate f).steps.find? (·.id == "nlrc_prepare_or_submit_sena_rfa")).map (·.status) ≠
      some .ready := by
  have hHold : ((evaluateNlrcComplaint f).hasExclusionHold || (evaluateNlrcComplaint f).hasSpecialRegimeCarveOut) = true := by
    rcases h with h | h <;> simp [evaluateNlrcComplaint, h]
  cases hst : f.stage <;>
    simp [evaluate, computeNextStepIds, buildSteps, hst, hHold] <;>
    (try split <;> simp)

/-- Statutory Contributions Out-of-Scope Invariant: reported missing SSS/PhilHealth/Pag-IBIG
    contributions always surface `nlrc_route_statutory_contributions_out_of_scope` as `unknown`
    and record `statutoryContributionsAgencyScope` in `missingFacts` without collapsing other claims. -/
theorem nlrcLaborComplaint_missing_contributions_routed_out_of_scope (f : NlrcComplaintFacts)
    (h : f.claimMissingContributions = true) :
    ((evaluate f).steps.find? (·.id == "nlrc_route_statutory_contributions_out_of_scope")).map (·.status) =
      some .unknown ∧
    "statutoryContributionsAgencyScope" ∈ (evaluate f).missingFacts.map (·.factId) := by
  simp [evaluate, buildSteps, collectMissingFacts, evaluateNlrcComplaint, h]

end UseCases.NlrcLaborComplaint
