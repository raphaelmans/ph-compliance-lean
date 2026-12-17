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

theorem unknown_sales_fail_closed (f : Facts) (h : f.annualGrossSalesPhp = .unknown) :
    (taxScreen f).micro = none ∧ (taxScreen f).vatProxy = none ∧
    (taxScreen f).regime = .unknown "sales_unknown" ∧
    (taxScreen f).regime ≠ .opt8Percent ∧ canEmitGreenClearance f = false := by
  simp [taxScreen, h, canEmitGreenClearance]

theorem ambiguous_tax_screen_unknown (f : Facts) (h : f.hasMixedOrCrossBorderAmbiguity = true) :
    (taxScreen f).micro = none ∧ (taxScreen f).vatProxy = none ∧
    (taxScreen f).regime.isUnknown = true := by
  cases hs : f.annualGrossSalesPhp <;> simp [taxScreen, hs, h, TaxRegimeResult.isUnknown]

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
