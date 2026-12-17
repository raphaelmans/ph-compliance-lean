import PhComplianceLean.Common

/-!
  PhComplianceLean.Modules.SenaConciliation

  Bounded SEnA (Single-Entry Approach) preparation rules grounded in R.A. 10396 §1
  (Labor Code Art. 228, renumbered Art. 234) and DOLE D.O. 249-25 (Revised SEnA IRR).

  DISCLAIMER: Synthetic / review-only Tier 2 formal consistency model — NOT official
  Philippine law, NOT legal advice, NOT public legal guidance, and NOT reviewed by
  independent IBP counsel. Exact DOLE D.O. 249-25 section pinpoints and publication
  effectivity dates remain pending primary PDF verification and professional review.
  No output decides dismissal merits, selects a forum, computes a conciliation clock
  or statutory deadline, or authorizes a real filing.
-/
namespace PhComplianceLean.Modules.SenaConciliation

open PhComplianceLean

/-- Explicit SEnA procedural stage distinguishing unsubmitted, submitted awaiting
    validation, conference scheduled, referral actually issued, and unknown states. -/
inductive SenaStage where
  | notSubmitted
  | submittedAwaitingValidation
  | conferenceScheduled
  | referralIssued
  | unknown
  deriving DecidableEq, Repr

def SenaStage.code : SenaStage → String
  | .notSubmitted => "not_submitted"
  | .submittedAwaitingValidation => "submitted_awaiting_validation"
  | .conferenceScheduled => "conference_scheduled"
  | .referralIssued => "referral_issued"
  | .unknown => "stage_unknown"

/-- Bounded categorical employment-classification input.
    Never resolves the four-fold test or clears/denies assistance. -/
inductive WorkerClassificationInput where
  | reportedEmployee
  | disputedOrUncertain
  | unknown
  deriving DecidableEq, Repr

def WorkerClassificationInput.code : WorkerClassificationInput → String
  | .reportedEmployee => "reportedEmployee"
  | .disputedOrUncertain => "disputedOrUncertain"
  | .unknown => "unknown"

/-- Synthetic categorical SEnA preparation facts (Zero-PII; no names, dates, or claims). -/
structure SenaFacts where
  stage : SenaStage
  /-- Party request for referral/endorsement under Art. 228(b) — distinct from issued referral. -/
  referralRequested : Bool
  classification : WorkerClassificationInput
  hasDismissalConcern : Bool
  hasPayOrFinalPayConcern : Bool
  /-- Raised when Title VII-A Book V / CBA / union / DOLE exclusion issues may apply. -/
  hasExclusionOrCbaFlag : Bool
  /-- Whether optional supporting notes/records have been organized; never mandatory. -/
  hasOptionalEvidenceNotes : Bool
  deriving DecidableEq, Repr

/-- Source-lock anchors for the bounded SEnA kernel. -/
inductive SenaRule where
  | statutoryConciliation
  | doleSenaIrr
  | exclusionBoundary
  | stageUnresolved
  | classificationUncertainty
  | meritsOutOfScope
  deriving DecidableEq, Repr

def SenaRule.sourceAnchor : SenaRule → SourceAnchor
  | .statutoryConciliation => ⟨"CIT-RA-10396-ART234", .lawRegulator, none, .unreviewed⟩
  | .doleSenaIrr => ⟨"CIT-DOLE-DO-249-25", .lawRegulator, none, .unreviewed⟩
  | .exclusionBoundary => ⟨"CIT-SENA-EXCLUSION-UNRESOLVED", .unresolved, none, .unreviewed⟩
  | .stageUnresolved => ⟨"CIT-SENA-STAGE-UNRESOLVED", .unresolved, none, .unreviewed⟩
  | .classificationUncertainty => ⟨"CIT-WORKER-CONTROL-UNRESOLVED", .unresolved, none, .unreviewed⟩
  | .meritsOutOfScope => ⟨"CIT-SENA-MERITS-OUT-OF-SCOPE", .unresolved, none, .unreviewed⟩

def allSenaRules : List SenaRule :=
  [.statutoryConciliation, .doleSenaIrr, .exclusionBoundary, .stageUnresolved,
   .classificationUncertainty, .meritsOutOfScope]

/-- Pure SEnA preparation assessment. Every non-determination guard is structurally false. -/
structure SenaAssessment where
  recommendsRfaFiling : Bool
  awaitsValidation : Bool
  conferenceActive : Bool
  referralActuallyIssued : Bool
  referralRequestPendingOnly : Bool
  conciliationClockActive : Bool
  assistanceDenied : Bool
  classificationReviewNeeded : Bool
  exclusionReviewNeeded : Bool
  stageUnknown : Bool
  optionalEvidenceMandatory : Bool
  meritsDecided : Bool
  forumSelected : Bool
  deadlineComputed : Bool
  realFilingAuthorized : Bool
  deriving DecidableEq, Repr

def evaluateSena (f : SenaFacts) : SenaAssessment :=
  { recommendsRfaFiling := (f.stage == .notSubmitted) && !f.hasExclusionOrCbaFlag
    awaitsValidation := f.stage == .submittedAwaitingValidation
    conferenceActive := f.stage == .conferenceScheduled
    referralActuallyIssued := f.stage == .referralIssued
    referralRequestPendingOnly := f.referralRequested && (f.stage != .referralIssued)
    conciliationClockActive := false
    assistanceDenied := false
    classificationReviewNeeded := f.classification != .reportedEmployee
    exclusionReviewNeeded := f.hasExclusionOrCbaFlag
    stageUnknown := f.stage == .unknown
    optionalEvidenceMandatory := false
    meritsDecided := false
    forumSelected := false
    deadlineComputed := false
    realFilingAuthorized := false }

/-! ### Universal Negative-Invariant Theorems (Tier 2 Internal Model Consistency) -/

/-- Negative Invariant 1: No duplicate RFA filing recommendation once submitted,
    scheduled, or referred. -/
theorem submitted_or_later_never_recommends_duplicate_rfa (f : SenaFacts)
    (h : f.stage = .submittedAwaitingValidation ∨ f.stage = .conferenceScheduled ∨
         f.stage = .referralIssued) :
    (evaluateSena f).recommendsRfaFiling = false := by
  rcases h with h | h | h <;> simp [evaluateSena, h]

/-- Negative Invariant 2: Neither filing nor conference scheduling starts a
    conciliation clock or computes a deadline in this model. -/
theorem filing_or_scheduling_never_starts_conciliation_clock (f : SenaFacts) :
    (evaluateSena f).conciliationClockActive = false ∧
    (evaluateSena f).deadlineComputed = false := by
  exact ⟨rfl, rfl⟩

/-- Negative Invariant 3: A party's request for referral under Art. 228(b) is never
    treated as an actually issued referral/endorsement under Art. 228(a). -/
theorem referral_request_is_not_issued_referral (f : SenaFacts)
    (hreq : f.referralRequested = true) (hnot : f.stage ≠ .referralIssued) :
    (evaluateSena f).referralActuallyIssued = false ∧
    (evaluateSena f).referralRequestPendingOnly = true := by
  simp [evaluateSena, hreq, hnot]

/-- Negative Invariant 4: Uncertain or disputed worker classification opens a review
    question without causing blanket denial of SEnA preparation assistance. -/
theorem uncertain_classification_never_denies_assistance (f : SenaFacts)
    (h : f.classification = .disputedOrUncertain ∨ f.classification = .unknown) :
    (evaluateSena f).assistanceDenied = false ∧
    (evaluateSena f).classificationReviewNeeded = true := by
  rcases h with h | h <;> simp [evaluateSena, h]

/-- Unknown stage remains explicitly unknown and never recommends filing or assumes referral. -/
theorem unknown_stage_stays_unknown_without_filing_recommendation (f : SenaFacts)
    (h : f.stage = .unknown) :
    (evaluateSena f).stageUnknown = true ∧
    (evaluateSena f).recommendsRfaFiling = false ∧
    (evaluateSena f).referralActuallyIssued = false := by
  simp [evaluateSena, h]

/-- Optional preparation evidence is never marked legally mandatory. -/
theorem optional_evidence_never_mandatory (f : SenaFacts) :
    (evaluateSena f).optionalEvidenceMandatory = false := rfl

/-- Bounded scope guard: no merits ruling, forum choice, deadline, or real filing. -/
theorem sena_never_decides_merits_forum_or_deadline (f : SenaFacts) :
    (evaluateSena f).meritsDecided = false ∧
    (evaluateSena f).forumSelected = false ∧
    (evaluateSena f).deadlineComputed = false ∧
    (evaluateSena f).realFilingAuthorized = false := by
  exact ⟨rfl, rfl, rfl, rfl⟩

/-- Exclusion/CBA flag prevents defaulting the dispute to an RFA recommendation. -/
theorem exclusion_flag_blocks_default_rfa_recommendation (f : SenaFacts)
    (h : f.hasExclusionOrCbaFlag = true) :
    (evaluateSena f).exclusionReviewNeeded = true ∧
    (evaluateSena f).recommendsRfaFiling = false := by
  simp [evaluateSena, h]

end PhComplianceLean.Modules.SenaConciliation
