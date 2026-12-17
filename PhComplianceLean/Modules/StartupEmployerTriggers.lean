import PhComplianceLean.Common

/-!
Bounded startup employer triggers. Tier 2: Formal Rule Proof (internal model consistency only).
Tier 1 IBP counsel and PRC CPA review is pending. The count is a readiness signal, not the
legal start of coverage. No result grants an exemption, assigns a filing deadline, or
determines a tax amount. In particular, employer coverage and self-employment can raise
questions independently of an employee report.
-/
namespace PhComplianceLean.Modules.StartupEmployerTriggers

/-- Private-sector PH workforce facts. Count only reported employees assumed within the
    covered cohort, not disputed contractors. Remote work is a signal, not a finding that
    an agreed telecommuting program exists. -/
structure WorkforceProfile where
  phEmployees : Nat
  /-- In mixed teams, this signal refers to the employee cohort, not contractors alone. -/
  usesRemoteWork : Bool
  hasIndependentContractors : Bool
  contractorControlDisputed : Bool
  deriving DecidableEq, Repr

/-- Separate from headcount: either issue can arise before any employee is reported.
    The circular flag concerns additional unverified guidance, not the two DOLE gaps below. -/
structure EmployerContext where
  foreignEmployerOfRecord : Bool
  unverifiedImplementingCirculars : Bool
  deriving DecidableEq, Repr

/-- Each `requires...` flag means **open a readiness/review task** only. False means no
    trigger from this count, not an exemption. Wage payment and exceptions still need review. -/
structure EmployerObligations where
  requiresSssEmployer : Bool
  requiresPhilHealthEmployer : Bool
  requiresPagIbigEmployer : Bool
  requiresBirCompensationWithholding : Bool
  requiresTelecommutingFairTreatment : Bool
  requiresDoleNoticeReview : Bool
  deriving DecidableEq, Repr

inductive ClassificationStatus where
  | reportedEmployee
  | clearContractor
  | unknown
  deriving DecidableEq, Repr

/-- L: statutory review topics. U: open facts or unavailable implementing texts. -/
inductive EmployerRule where
  | sss | philHealth | pagIbig | compensationWithholding | telecommutingFairTreatment
  | withholdingLiability | telecommutingScope | doleNotice
  | doleEstablishmentCoverage | disputedControl
  | foreignEmployerOfRecord | implementingCirculars | noReportedEmployees
  deriving DecidableEq, Repr

def EmployerRule.sourceAnchor : EmployerRule → SourceAnchor
  | .sss => ⟨"CIT-RA-11199", .lawRegulator, none, .unreviewed⟩
  | .philHealth => ⟨"CIT-RA-11223", .lawRegulator, none, .unreviewed⟩
  | .pagIbig => ⟨"CIT-RA-9679", .lawRegulator, none, .unreviewed⟩
  | .compensationWithholding => ⟨"CIT-RA-8424-SEC-79", .lawRegulator, none, .unreviewed⟩
  | .telecommutingFairTreatment => ⟨"CIT-RA-11165", .lawRegulator, none, .unreviewed⟩
  | .withholdingLiability => ⟨"CIT-WAGE-WITHHOLDING-UNRESOLVED", .unresolved, none, .unreviewed⟩
  | .telecommutingScope => ⟨"CIT-TELECOMMUTING-SCOPE-UNRESOLVED", .unresolved, none, .unreviewed⟩
  | .doleNotice => ⟨"CIT-DOLE-DO-237-22", .unresolved, none, .unreviewed⟩
  | .doleEstablishmentCoverage => ⟨"CIT-DOLE-RULE-1020", .unresolved, none, .unreviewed⟩
  | .disputedControl => ⟨"CIT-WORKER-CONTROL-UNRESOLVED", .unresolved, none, .unreviewed⟩
  | .foreignEmployerOfRecord => ⟨"CIT-FOREIGN-EOR-UNRESOLVED", .unresolved, none, .unreviewed⟩
  | .implementingCirculars => ⟨"CIT-EMPLOYER-CIRCULARS-UNVERIFIED", .unresolved, none, .unreviewed⟩
  | .noReportedEmployees => ⟨"CIT-NO-REPORTED-EMPLOYEES-UNRESOLVED", .unresolved, none, .unreviewed⟩

/-- Count only reported employees. Contractor disputes remain a separate review question. -/
def evaluateEmployerObligations (p : WorkforceProfile) : EmployerObligations :=
  let hired := decide (p.phEmployees ≥ 1)
  let remote := hired && p.usesRemoteWork
  { requiresSssEmployer := hired
    requiresPhilHealthEmployer := hired
    requiresPagIbigEmployer := hired
    requiresBirCompensationWithholding := hired
    requiresTelecommutingFairTreatment := remote
    requiresDoleNoticeReview := remote }

/-- No four-fold test is decided here. A label without a recorded dispute is still not
    contractor clearance. A dispute overrides even a missing contractor flag. -/
def evaluateWorkerClassification (p : WorkforceProfile) : ClassificationStatus :=
  if p.hasIndependentContractors || p.contractorControlDisputed || p.phEmployees == 0 then
    .unknown
  else .reportedEmployee

/-- `notRaised` means only that the input did not raise this question. Neither branch
    represents permission, noncoverage or liability. An open question carries its source. -/
inductive ReviewStatus where
  | notRaised
  | unknown (reason : EmployerRule)
  deriving DecidableEq, Repr

def reviewIf (raised : Bool) (reason : EmployerRule) : ReviewStatus :=
  if raised then .unknown reason else .notRaised

structure EmployerReview where
  tasks : EmployerObligations
  classification : ClassificationStatus
  employerAttribution : ReviewStatus
  establishmentCoverage : ReviewStatus
  circulars : ReviewStatus
  withholdingLiability : ReviewStatus
  telecommutingScope : ReviewStatus
  doleNotice : ReviewStatus
  deriving DecidableEq, Repr

/-- Task signals survive unresolved questions; they never assign responsibility to a
    particular employer. Neither headcount nor a circular flag settles Rule 1020. -/
def evaluateEmployerReview (p : WorkforceProfile) (c : EmployerContext) : EmployerReview :=
  let tasks := evaluateEmployerObligations p
  { tasks
    classification := if c.foreignEmployerOfRecord then .unknown else evaluateWorkerClassification p
    employerAttribution := reviewIf c.foreignEmployerOfRecord .foreignEmployerOfRecord
    establishmentCoverage := .unknown .doleEstablishmentCoverage
    circulars := reviewIf c.unverifiedImplementingCirculars .implementingCirculars
    withholdingLiability := reviewIf tasks.requiresBirCompensationWithholding .withholdingLiability
    telecommutingScope := reviewIf tasks.requiresTelecommutingFairTreatment .telecommutingScope
    doleNotice := reviewIf tasks.requiresDoleNoticeReview .doleNotice }

theorem zeroEmployees_doesNotTriggerMandatoryEmployerRegistrations
    (p : WorkforceProfile) (h : p.phEmployees = 0) :
    (evaluateEmployerObligations p).requiresSssEmployer = false ∧
    (evaluateEmployerObligations p).requiresPhilHealthEmployer = false ∧
    (evaluateEmployerObligations p).requiresPagIbigEmployer = false ∧
    (evaluateEmployerObligations p).requiresBirCompensationWithholding = false := by
  simp [evaluateEmployerObligations, h]

theorem firstEmployeeHired_triggersSssPhilhealthPagibigAndBirWithholding
    (p : WorkforceProfile) (h : p.phEmployees ≥ 1) :
    (evaluateEmployerObligations p).requiresSssEmployer = true ∧
    (evaluateEmployerObligations p).requiresPhilHealthEmployer = true ∧
    (evaluateEmployerObligations p).requiresPagIbigEmployer = true ∧
    (evaluateEmployerObligations p).requiresBirCompensationWithholding = true := by
  exact ⟨decide_eq_true h, decide_eq_true h, decide_eq_true h, decide_eq_true h⟩

theorem independentContractorMisclassificationRisk_returnsUnknown
    (p : WorkforceProfile) (hc : p.hasIndependentContractors = true)
    (hd : p.contractorControlDisputed = true) :
    evaluateWorkerClassification p = .unknown := by
  simp [evaluateWorkerClassification, hc, hd]

theorem remoteEmployee_triggersTelecommutingFairTreatment
    (p : WorkforceProfile) (h : p.phEmployees ≥ 1) (hr : p.usesRemoteWork = true) :
    (evaluateEmployerObligations p).requiresTelecommutingFairTreatment = true := by
  change (decide (p.phEmployees ≥ 1) && p.usesRemoteWork) = true
  rw [decide_eq_true h, hr]
  rfl

theorem remoteEmployee_opensBothReviewsWithoutDeterminingCoverage
    (p : WorkforceProfile) (c : EmployerContext) (h : p.phEmployees ≥ 1)
    (hr : p.usesRemoteWork = true) :
    (evaluateEmployerReview p c).tasks.requiresTelecommutingFairTreatment = true ∧
    (evaluateEmployerReview p c).tasks.requiresDoleNoticeReview = true ∧
    (evaluateEmployerReview p c).telecommutingScope = .unknown .telecommutingScope ∧
    (evaluateEmployerReview p c).doleNotice = .unknown .doleNotice := by
  simp [evaluateEmployerReview, evaluateEmployerObligations, reviewIf, h, hr]

theorem remoteReviews_iff_remoteEmployee (p : WorkforceProfile) :
    ((evaluateEmployerObligations p).requiresTelecommutingFairTreatment = true ↔
      p.phEmployees ≥ 1 ∧ p.usesRemoteWork = true) ∧
    ((evaluateEmployerObligations p).requiresDoleNoticeReview = true ↔
      p.phEmployees ≥ 1 ∧ p.usesRemoteWork = true) := by
  simp [evaluateEmployerObligations]

theorem withholdingReview_doesNotDetermineLiability
    (p : WorkforceProfile) (c : EmployerContext) (h : p.phEmployees ≥ 1) :
    (evaluateEmployerReview p c).withholdingLiability = .unknown .withholdingLiability := by
  simp [evaluateEmployerReview, evaluateEmployerObligations, reviewIf, h]

theorem disputedControl_alwaysUnknown (p : WorkforceProfile) (c : EmployerContext)
    (hd : p.contractorControlDisputed = true) :
    (evaluateEmployerReview p c).classification = .unknown := by
  simp [evaluateEmployerReview, evaluateWorkerClassification, hd]

theorem contractorLabelAlone_neverClears (p : WorkforceProfile) (c : EmployerContext)
    (hc : p.hasIndependentContractors = true) :
    (evaluateEmployerReview p c).classification = .unknown := by
  simp [evaluateEmployerReview, evaluateWorkerClassification, hc]

theorem employerReview_neverClearsContractor (p : WorkforceProfile) (c : EmployerContext) :
    (evaluateEmployerReview p c).classification ≠ .clearContractor := by
  change (if c.foreignEmployerOfRecord then .unknown else evaluateWorkerClassification p) ≠
    ClassificationStatus.clearContractor
  split
  · decide
  · unfold evaluateWorkerClassification
    split <;> decide

theorem foreignEmployerOfRecord_returnsUnknown (p : WorkforceProfile) (c : EmployerContext)
    (hf : c.foreignEmployerOfRecord = true) :
    (evaluateEmployerReview p c).employerAttribution = .unknown .foreignEmployerOfRecord ∧
    (evaluateEmployerReview p c).classification = .unknown := by
  simp [evaluateEmployerReview, reviewIf, hf]

theorem employeeCount_neverSettlesRule1020 (p : WorkforceProfile) (c : EmployerContext) :
    (evaluateEmployerReview p c).establishmentCoverage = .unknown .doleEstablishmentCoverage := by
  rfl

theorem unverifiedImplementingCirculars_returnUnknown (p : WorkforceProfile) (c : EmployerContext)
    (hu : c.unverifiedImplementingCirculars = true) :
    (evaluateEmployerReview p c).circulars = .unknown .implementingCirculars := by
  simp [evaluateEmployerReview, reviewIf, hu]

/-- Exact Layer-U reasons explaining why `classification == .unknown`, without collapsing
    multiple triggers or citing contractor-control disputes when only headcount is zero. -/
def classificationReasons (p : WorkforceProfile) (c : EmployerContext) : List EmployerRule :=
  let eor := if c.foreignEmployerOfRecord then [.foreignEmployerOfRecord] else []
  let control :=
    if p.hasIndependentContractors || p.contractorControlDisputed then [.disputedControl] else []
  let zero :=
    if p.phEmployees == 0 && !c.foreignEmployerOfRecord &&
        !p.hasIndependentContractors && !p.contractorControlDisputed then
      [.noReportedEmployees]
    else []
  eor ++ control ++ zero

theorem zero_employees_only_does_not_cite_disputed_control
    (p : WorkforceProfile) (c : EmployerContext)
    (hz : p.phEmployees = 0)
    (he : c.foreignEmployerOfRecord = false)
    (hc : p.hasIndependentContractors = false)
    (hd : p.contractorControlDisputed = false) :
    classificationReasons p c = [.noReportedEmployees] ∧
    .disputedControl ∉ classificationReasons p c := by
  simp [classificationReasons, hz, he, hc, hd]

theorem classificationReasons_nonempty_iff_unknown
    (p : WorkforceProfile) (c : EmployerContext) :
    classificationReasons p c ≠ [] ↔
      (evaluateEmployerReview p c).classification = .unknown := by
  cases he : c.foreignEmployerOfRecord <;>
    cases hc : p.hasIndependentContractors <;>
    cases hd : p.contractorControlDisputed <;>
    cases hz : (p.phEmployees == 0) <;>
    simp [classificationReasons, evaluateEmployerReview, evaluateWorkerClassification,
      he, hc, hd, hz]

end PhComplianceLean.Modules.StartupEmployerTriggers
