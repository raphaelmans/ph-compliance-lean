import PhComplianceLean.Model

/-! Registration v2: preparation and threshold screens only. No clearance or assessment. -/
namespace PhComplianceLean.Registration

inductive Sales where
  | unknown
  | known (php : Nat)
  deriving DecidableEq, Repr

structure Facts where
  entity : EntityType
  annualGrossSalesPhp : Sales
  netTaxableIncomePhp : Nat
  totalAssetsExclLandPhp : Nat
  elects8Percent : Bool
  employees : Nat
  spiRecords : Nat
  highRiskCoreProcessing : Bool
  hasMixedOrCrossBorderAmbiguity : Bool
  locality : LocalityStatus
  premisesUse : PremisesUseStatus
  existingTin : TinStatus
  commencement : CommencementTrigger
  deriving DecidableEq, Repr

/-- Construct a legacy profile only with an actual known amount, never a sentinel. -/
private def knownProfile (f : Facts) (sales : Nat) : FounderProfile :=
  { entity := f.entity, annualGrossSalesPhp := sales, netTaxableIncomePhp := f.netTaxableIncomePhp,
    totalAssetsExclLandPhp := f.totalAssetsExclLandPhp, elects8Percent := f.elects8Percent,
    employees := f.employees, spiRecords := f.spiRecords, highRiskCoreProcessing := f.highRiskCoreProcessing,
    hasMixedOrCrossBorderAmbiguity := f.hasMixedOrCrossBorderAmbiguity,
    locality := f.locality, premisesUse := f.premisesUse, existingTin := f.existingTin,
    commencement := f.commencement }

/-- A reported N/A is a request to review scope, never an exemption. -/
inductive LocalReview where
  | supplied | unknown | applicabilityReview
  deriving DecidableEq, Repr

def LocalReview.code : LocalReview → String
  | .supplied => "supplied"
  | .unknown => "unknown"
  | .applicabilityReview => "applicabilityReview"

def localityReview : LocalityStatus → LocalReview
  | .resolved => .supplied
  | .unknown => .unknown
  | .notApplicable => .applicabilityReview

def premisesReview : PremisesUseStatus → LocalReview
  | .allowed => .supplied
  | .unknown => .unknown
  | .notApplicable => .applicabilityReview

theorem not_applicable_is_review_not_missing :
    localityReview .notApplicable = .applicabilityReview ∧
    premisesReview .notApplicable = .applicabilityReview ∧
    localityReview .unknown = .unknown ∧ premisesReview .unknown = .unknown := by decide

structure TaxScreen where
  micro : Option Bool
  vatProxy : Option Bool
  regime : TaxRegimeResult
  deriving DecidableEq, Repr

def taxScreen (f : Facts) : TaxScreen :=
  match f.annualGrossSalesPhp with
  | .unknown => ⟨none, none, .unknown "sales_unknown"⟩
  | .known sales =>
    if f.hasMixedOrCrossBorderAmbiguity then ⟨none, none, .unknown "ambiguous"⟩
    else
      let p := knownProfile f sales
      ⟨some (isMicroTaxpayer p), some (requiresVat p), classifyTaxRegime p⟩

def npcReview (f : Facts) : Bool := npcSignal f.employees f.spiRecords f.highRiskCoreProcessing

def steps (f : Facts) : List StepId :=
  checklistFor f.entity f.locality f.premisesUse f.existingTin
    ((taxScreen f).vatProxy == some true) (npcReview f)

/-- A v2 evaluation cannot issue permission, even when every input is known. -/
def canEmitGreenClearance (_ : Facts) : Bool := false

def microAnchor : SourceAnchor := ⟨"CIT-RR-8-2024", .lawRegulator, none, .active⟩
def corporateAnchor : SourceAnchor := ⟨"CIT-RA-11534", .lawRegulator, none, .active⟩
def electionAnchor : SourceAnchor := ⟨"CIT-RA-10963-SEC5", .lawRegulator, none, .unreviewed⟩

/-- Full source-anchor list for the tax-regime screen without collapsing composite or
    unknown tax screens onto a single authority. -/
def taxRegimeAnchors (f : Facts) : List SourceAnchor :=
  match (taxScreen f).regime with
  | .opt8Percent | .graduatedPlusPct => [electionAnchor]
  | .vatPlusGraduated => [electionAnchor, StepId.birVatRegistration.sourceAnchor]
  | .rcit20PlusPct | .rcit25PlusPct => [corporateAnchor]
  | .vatPlusRcit20 | .vatPlusRcit25 => [corporateAnchor, StepId.birVatRegistration.sourceAnchor]
  | .unknown _ =>
    match f.entity with
    | .soleProp => [electionAnchor, StepId.birVatRegistration.sourceAnchor, microAnchor]
    | .opc | .corp => [corporateAnchor, StepId.birVatRegistration.sourceAnchor, microAnchor]

def taxRegimeCitationIds (f : Facts) : List String :=
  (taxRegimeAnchors f).map SourceAnchor.citationId

/-- Legally supported, active-branch prerequisite steps only. Never emits
    `lgu_barangay ← entity`, `bir_tin_status_unresolved ← entity`, or
    `bir_tin_status_unresolved` as a prerequisite edge. -/
def branchPrerequisiteSteps (f : Facts) (s : StepId) : List StepId :=
  let active := steps f
  let activeBir := active.filter fun b => b == .birCorPrimary || b == .birRecordUpdate
  let entityStep := entityRegStep f.entity
  match s with
  | .lguMayorsPermit => if active.contains .lguBarangay then [.lguBarangay] else []
  | .birCorPrimary | .birRecordUpdate => if active.contains entityStep then [entityStep] else []
  | .birAtpInvoicing | .birVatRegistration => activeBir
  | .npcDpoRegistration => if active.contains .npcBaselineDpa then [.npcBaselineDpa] else []
  | _ => []

theorem unknown_sales_fail_closed (f : Facts) (h : f.annualGrossSalesPhp = .unknown) :
    (taxScreen f).micro = none ∧ (taxScreen f).vatProxy = none ∧
    (taxScreen f).regime = .unknown "sales_unknown" ∧
    (taxScreen f).regime ≠ .opt8Percent ∧ canEmitGreenClearance f = false := by
  simp [taxScreen, h, canEmitGreenClearance]

theorem ambiguous_tax_screen_unknown (f : Facts) (h : f.hasMixedOrCrossBorderAmbiguity = true) :
    (taxScreen f).micro = none ∧ (taxScreen f).vatProxy = none ∧
    (taxScreen f).regime.isUnknown = true := by
  cases hs : f.annualGrossSalesPhp <;> simp [taxScreen, hs, h, TaxRegimeResult.isUnknown]

theorem vat_composite_regime_preserves_both_anchors (f : Facts)
    (h : (taxScreen f).regime = .vatPlusGraduated ∨
         (taxScreen f).regime = .vatPlusRcit20 ∨
         (taxScreen f).regime = .vatPlusRcit25) :
    "CIT-RA-11976" ∈ taxRegimeCitationIds f ∧
    (if f.entity == .soleProp then "CIT-RA-10963-SEC5" else "CIT-RA-11534") ∈
      taxRegimeCitationIds f := by
  rcases h with h | h | h
  · have he : f.entity = .soleProp := by
      cases hs : f.annualGrossSalesPhp <;> simp [taxScreen, hs] at h
      cases ha : f.hasMixedOrCrossBorderAmbiguity <;> simp [ha] at h
      cases hf : f.entity <;> simp [classifyTaxRegime, knownProfile, ha, hf] at h
      · rfl
      · split at h <;> split at h <;> cases h
      · split at h <;> split at h <;> cases h
    simp [taxRegimeCitationIds, taxRegimeAnchors, h, he, electionAnchor, StepId.sourceAnchor]
  · have he : f.entity ≠ .soleProp := by
      intro hsp
      cases hs : f.annualGrossSalesPhp <;> simp [taxScreen, hs] at h
      cases ha : f.hasMixedOrCrossBorderAmbiguity <;> simp [ha] at h
      simp [classifyTaxRegime, knownProfile, ha, hsp] at h
      split at h
      · cases h
      · split at h <;> cases h
    have hbeq : (f.entity == .soleProp) = false := beq_false_of_ne he
    simp [taxRegimeCitationIds, taxRegimeAnchors, h, hbeq, corporateAnchor, StepId.sourceAnchor]
  · have he : f.entity ≠ .soleProp := by
      intro hsp
      cases hs : f.annualGrossSalesPhp <;> simp [taxScreen, hs] at h
      cases ha : f.hasMixedOrCrossBorderAmbiguity <;> simp [ha] at h
      simp [classifyTaxRegime, knownProfile, ha, hsp] at h
      split at h
      · cases h
      · split at h <;> cases h
    have hbeq : (f.entity == .soleProp) = false := beq_false_of_ne he
    simp [taxRegimeCitationIds, taxRegimeAnchors, h, hbeq, corporateAnchor, StepId.sourceAnchor]

theorem unknown_tax_screen_preserves_all_affected_citations (f : Facts)
    (h : (taxScreen f).regime.isUnknown = true) :
    "CIT-RR-8-2024" ∈ taxRegimeCitationIds f ∧
    "CIT-RA-11976" ∈ taxRegimeCitationIds f ∧
    (if f.entity == .soleProp then "CIT-RA-10963-SEC5" else "CIT-RA-11534") ∈
      taxRegimeCitationIds f := by
  cases hr : (taxScreen f).regime <;>
    simp [hr, TaxRegimeResult.isUnknown] at h
  cases he : f.entity <;>
    simp [taxRegimeCitationIds, taxRegimeAnchors, hr, he, electionAnchor, corporateAnchor,
      microAnchor, StepId.sourceAnchor]

theorem branchPrerequisiteSteps_never_includes_unresolved_tin (f : Facts) (s : StepId) :
    .birTinStatusUnresolved ∉ branchPrerequisiteSteps f s := by
  unfold branchPrerequisiteSteps steps checklistFor
  cases f.entity <;> cases (f.locality == .resolved && f.premisesUse == .allowed) <;>
    cases f.existingTin <;> cases ((taxScreen f).vatProxy == some true) <;>
    cases npcReview f <;> cases s <;> decide

theorem branchPrerequisiteSteps_excludes_unsupported_edges (f : Facts) :
    branchPrerequisiteSteps f .lguBarangay = [] ∧
    branchPrerequisiteSteps f .birTinStatusUnresolved = [] := by
  exact ⟨rfl, rfl⟩

theorem no_vat_step_without_positive_proxy (f : Facts) (h : (taxScreen f).vatProxy ≠ some true) :
    .birVatRegistration ∉ steps f := by
  have hv : ((taxScreen f).vatProxy == some true) = false := by simp [h]
  unfold steps checklistFor
  rw [hv]
  cases f.entity <;> cases (f.locality == .resolved && f.premisesUse == .allowed) <;>
    cases f.existingTin <;> cases npcReview f <;> decide

theorem locality_requires_positive_facts (f : Facts)
    (h : f.locality ≠ .resolved ∨ f.premisesUse ≠ .allowed) :
    .lguLocalityUnresolved ∈ steps f ∧ .lguBarangay ∉ steps f ∧ .lguMayorsPermit ∉ steps f := by
  have blocked : (f.locality == .resolved && f.premisesUse == .allowed) = false := by
    rcases h with h | h <;> simp [h]
  unfold steps checklistFor
  rw [blocked]
  cases f.entity <;> cases f.existingTin <;> cases ((taxScreen f).vatProxy == some true) <;>
    cases npcReview f <;> decide

theorem registration_never_clears (f : Facts) : canEmitGreenClearance f = false := rfl

theorem steps_respect_prerequisites (f : Facts) : checklistRespectsPrereqs (steps f) = true := by
  unfold steps checklistFor
  cases f.entity <;> cases (f.locality == .resolved && f.premisesUse == .allowed) <;>
    cases f.existingTin <;> cases ((taxScreen f).vatProxy == some true) <;> cases npcReview f <;> decide

end PhComplianceLean.Registration
