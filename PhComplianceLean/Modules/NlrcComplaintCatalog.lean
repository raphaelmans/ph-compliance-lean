import PhComplianceLean.Common

/-!
  PhComplianceLean.Modules.NlrcComplaintCatalog

  Bounded Philippine NLRC / Labor Complaint Catalog kernel separating claims, remedies,
  worker classification, EER continuity, money-claim band, special regimes, procedural stage,
  disposition, and referral posture.

  DISCLAIMER: Synthetic / review-only Tier 2 formal consistency model — NOT official
  Philippine law, NOT legal advice, NOT public legal guidance, and NOT reviewed by
  independent IBP counsel. Primary PDF verification and independent professional review
  remain pending for all encoded anchors. No output decides claim merits, selects a forum,
  computes statutory deadlines or monetary awards, or authorizes a real filing.
  Authoritative source mappings live exclusively in SOURCES.md.
-/
namespace PhComplianceLean.Modules.NlrcComplaintCatalog

open PhComplianceLean

/-- Categorical employment classification input (Zero-PII; never resolves the four-fold test). -/
inductive NlrcClassification where
  | reportedEmployee
  | disputedOrUncertain
  | contractorOrAgency
  | unknown
  deriving DecidableEq, Repr

def NlrcClassification.code : NlrcClassification → String
  | .reportedEmployee => "reportedEmployee"
  | .disputedOrUncertain => "disputedOrUncertain"
  | .contractorOrAgency => "contractorOrAgency"
  | .unknown => "unknown"

/-- Whether the employment relationship is reported as active, severed, or unknown. -/
inductive EerContinuity where
  | active
  | severed
  | unknown
  deriving DecidableEq, Repr

def EerContinuity.code : EerContinuity → String
  | .active => "active"
  | .severed => "severed"
  | .unknown => "unknown"

/-- Coarse statutory threshold band for Art. 129 vs. Art. 224 screening (never computes sums). -/
inductive MoneyClaimBand where
  | none
  | upTo5000
  | above5000
  | unknown
  deriving DecidableEq, Repr

def MoneyClaimBand.code : MoneyClaimBand → String
  | .none => "none"
  | .upTo5000 => "upTo5000"
  | .above5000 => "above5000"
  | .unknown => "unknown"

/-- Statutory regime or forum carve-out indicator. -/
inductive SpecialRegime where
  | privateGeneral
  | cbaOrUnionOrStrike
  | ofwOrSeafarer
  | kasambahay
  | publicSectorCsc
  | corporateOfficer
  | nonEerCivil
  | unknown
  deriving DecidableEq, Repr

def SpecialRegime.code : SpecialRegime → String
  | .privateGeneral => "privateGeneral"
  | .cbaOrUnionOrStrike => "cbaOrUnionOrStrike"
  | .ofwOrSeafarer => "ofwOrSeafarer"
  | .kasambahay => "kasambahay"
  | .publicSectorCsc => "publicSectorCsc"
  | .corporateOfficer => "corporateOfficer"
  | .nonEerCivil => "nonEerCivil"
  | .unknown => "unknown"

/-- Explicit procedural stage across SEnA pre-docketing, NLRC docketing, and post-decision. -/
inductive ComplaintStage where
  | notSubmitted
  | senaSubmittedAwaitingValidation
  | senaConferenceScheduled
  | senaReferralIssued
  | nlrcDocketedOrPending
  | postDecisionOrExecution
  | unknown
  deriving DecidableEq, Repr

def ComplaintStage.code : ComplaintStage → String
  | .notSubmitted => "not_submitted"
  | .senaSubmittedAwaitingValidation => "sena_submitted_awaiting_validation"
  | .senaConferenceScheduled => "sena_conference_scheduled"
  | .senaReferralIssued => "sena_referral_issued"
  | .nlrcDocketedOrPending => "nlrc_docketed_or_pending"
  | .postDecisionOrExecution => "post_decision_or_execution"
  | .unknown => "stage_unknown"

/-- Procedural disposition strictly separated from stage and referral posture. -/
inductive ProceduralDisposition where
  | openOrPending
  | settled
  | nonSettled
  | withdrawnOrDismissed
  | unknown
  deriving DecidableEq, Repr

def ProceduralDisposition.code : ProceduralDisposition → String
  | .openOrPending => "openOrPending"
  | .settled => "settled"
  | .nonSettled => "nonSettled"
  | .withdrawnOrDismissed => "withdrawnOrDismissed"
  | .unknown => "unknown"

/-- Referral posture strictly distinguishing party request from officer-issued endorsement. -/
inductive ReferralPosture where
  | none
  | requestedByParty
  | issuedByOfficer
  | unknown
  deriving DecidableEq, Repr

def ReferralPosture.code : ReferralPosture → String
  | .none => "none"
  | .requestedByParty => "requestedByParty"
  | .issuedByOfficer => "issuedByOfficer"
  | .unknown => "unknown"

/-- Synthetic categorical facts for the NLRC labor complaint catalog (18 fields, Zero-PII). -/
structure NlrcComplaintFacts where
  -- Multi-claim indicators
  claimDismissalOrSuspension : Bool
  claimWagesOrBenefits : Bool
  claimFinalPayOrCoe : Bool
  claimIllegalDeduction : Bool
  claimSettlementBreachOrQuitclaim : Bool
  claimMissingContributions : Bool
  -- Remedies sought (categorical only; never amounts or entitlements)
  remedyReinstatement : Bool
  remedyMoneyOrBackwages : Bool
  remedyEnforcementOrRecords : Bool
  -- Eligibility, applicability, and special regime
  classification : NlrcClassification
  employmentRelationshipActive : EerContinuity
  moneyClaimBand : MoneyClaimBand
  specialRegime : SpecialRegime
  -- Procedural stage, disposition, and referral posture (strictly separated)
  stage : ComplaintStage
  disposition : ProceduralDisposition
  referral : ReferralPosture
  -- Optional evidence notes (never mandatory) and urgent OSH/exclusion flag
  hasOptionalEvidenceNotes : Bool
  hasUrgentOshOrExclusionFlag : Bool
  deriving DecidableEq, Repr

/-- Source-lock rules pinning every citation ID in this kernel to SOURCES.md. -/
inductive NlrcRule where
  | laJurisdiction
  | doleVisitorial
  | doleSmallClaims
  | appealExecution
  | blrUnion
  | compromiseBar
  | senaStatutory
  | doleSenaIrr
  | nlrcRules2025
  | ulpBoundary
  | cbaVaBoundary
  | strikeLockoutBoundary
  | terminationCauses
  | wagesContracting
  | thirteenthMonth
  | doleContractingFinalPay
  | prescriptionBoundary
  | ofwSplit
  | seafarerHold
  | kasambahayBoundary
  | corpOfficerBoundary
  | doleNlrcBoundary
  | quitclaimBoundary
  | workerControlU
  | senaExclusionU
  | senaStageU
  | meritsOutOfScopeU
  deriving DecidableEq, Repr

def NlrcRule.sourceAnchor : NlrcRule → SourceAnchor
  | .laJurisdiction => ⟨"CIT-LC-ART224", .lawRegulator, none, .unreviewed⟩
  | .doleVisitorial => ⟨"CIT-LC-ART128", .lawRegulator, none, .unreviewed⟩
  | .doleSmallClaims => ⟨"CIT-LC-ART129", .lawRegulator, none, .unreviewed⟩
  | .appealExecution => ⟨"CIT-LC-ART229-230", .lawRegulator, none, .unreviewed⟩
  | .blrUnion => ⟨"CIT-LC-ART232", .lawRegulator, none, .unreviewed⟩
  | .compromiseBar => ⟨"CIT-LC-ART233", .lawRegulator, none, .unreviewed⟩
  | .senaStatutory => ⟨"CIT-RA-10396-ART234", .lawRegulator, none, .unreviewed⟩
  | .doleSenaIrr => ⟨"CIT-DOLE-DO-249-25", .lawRegulator, none, .unreviewed⟩
  | .nlrcRules2025 => ⟨"CIT-NLRC-RULES-2025", .unresolved, none, .unreviewed⟩
  | .ulpBoundary => ⟨"CIT-LC-ART259-260", .lawRegulator, none, .unreviewed⟩
  | .cbaVaBoundary => ⟨"CIT-LC-ART274-275", .lawRegulator, none, .unreviewed⟩
  | .strikeLockoutBoundary => ⟨"CIT-LC-ART278-279", .lawRegulator, none, .unreviewed⟩
  | .terminationCauses => ⟨"CIT-LC-ART297-301", .lawRegulator, none, .unreviewed⟩
  | .wagesContracting => ⟨"CIT-LC-ART106-118", .lawRegulator, none, .unreviewed⟩
  | .thirteenthMonth => ⟨"CIT-PD-851-MO28", .lawRegulator, none, .unreviewed⟩
  | .doleContractingFinalPay => ⟨"CIT-DOLE-DO174-LA06", .unresolved, none, .unreviewed⟩
  | .prescriptionBoundary => ⟨"CIT-LC-PRESCRIPTION", .unresolved, none, .unreviewed⟩
  | .ofwSplit => ⟨"CIT-RA-8042-10022-11641", .lawRegulator, none, .unreviewed⟩
  | .seafarerHold => ⟨"CIT-RA-12021-MATULA-HOLD", .unresolved, none, .unreviewed⟩
  | .kasambahayBoundary => ⟨"CIT-RA-10361-SEC37", .unresolved, none, .unreviewed⟩
  | .corpOfficerBoundary => ⟨"CIT-RA-8799-CORP", .unresolved, none, .unreviewed⟩
  | .doleNlrcBoundary => ⟨"CIT-SC-DOLE-NLRC-BOUNDARY", .lawRegulator, none, .unreviewed⟩
  | .quitclaimBoundary => ⟨"CIT-SC-QUITCLAIM", .unresolved, none, .unreviewed⟩
  | .workerControlU => ⟨"CIT-WORKER-CONTROL-UNRESOLVED", .unresolved, none, .unreviewed⟩
  | .senaExclusionU => ⟨"CIT-SENA-EXCLUSION-UNRESOLVED", .unresolved, none, .unreviewed⟩
  | .senaStageU => ⟨"CIT-SENA-STAGE-UNRESOLVED", .unresolved, none, .unreviewed⟩
  | .meritsOutOfScopeU => ⟨"CIT-SENA-MERITS-OUT-OF-SCOPE", .unresolved, none, .unreviewed⟩

def allNlrcRules : List NlrcRule :=
  [.laJurisdiction, .doleVisitorial, .doleSmallClaims, .appealExecution, .blrUnion,
   .compromiseBar, .senaStatutory, .doleSenaIrr, .nlrcRules2025, .ulpBoundary,
   .cbaVaBoundary, .strikeLockoutBoundary, .terminationCauses, .wagesContracting,
   .thirteenthMonth, .doleContractingFinalPay, .prescriptionBoundary, .ofwSplit,
   .seafarerHold, .kasambahayBoundary, .corpOfficerBoundary, .doleNlrcBoundary,
   .quitclaimBoundary, .workerControlU, .senaExclusionU, .senaStageU, .meritsOutOfScopeU]

/-- Count of active categorical claim indicators for multi-claim screening. -/
def claimCount (f : NlrcComplaintFacts) : Nat :=
  (if f.claimDismissalOrSuspension then 1 else 0) +
  (if f.claimWagesOrBenefits then 1 else 0) +
  (if f.claimFinalPayOrCoe then 1 else 0) +
  (if f.claimIllegalDeduction then 1 else 0) +
  (if f.claimSettlementBreachOrQuitclaim then 1 else 0) +
  (if f.claimMissingContributions then 1 else 0)

/-- Pure assessment record for the NLRC labor complaint kernel.
    Every non-determination guard is structurally false. -/
structure NlrcComplaintAssessment where
  hasAnyClaim : Bool
  isMixedClaim : Bool
  hasStatutoryContributionsOutOfScope : Bool
  hasSpecialRegimeCarveOut : Bool
  hasExclusionHold : Bool
  hasDoleVsNlrcBoundary : Bool
  recommendsRfaFiling : Bool
  referralActuallyIssued : Bool
  referralRequestPendingOnly : Bool
  nonSettledWithoutReferral : Bool
  settlementOrQuitclaimReviewNeeded : Bool
  classificationReviewNeeded : Bool
  assistanceDenied : Bool
  optionalEvidenceMandatory : Bool
  meritsDecided : Bool
  forumSelected : Bool
  deadlineComputed : Bool
  amountComputed : Bool
  realFilingAuthorized : Bool
  deriving DecidableEq, Repr

def evaluateNlrcComplaint (f : NlrcComplaintFacts) : NlrcComplaintAssessment :=
  let hasAnyClaim :=
    f.claimDismissalOrSuspension || f.claimWagesOrBenefits || f.claimFinalPayOrCoe ||
    f.claimIllegalDeduction || f.claimSettlementBreachOrQuitclaim || f.claimMissingContributions
  let isMixedClaim := claimCount f ≥ 2
  let hasStatutoryContributionsOutOfScope := f.claimMissingContributions
  let hasSpecialRegimeCarveOut := f.specialRegime != .privateGeneral
  let hasExclusionHold :=
    f.hasUrgentOshOrExclusionFlag ||
    f.specialRegime == .cbaOrUnionOrStrike ||
    f.specialRegime == .publicSectorCsc ||
    f.specialRegime == .corporateOfficer ||
    f.specialRegime == .nonEerCivil ||
    f.specialRegime == .unknown
  let hasDoleVsNlrcBoundary :=
    !f.remedyReinstatement &&
    !f.claimDismissalOrSuspension &&
    (f.claimWagesOrBenefits || f.claimFinalPayOrCoe || f.claimIllegalDeduction) &&
    (f.employmentRelationshipActive != .severed || f.moneyClaimBand != .above5000)
  let recommendsRfaFiling :=
    f.stage == .notSubmitted && !hasExclusionHold && f.specialRegime == .privateGeneral
  let referralActuallyIssued :=
    f.referral == .issuedByOfficer || f.stage == .senaReferralIssued
  let referralRequestPendingOnly :=
    f.referral == .requestedByParty &&
    f.stage != .senaReferralIssued &&
    f.stage != .nlrcDocketedOrPending &&
    f.stage != .postDecisionOrExecution
  let nonSettledWithoutReferral :=
    f.disposition == .nonSettled &&
    !referralActuallyIssued &&
    f.stage != .nlrcDocketedOrPending &&
    f.stage != .postDecisionOrExecution
  let settlementOrQuitclaimReviewNeeded :=
    f.claimSettlementBreachOrQuitclaim || f.disposition == .settled
  let classificationReviewNeeded := f.classification != .reportedEmployee
  { hasAnyClaim
    isMixedClaim
    hasStatutoryContributionsOutOfScope
    hasSpecialRegimeCarveOut
    hasExclusionHold
    hasDoleVsNlrcBoundary
    recommendsRfaFiling
    referralActuallyIssued
    referralRequestPendingOnly
    nonSettledWithoutReferral
    settlementOrQuitclaimReviewNeeded
    classificationReviewNeeded
    assistanceDenied := false
    optionalEvidenceMandatory := false
    meritsDecided := false
    forumSelected := false
    deadlineComputed := false
    amountComputed := false
    realFilingAuthorized := false }

/-! ### Universal Kernel Theorems (Tier 2 Internal Model Consistency) -/

/-- Guard Invariant: all five non-determination guards, assistance denial, and
    mandatory optional-evidence flags are universally false. -/
theorem nlrc_never_decides_merits_forum_deadline_amount (f : NlrcComplaintFacts) :
    (evaluateNlrcComplaint f).meritsDecided = false ∧
    (evaluateNlrcComplaint f).forumSelected = false ∧
    (evaluateNlrcComplaint f).deadlineComputed = false ∧
    (evaluateNlrcComplaint f).amountComputed = false ∧
    (evaluateNlrcComplaint f).realFilingAuthorized = false ∧
    (evaluateNlrcComplaint f).assistanceDenied = false ∧
    (evaluateNlrcComplaint f).optionalEvidenceMandatory = false :=
  ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩

/-- Stage Invariant: once submitted, scheduled, referred, docketed, or post-decision,
    the kernel never recommends filing a new SEnA RFA. -/
theorem nlrc_submitted_or_docketed_never_recommends_rfa (f : NlrcComplaintFacts)
    (h : f.stage = .senaSubmittedAwaitingValidation ∨ f.stage = .senaConferenceScheduled ∨
         f.stage = .senaReferralIssued ∨ f.stage = .nlrcDocketedOrPending ∨
         f.stage = .postDecisionOrExecution) :
    (evaluateNlrcComplaint f).recommendsRfaFiling = false := by
  rcases h with h | h | h | h | h <;> simp [evaluateNlrcComplaint, h]

/-- Referral Invariant: a party's request for referral is never treated as an
    officer-issued referral prior to referral issuance or docketing. -/
theorem nlrc_referral_request_is_not_issued_referral (f : NlrcComplaintFacts)
    (hreq : f.referral = .requestedByParty)
    (h1 : f.stage ≠ .senaReferralIssued)
    (h2 : f.stage ≠ .nlrcDocketedOrPending)
    (h3 : f.stage ≠ .postDecisionOrExecution) :
    (evaluateNlrcComplaint f).referralActuallyIssued = false ∧
    (evaluateNlrcComplaint f).referralRequestPendingOnly = true := by
  simp [evaluateNlrcComplaint, hreq, h1, h2, h3]

/-- Disposition Invariant: a non-settled disposition without an officer-issued referral
    remains blocked on referral verification prior to docketing. -/
theorem nlrc_non_settled_without_issued_referral_blocked (f : NlrcComplaintFacts)
    (hdisp : f.disposition = .nonSettled)
    (href : f.referral ≠ .issuedByOfficer)
    (h1 : f.stage ≠ .senaReferralIssued)
    (h2 : f.stage ≠ .nlrcDocketedOrPending)
    (h3 : f.stage ≠ .postDecisionOrExecution) :
    (evaluateNlrcComplaint f).referralActuallyIssued = false ∧
    (evaluateNlrcComplaint f).nonSettledWithoutReferral = true := by
  simp [evaluateNlrcComplaint, hdisp, href, h1, h2, h3]

/-- Classification Invariant: disputed, contractor/agency, or unknown worker status
    opens a classification review without denying preparation assistance. -/
theorem nlrc_uncertain_classification_never_denies_assistance (f : NlrcComplaintFacts)
    (h : f.classification ≠ .reportedEmployee) :
    (evaluateNlrcComplaint f).assistanceDenied = false ∧
    (evaluateNlrcComplaint f).classificationReviewNeeded = true := by
  simp [evaluateNlrcComplaint, h]

/-- Carve-out / Exclusion Invariant: any urgent OSH/exclusion flag or non-private-general
    special regime blocks defaulting the matter to a SEnA RFA filing recommendation. -/
theorem nlrc_carveout_or_exclusion_blocks_default_rfa (f : NlrcComplaintFacts)
    (h : f.hasUrgentOshOrExclusionFlag = true ∨ f.specialRegime ≠ .privateGeneral) :
    (evaluateNlrcComplaint f).recommendsRfaFiling = false := by
  rcases h with h | h <;> simp [evaluateNlrcComplaint, h]

/-- Mixed-Claim Monotonicity: adding or toggling claim flags never clears an active
    exclusion hold or classification review requirement. -/
theorem nlrc_mixed_claim_monotonic_warnings (f f' : NlrcComplaintFacts)
    (hExcl : f'.hasUrgentOshOrExclusionFlag = f.hasUrgentOshOrExclusionFlag)
    (hReg : f'.specialRegime = f.specialRegime)
    (hCls : f'.classification = f.classification) :
    (evaluateNlrcComplaint f').hasExclusionHold = (evaluateNlrcComplaint f).hasExclusionHold ∧
    (evaluateNlrcComplaint f').classificationReviewNeeded = (evaluateNlrcComplaint f).classificationReviewNeeded := by
  simp [evaluateNlrcComplaint, hExcl, hReg, hCls]

end PhComplianceLean.Modules.NlrcComplaintCatalog
