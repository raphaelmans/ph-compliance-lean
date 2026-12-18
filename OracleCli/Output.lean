import OracleCli.Input

/-! The common envelope separates preparation findings from module-specific results. -/
namespace OracleCli
open Lean PhComplianceLean PhPlatformPolicies.ProviderPolicies
open PhComplianceLean.Modules.StartupEmployerTriggers
open UseCases

inductive FindingStatus where
  | required | reviewRequired | unknown | notTriggered
  deriving DecidableEq

def FindingStatus.code : FindingStatus → String
  | .required => "required"
  | .reviewRequired => "review_required"
  | .unknown => "unknown"
  | .notTriggered => "not_triggered"

def finding (id : String) (status : FindingStatus) (a : SourceAnchor)
    (lane : Option String := none) (citationIds : List String := [a.citationId]) : Json :=
  let layer := if status == .unknown then "U" else a.layer.code
  let ids := if citationIds.isEmpty then [a.citationId] else citationIds
  json% {id: $id, status: $(status.code), layer: $layer, lane: $lane,
         citationId: $(a.citationId), citationIds: $ids,
         ruleStatus: $(a.status.code), effectiveDate: $(a.effectiveDate)}

def result (e : Entry) (input native : Json) (findings : List Json)
    (prerequisites : List Json := []) : Json :=
  Json.mkObj (e.fields ++ [("contractRevision", toJson contractRevision),
    ("input", input), ("native", native), ("findings", toJson findings),
    ("prerequisites", toJson prerequisites), ("canEmitGreenClearance", toJson false),
    ("isAutoApproved", toJson false), ("legalDetermination", toJson false)])

/-- Branch-scoped preparation dependencies within the bounded statutory model only;
    not authority for a legally mandatory filing order. -/
def prerequisite (f : Registration.Facts) (s : StepId) : Option Json :=
  let choices := Registration.branchPrerequisiteSteps f s
  if choices.isEmpty then none else
    let ids := ((s :: choices).map (·.sourceAnchor.citationId)).eraseDups
    some (json% {step: $(s.code), anyOf: $(choices.map StepId.code), citationIds: $ids,
                 scope: "bounded_statutory_model", legalOrder: false})

def stepFinding (s : StepId) : Json :=
  let status := match s with
    | .lguLocalityUnresolved | .birTinStatusUnresolved => FindingStatus.unknown
    | .npcBaselineDpa => .required
    | _ => .reviewRequired
  finding s.code status s.sourceAnchor s.lane.code

def screenStatus : Option Bool → FindingStatus
  | none => .unknown
  | some true => .reviewRequired
  | some false => .notTriggered

def coreResult (j : Json) (f : Registration.Facts) : Json :=
  let t := Registration.taxScreen f
  let steps := Registration.steps f
  let reason := match t.regime with | .unknown r => some r | _ => none
  let native := json% {screenOnly: true,
    localityReview: $((Registration.localityReview f.locality).code),
    premisesReview: $((Registration.premisesReview f.premisesUse).code),
    taxRegime: $(t.regime.code), unknownReason: $reason,
    microThreshold: $(t.micro), vatProxy: $(t.vatProxy), npcDpoReview: $(Registration.npcReview f),
    overdueBadgeEmitted: $(emitsOverdueBadgeTask onlineBadgeDisplayStatus),
    prereqsValid: $(checklistRespectsPrereqs steps), steps: $(steps.map StepId.code)}
  let taxAnchors := Registration.taxRegimeAnchors f
  let taxAnchor := taxAnchors.headD
    (if f.entity == .soleProp then Registration.electionAnchor else Registration.corporateAnchor)
  let taxCitationIds := taxAnchors.map SourceAnchor.citationId
  let timing := match f.commencement with
    | .unknown => FindingStatus.unknown
    | .notYet => .notTriggered
    | _ => .reviewRequired
  let screens := [finding "microThreshold" (screenStatus t.micro) Registration.microAnchor,
    finding "vatProxy" (screenStatus t.vatProxy) StepId.birVatRegistration.sourceAnchor,
    finding "taxRegime" (if t.regime.isUnknown then .unknown else .reviewRequired)
      taxAnchor none taxCitationIds,
    finding "commencement" timing StepId.birCorPrimary.sourceAnchor,
    finding "badgeOverdue" .notTriggered StepId.onlineBadgeOverdueTask.sourceAnchor]
  let npc := if Registration.npcReview f then [] else
    [finding StepId.npcDpoRegistration.code .notTriggered StepId.npcDpoRegistration.sourceAnchor]
  result core j native (steps.map stepFinding ++ screens ++ npc) (steps.filterMap (prerequisite f))

def classificationCode : ClassificationStatus → String
  | .reportedEmployee => "reportedEmployee"
  | .clearContractor => "clearContractor"
  | .unknown => "unknown"

def reviewJson : ReviewStatus → Json
  | .notRaised => json% {status: "notRaised", reasonCitationId: null}
  | .unknown r => json% {status: "unknown", reasonCitationId: $(r.sourceAnchor.citationId)}

def taskFinding (id : String) (b : Bool) (r : EmployerRule) : Json :=
  finding id (if b then .reviewRequired else .notTriggered) r.sourceAnchor

def reviewFinding (id : String) (v : ReviewStatus) (r : EmployerRule) : Json :=
  match v with
  | .notRaised => finding id .notTriggered r.sourceAnchor
  | .unknown reason => finding id .unknown reason.sourceAnchor

def laborResult (j : Json) (w : WorkforceProfile) (c : EmployerContext) : Json :=
  let r := evaluateEmployerReview w c
  let t := r.tasks
  let tasks := json% {requiresSssEmployer: $(t.requiresSssEmployer),
    requiresPhilHealthEmployer: $(t.requiresPhilHealthEmployer), requiresPagIbigEmployer: $(t.requiresPagIbigEmployer),
    requiresBirCompensationWithholding: $(t.requiresBirCompensationWithholding),
    requiresTelecommutingFairTreatment: $(t.requiresTelecommutingFairTreatment),
    requiresDoleNoticeReview: $(t.requiresDoleNoticeReview)}
  let native := json% {tasks: $tasks, readinessOnly: true, classification: $(classificationCode r.classification),
    employerAttribution: $(reviewJson r.employerAttribution), establishmentCoverage: $(reviewJson r.establishmentCoverage),
    circulars: $(reviewJson r.circulars), withholdingLiability: $(reviewJson r.withholdingLiability),
    telecommutingScope: $(reviewJson r.telecommutingScope), doleNotice: $(reviewJson r.doleNotice)}
  let classReasons := classificationReasons w c
  let classAnchor := (classReasons.headD .disputedControl).sourceAnchor
  let classCitationIds :=
    if classReasons.isEmpty then [EmployerRule.disputedControl.sourceAnchor.citationId]
    else classReasons.map (·.sourceAnchor.citationId)
  result labor j native [
    taskFinding "sss" t.requiresSssEmployer .sss,
    taskFinding "philHealth" t.requiresPhilHealthEmployer .philHealth,
    taskFinding "pagIbig" t.requiresPagIbigEmployer .pagIbig,
    taskFinding "compensationWithholding" t.requiresBirCompensationWithholding .compensationWithholding,
    taskFinding "telecommutingFairTreatment" t.requiresTelecommutingFairTreatment .telecommutingFairTreatment,
    finding "classificationReview" (if r.classification == .unknown then .unknown else .notTriggered)
      classAnchor none classCitationIds,
    reviewFinding "employerAttribution" r.employerAttribution .foreignEmployerOfRecord,
    reviewFinding "establishmentCoverage" r.establishmentCoverage .doleEstablishmentCoverage,
    reviewFinding "circulars" r.circulars .implementingCirculars,
    reviewFinding "withholdingLiability" r.withholdingLiability .withholdingLiability,
    reviewFinding "telecommutingScope" r.telecommutingScope .telecommutingScope,
    reviewFinding "doleNotice" r.doleNotice .doleNotice]

def policyResult (j : Json) (p : ProviderEvalInput) : Json :=
  let a := p.provider.sourceAnchor
  let outcome := assessPolicy p
  let status := if outcome == .unknown then FindingStatus.unknown else .reviewRequired
  let layer := if outcome == .unknown then "U" else a.layer.code
  let native := json% {outcome: $(outcome.code), historicalModelOnly: $((evaluateProvider p).code),
    narrowSupport: $(hasNarrowSupport p), statutoryIllegalityInferred: $(isStatutorilyIllegal outcome),
    isAutoApproved: $(isAutoApproved outcome)}
  result policy j native [json% {id: $(p.provider.code), status: $(status.code), layer: $layer,
    lane: null, citationId: $(a.citationId), citationIds: $([a.citationId]),
    ruleStatus: $(a.status.code), effectiveDate: $(a.effectiveDate)}]

def evaluate (id raw : String) : Decode Json := do
  let j ← Input.parse raw
  if id == core.moduleId then return coreResult j (← decodeCore j)
  if id == labor.moduleId then
    let (w, c) ← decodeLabor j
    return laborResult j w c
  if id == policy.moduleId then return policyResult j (← decodePolicy j)
  throw "unsupported module"

def scenarioStepJson (s : ScenarioStep) : Json :=
  json% {
    id: $(s.id),
    groupId: $(s.groupId),
    status: $(s.status.code),
    requirementKind: $(s.requirementKind.code),
    prerequisiteIds: $(s.prerequisiteIds),
    prerequisiteGroups: $(s.prerequisiteGroups),
    missingFactIds: $(s.missingFactIds),
    layer: $(s.layer.code),
    citationId: $(s.citationId),
    citationIds: $(s.citationIds),
    ruleStatus: $(s.ruleStatus.code),
    effectiveDate: $(s.effectiveDate)
  }

def missingFactJson (mf : MissingFact) : Json :=
  json% {
    factId: $(mf.factId),
    layer: $(mf.layer.code),
    blockingStepIds: $(mf.blockingStepIds),
    affectedStepIds: $(mf.affectedStepIds),
    citationIds: $(mf.citationIds)
  }

def guardsJson (g : ScenarioGuards) : Json :=
  json% {
    canEmitGreenClearance: $(g.canEmitGreenClearance),
    isAutoApproved: $(g.isAutoApproved),
    legalDetermination: $(g.legalDetermination),
    meritsDecided: $(g.meritsDecided),
    forumSelected: $(g.forumSelected),
    deadlineComputed: $(g.deadlineComputed),
    amountComputed: $(g.amountComputed),
    realFilingAuthorized: $(g.realFilingAuthorized)
  }

def scenarioResultJson (input : Json) (r : ScenarioResult) : Json :=
  let stage := json% {
    id: $(r.currentStage.id),
    layer: $(r.currentStage.layer.code),
    citationIds: $(r.currentStage.citationIds)
  }
  Json.mkObj [
    ("contractRevision", toJson scenarioContractRevision),
    ("rulesRevision", toJson rulesRevision),
    ("scenarioId", toJson r.scenarioId),
    ("schemaVersion", toJson r.schemaVersion),
    ("kind", toJson "statutory_scenario"),
    ("leanModule", toJson r.leanModule),
    ("evidenceTier", toJson "Tier 2"),
    ("reviewStatus", toJson "unreviewed"),
    ("syntheticReviewOnly", toJson r.syntheticReviewOnly),
    ("currentStage", stage),
    ("nextStepIds", toJson r.nextStepIds),
    ("steps", toJson (r.steps.map scenarioStepJson)),
    ("missingFacts", toJson (r.missingFacts.map missingFactJson)),
    ("guards", guardsJson r.guards),
    ("input", input)
  ]

def evaluateScenario (id raw : String) : Decode Json := do
  let j ← Input.parse raw
  if id == businessRegistrationScenario.scenarioId then
    return scenarioResultJson j (BusinessRegistration.evaluate (← decodeBusinessRegistrationScenario j))
  if id == dismissalSenaScenario.scenarioId then
    return scenarioResultJson j (DismissalSenaPrep.evaluate (← decodeDismissalSenaScenario j))
  if id == nlrcLaborComplaintScenario.scenarioId then
    return scenarioResultJson j (NlrcLaborComplaint.evaluate (← decodeNlrcLaborComplaintScenario j))
  throw "unsupported scenario"

end OracleCli
