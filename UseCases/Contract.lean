import PhComplianceLean.Common

/-!
  UseCases.Contract

  Canonical ScenarioEvaluationResult v1 model shared across composed statutory use cases.
  One accepted evaluation drives both checklist and flowchart views without client-side
  rule logic. Tier 2 internal model consistency only; pending Tier 1 IBP/PRC review.
-/
namespace UseCases

open PhComplianceLean

/-- Source-controlled rules revision independent of wall time and Git state. -/
def rulesRevision : String := "ph-compliance-lean-rules-v2.1"

/-- Source-controlled wire revision for ScenarioEvaluationResult v1. -/
def scenarioContractRevision : String := "public-scenarios-v1.1"

inductive StepStatus where
  | ready
  | blocked
  | needsReview
  | completed
  | unknown
  | notApplicable
  deriving DecidableEq, Repr

def StepStatus.code : StepStatus → String
  | .ready => "ready"
  | .blocked => "blocked"
  | .needsReview => "needs_review"
  | .completed => "completed"
  | .unknown => "unknown"
  | .notApplicable => "not_applicable"

inductive RequirementKind where
  | baselineReview
  | conditionalReview
  | optionalPreparation
  | unresolvedCheck
  deriving DecidableEq, Repr

def RequirementKind.code : RequirementKind → String
  | .baselineReview => "baseline_review"
  | .conditionalReview => "conditional_review"
  | .optionalPreparation => "optional_preparation"
  | .unresolvedCheck => "unresolved_check"

structure ScenarioGuards where
  canEmitGreenClearance : Bool := false
  isAutoApproved : Bool := false
  legalDetermination : Bool := false
  meritsDecided : Bool := false
  forumSelected : Bool := false
  deadlineComputed : Bool := false
  amountComputed : Bool := false
  realFilingAuthorized : Bool := false
  deriving DecidableEq, Repr

def defaultGuards : ScenarioGuards := {}

def ScenarioGuards.allFalse (g : ScenarioGuards) : Bool :=
  !g.canEmitGreenClearance &&
  !g.isAutoApproved &&
  !g.legalDetermination &&
  !g.meritsDecided &&
  !g.forumSelected &&
  !g.deadlineComputed &&
  !g.amountComputed &&
  !g.realFilingAuthorized

structure ScenarioStep where
  id : String
  groupId : String
  status : StepStatus
  requirementKind : RequirementKind
  prerequisiteIds : List String
  prerequisiteGroups : List (List String)
  missingFactIds : List String
  layer : EvidenceLayer
  citationId : String
  citationIds : List String
  ruleStatus : RuleStatus
  effectiveDate : Option String
  deriving DecidableEq, Repr

structure MissingFact where
  factId : String
  layer : EvidenceLayer
  blockingStepIds : List String
  affectedStepIds : List String
  citationIds : List String
  deriving DecidableEq, Repr

structure StageInfo where
  id : String
  layer : EvidenceLayer
  citationIds : List String
  deriving DecidableEq, Repr

structure ScenarioResult where
  scenarioId : String
  schemaVersion : Nat
  leanModule : String
  syntheticReviewOnly : Bool
  currentStage : StageInfo
  nextStepIds : List String
  steps : List ScenarioStep
  missingFacts : List MissingFact
  guards : ScenarioGuards
  deriving DecidableEq, Repr

def ScenarioResult.stepIds (r : ScenarioResult) : List String :=
  r.steps.map (·.id)

def ScenarioResult.stepIdsUnique (r : ScenarioResult) : Bool :=
  r.stepIds.eraseDups.length == r.stepIds.length

def ScenarioResult.nextStepsValid (r : ScenarioResult) : Bool :=
  let ids := r.stepIds
  r.nextStepIds.all (ids.contains ·)

def ScenarioResult.prereqIdsValid (r : ScenarioResult) : Bool :=
  let ids := r.stepIds
  r.steps.all fun s =>
    s.prerequisiteIds.all (fun p => p != s.id && ids.contains p) &&
    s.prerequisiteGroups.all (fun g => !g.isEmpty && g.all (fun p => p != s.id && ids.contains p))

def ScenarioResult.missingFactRefsValid (r : ScenarioResult) : Bool :=
  let ids := r.stepIds
  r.missingFacts.all fun mf =>
    !mf.citationIds.isEmpty &&
    mf.blockingStepIds.all (ids.contains ·) &&
    mf.affectedStepIds.all (ids.contains ·)

def ScenarioResult.citationsNonEmpty (r : ScenarioResult) : Bool :=
  !r.currentStage.citationIds.isEmpty &&
  r.steps.all fun s => !s.citationIds.isEmpty && s.citationIds.contains s.citationId

def ScenarioResult.graphValid (r : ScenarioResult) : Bool :=
  r.guards.allFalse &&
  r.stepIdsUnique &&
  r.nextStepsValid &&
  r.prereqIdsValid &&
  r.missingFactRefsValid &&
  r.citationsNonEmpty

end UseCases
