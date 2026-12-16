import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.OpcForeignIncome

  Issue #10: Encode OPC Statutory Exclusions, Financing Burden & Foreign-Income Escalation
  (R.A. 11232 §§116 & 130, NIRC §23(A), and cross-border US LLC Form 5472 escalation).

  DISCLAIMER: Tier 2 formal rule proof (internal model consistency only) — NOT official
  Philippine or U.S. law, NOT legal or tax advice, and NOT reviewed by independent Philippine
  IBP counsel, a PRC CPA, or U.S. tax counsel. Authoritative primary source mappings for each
  `SourceAnchor.citationId` live in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.OpcForeignIncome

open PhComplianceLean

/-- Source anchor: R.A. 11232 (Revised Corporation Code) §116 — statutory exclusions barring
    banks, quasi-banks, preneed, trust, insurance, public and publicly-listed companies,
    non-chartered GOCCs, and natural persons licensed to exercise a profession from forming an
    OPC for the purpose of exercising such profession except as provided under special laws. -/
def ra11232Sec116Anchor : SourceAnchor :=
  { citationId := "CIT-RA-11232-OPC-LIMITS"
    layer := .lawRegulator
    effectiveDate := some "2019-02-23"
    status := .active }

/-- Source anchor: R.A. 11232 (Revised Corporation Code) §130 — a sole shareholder claiming
    limited liability bears the affirmative statutory burden of proving adequate financing and
    strict independence of corporate property from personal property; otherwise the sole
    shareholder is jointly and severally liable for OPC debts and liabilities. -/
def ra11232Sec130Anchor : SourceAnchor :=
  { citationId := "CIT-RA-11232-OPC-LIMITS"
    layer := .lawRegulator
    effectiveDate := some "2019-02-23"
    status := .active }

/-- Source anchor: NIRC (R.A. 8424) §23(A) — a citizen of the Philippines residing therein
    is taxable on all income derived from sources within and without the Philippines
    (worldwide income). Effectivity left `none` (unpinned in this module). -/
def nircSec23AAnchor : SourceAnchor :=
  { citationId := "CIT-NIRC-23A"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: Cross-border foreign-owned single-member U.S. LLC / IRS Form 5472
    (26 U.S.C. §6038A) reporting escalation (Layer `U`, `.unreviewed`) — type-enforced to
    escalate to U.S. and Philippine cross-border tax counsel rather than emit domestic green
    clearance. -/
def irsForm5472EscalationAnchor : SourceAnchor :=
  { citationId := "CIT-IRS-FORM-5472"
    layer := .unresolved
    effectiveDate := none
    status := .unreviewed }

/-- Categorical OPC founder eligibility inputs under R.A. 11232 §116 (zero PII). -/
structure OpcFounderProfile where
  isLicensedProfessional : Bool
  formingForSamePractice : Bool
  allowedBySpecialLaw : Bool
  isRegulatedBankInsuranceTrustPublic : Bool
  deriving DecidableEq, Repr

/-- Tri-state OPC formation eligibility under R.A. 11232 §116.
    `.unknown` fails closed when an asserted special-law exception requires counsel review. -/
inductive OpcEligibility where
  | eligible
  | barredBySec116
  | unknown
  deriving DecidableEq, Repr

/-- Categorical evidentiary prongs for an OPC single shareholder asserting limited liability
    under R.A. 11232 §130 (zero PII). -/
structure LimitedLiabilityClaim where
  shareholderProvesAdequateFinancing : Bool
  propertyStrictlyIndependent : Bool
  deriving DecidableEq, Repr

/-- Party bearing the statutory burden of proof on OPC adequate financing (R.A. 11232 §130). -/
inductive BurdenHolder where
  | opcShareholder
  | thirdPartyCreditor
  deriving DecidableEq, Repr

/-- Bounded individual tax residency categories under NIRC §23 (zero PII). -/
inductive TaxResidency where
  | residentCitizen
  | nonresidentCitizen
  | alien
  | unknown
  deriving DecidableEq, Repr

/-- Statutory income tax scope under NIRC §23, with explicit `.unknown` fail-closed branch. -/
inductive IncomeTaxScope where
  | worldwideIncome
  | philippineSourceOnly
  | unknown
  deriving DecidableEq, Repr

/-- Bounded cross-border foreign entity wrapper classification (zero PII). -/
inductive ForeignEntityStructure where
  | none
  | singleMemberUsLlc
  | otherForeignEntity
  deriving DecidableEq, Repr

/-- Disposition for U.S. IRS Form 5472 / cross-border foreign-entity reporting escalation.
    Never fabricates U.S. filing clearance inside a Philippine statutory compliance model. -/
inductive Form5472Disposition where
  | notApplicable
  | unknownRequiresUsTaxCounsel
  deriving DecidableEq, Repr

/-- Deterministic R.A. 11232 §116 OPC eligibility evaluator:
    1. Banks, quasi-banks, preneed, trust, insurance, public/publicly-listed companies, and
       non-chartered GOCCs are unconditionally barred (`.barredBySec116`).
    2. Licensed professionals forming an OPC for the purpose of exercising that same profession
       are barred (`.barredBySec116`) absent an applicable special law; if a special-law
       exception is claimed, evaluation fails closed to `.unknown` pending counsel review.
    3. Otherwise `.eligible`. -/
def evaluateOpcEligibility (p : OpcFounderProfile) : OpcEligibility :=
  if p.isRegulatedBankInsuranceTrustPublic then
    .barredBySec116
  else if p.isLicensedProfessional && p.formingForSamePractice then
    if p.allowedBySpecialLaw then
      .unknown
    else
      .barredBySec116
  else
    .eligible

/-- Under R.A. 11232 §130, the affirmative statutory burden of showing adequate financing
    always rests on the OPC single shareholder, never on a third-party creditor. -/
def financingProofBurdenHolder (_claim : LimitedLiabilityClaim) : BurdenHolder :=
  .opcShareholder

/-- True iff the OPC single shareholder satisfies BOTH affirmative R.A. 11232 §130 prongs
    to sustain the limited-liability shield: adequate financing AND strict independence of
    corporate property from personal property. -/
def limitedLiabilityShieldSustained (claim : LimitedLiabilityClaim) : Bool :=
  claim.shareholderProvesAdequateFinancing && claim.propertyStrictlyIndependent

/-- True iff failure of either R.A. 11232 §130 prong exposes the sole shareholder to joint
    and several liability for OPC debts and liabilities. -/
def shareholderJointlyAndSeverallyLiable (claim : LimitedLiabilityClaim) : Bool :=
  !limitedLiabilityShieldSustained claim

/-- Default Philippine statutory income tax scope under NIRC §23:
    - `residentCitizen` -> `worldwideIncome` (NIRC §23(A))
    - `nonresidentCitizen` / `alien` -> `philippineSourceOnly` (NIRC §23(B), (D))
    - `unknown` -> `unknown` (Layer U fail-closed). -/
def defaultIncomeTaxScope : TaxResidency → IncomeTaxScope
  | .residentCitizen => .worldwideIncome
  | .nonresidentCitizen => .philippineSourceOnly
  | .alien => .philippineSourceOnly
  | .unknown => .unknown

/-- Incorporating or using a foreign entity wrapper does NOT alter a Philippine resident
    citizen's default statutory worldwide income tax scope under NIRC §23(A). -/
def effectiveIncomeTaxScope (r : TaxResidency) (_foreignEntity : ForeignEntityStructure) :
    IncomeTaxScope :=
  defaultIncomeTaxScope r

/-- Fail-closed Form 5472 / foreign-entity reporting disposition:
    - `none` -> `notApplicable`
    - `singleMemberUsLlc` -> `unknownRequiresUsTaxCounsel`
    - `otherForeignEntity` -> `unknownRequiresUsTaxCounsel` (fails closed pending cross-border
      tax counsel review). -/
def evaluateForm5472Disposition : ForeignEntityStructure → Form5472Disposition
  | .none => .notApplicable
  | .singleMemberUsLlc => .unknownRequiresUsTaxCounsel
  | .otherForeignEntity => .unknownRequiresUsTaxCounsel

/-- True iff the residency and entity configuration may receive domestic-only clearance
    without unresolved residency or cross-border U.S./foreign tax counsel escalation. -/
def canEmitDomesticTaxClearance (r : TaxResidency) (f : ForeignEntityStructure) : Bool :=
  match r, evaluateForm5472Disposition f with
  | .unknown, _ => false
  | _, .unknownRequiresUsTaxCounsel => false
  | _, .notApplicable => true

/-! ### Required Universal Theorems -/

/-- Required Universal Theorem 1 (R.A. 11232 §116 Professional Practice Bar):
    Every licensed professional forming an OPC for the purpose of practicing that same
    profession without an applicable special-law exception is barred (`.barredBySec116`)
    and never `.eligible`. -/
theorem licensedProfessional_samePractice_noSpecialLaw_opcBar
    (p : OpcFounderProfile)
    (hProf : p.isLicensedProfessional = true)
    (hSame : p.formingForSamePractice = true)
    (hNoSpecial : p.allowedBySpecialLaw = false) :
    evaluateOpcEligibility p = .barredBySec116 ∧
    evaluateOpcEligibility p ≠ .eligible := by
  cases p with
  | mk isProf samePrac specialLaw regulated =>
    simp only at hProf hSame hNoSpecial
    subst hProf; subst hSame; subst hNoSpecial
    cases regulated <;> decide

/-- Required Universal Theorem 2 (R.A. 11232 §130 Affirmative Financing Burden):
    For every OPC limited-liability claim, the OPC single shareholder unconditionally bears
    the statutory financing proof burden (never a third-party creditor), and sustaining the
    limited-liability shield requires affirmative proof of both adequate financing and strict
    property independence. -/
theorem opcLimitedLiabilityClaim_shareholderBearsFinancingBurden
    (claim : LimitedLiabilityClaim) :
    financingProofBurdenHolder claim = .opcShareholder ∧
    financingProofBurdenHolder claim ≠ .thirdPartyCreditor ∧
    (limitedLiabilityShieldSustained claim = true →
      claim.shareholderProvesAdequateFinancing = true ∧
      claim.propertyStrictlyIndependent = true) := by
  refine ⟨rfl, by simp [financingProofBurdenHolder], ?_⟩
  intro hShield
  unfold limitedLiabilityShieldSustained at hShield
  exact (Bool.and_eq_true _ _).mp hShield

/-- Required Universal Theorem 3 (NIRC §23(A) Worldwide Income Default):
    For every foreign entity structure, a Philippine resident citizen's default statutory
    income tax scope is `.worldwideIncome` (never `.philippineSourceOnly`). -/
theorem residentCitizen_defaultIncomeScopeWorldwide
    (f : ForeignEntityStructure) :
    defaultIncomeTaxScope .residentCitizen = .worldwideIncome ∧
    effectiveIncomeTaxScope .residentCitizen f = .worldwideIncome ∧
    defaultIncomeTaxScope .residentCitizen ≠ .philippineSourceOnly := by
  cases f <;> decide

/-- Required Universal Theorem 4 (Foreign-Owned Single-Member U.S. LLC Form 5472 Escalation):
    For every tax residency status, a single-member U.S. LLC always evaluates to
    `.unknownRequiresUsTaxCounsel` (never `.notApplicable`) and blocks domestic-only tax
    clearance. -/
theorem usLlc_form5472Disposition_returnsUnknown
    (r : TaxResidency) :
    evaluateForm5472Disposition .singleMemberUsLlc = .unknownRequiresUsTaxCounsel ∧
    evaluateForm5472Disposition .singleMemberUsLlc ≠ .notApplicable ∧
    canEmitDomesticTaxClearance r .singleMemberUsLlc = false := by
  cases r <;> decide

/-! ### Supplementary Universal Invariants -/

/-- Supplementary Universal Theorem 5 (R.A. 11232 §116 Regulated Financial/Public Entity Bar):
    Any regulated bank, quasi-bank, preneed, trust, insurance, public/publicly-listed company,
    or non-chartered GOCC is unconditionally barred from OPC formation. -/
theorem regulatedEntity_always_opcBar
    (p : OpcFounderProfile)
    (hReg : p.isRegulatedBankInsuranceTrustPublic = true) :
    evaluateOpcEligibility p = .barredBySec116 := by
  unfold evaluateOpcEligibility
  simp [hReg]

/-- Supplementary Universal Theorem 6 (R.A. 11232 §130 Joint and Several Liability Trigger):
    Whenever the OPC sole shareholder fails to prove either adequate financing OR strict
    independence of corporate and personal property, the limited-liability shield fails and
    joint and several liability attaches. -/
theorem unprovenFinancingOrCommingledProperty_triggersJointAndSeveralLiability
    (claim : LimitedLiabilityClaim)
    (hFail : claim.shareholderProvesAdequateFinancing = false ∨
      claim.propertyStrictlyIndependent = false) :
    limitedLiabilityShieldSustained claim = false ∧
    shareholderJointlyAndSeverallyLiable claim = true := by
  rcases hFail with hFin | hProp
  · simp [shareholderJointlyAndSeverallyLiable, limitedLiabilityShieldSustained, hFin]
  · simp [shareholderJointlyAndSeverallyLiable, limitedLiabilityShieldSustained, hProp]

/-- Supplementary Universal Theorem 7 (Layer U Fail-Closed Unknown Residency & Other Foreign Entities):
    Unknown tax residency always yields `.unknown` income scope and blocks domestic clearance;
    any `otherForeignEntity` likewise fails closed to `.unknownRequiresUsTaxCounsel`. -/
theorem unknownResidency_and_otherForeignEntity_failClosed
    (r : TaxResidency)
    (f : ForeignEntityStructure) :
    defaultIncomeTaxScope .unknown = .unknown ∧
    canEmitDomesticTaxClearance .unknown f = false ∧
    evaluateForm5472Disposition .otherForeignEntity = .unknownRequiresUsTaxCounsel ∧
    canEmitDomesticTaxClearance r .otherForeignEntity = false := by
  cases r <;> cases f <;> decide

/-! ### Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1 (Licensed Professional Forming OPC for Same Practice Without Special Law):
    Fails OPC eligibility with `.barredBySec116`, whereas asserting a special-law exception
    fails closed to `.unknown` rather than granting green `.eligible`. -/
theorem neg_licensed_professional_same_practice_opc_barred :
    let barredFounder : OpcFounderProfile := {
      isLicensedProfessional := true,
      formingForSamePractice := true,
      allowedBySpecialLaw := false,
      isRegulatedBankInsuranceTrustPublic := false
    }
    let specialLawClaimFounder : OpcFounderProfile := {
      isLicensedProfessional := true,
      formingForSamePractice := true,
      allowedBySpecialLaw := true,
      isRegulatedBankInsuranceTrustPublic := false
    }
    evaluateOpcEligibility barredFounder = .barredBySec116 ∧
    evaluateOpcEligibility specialLawClaimFounder = .unknown := by decide

/-- Negative Check 2 (OPC Shareholder Failing Financing or Independence Proof Loses Shield):
    Even when corporate property is claimed independent, failure to prove adequate financing
    leaves the burden on `.opcShareholder`, breaks the shield, and triggers joint and several
    liability under R.A. 11232 §130. -/
theorem neg_opc_unproven_financing_breaks_limited_liability :
    let defectiveClaim : LimitedLiabilityClaim := {
      shareholderProvesAdequateFinancing := false,
      propertyStrictlyIndependent := true
    }
    financingProofBurdenHolder defectiveClaim = .opcShareholder ∧
    limitedLiabilityShieldSustained defectiveClaim = false ∧
    shareholderJointlyAndSeverallyLiable defectiveClaim = true := by decide

/-- Negative Check 3 (Resident Citizen Using Single-Member U.S. LLC Never Escapes Worldwide Scope
    or Clears Form 5472):
    A Philippine resident citizen wrapping operations in a single-member U.S. LLC remains
    subject to `.worldwideIncome`, escalates to `.unknownRequiresUsTaxCounsel`, and cannot
    emit domestic-only green clearance. -/
theorem neg_resident_citizen_us_llc_escalates_and_keeps_worldwide_scope :
    effectiveIncomeTaxScope .residentCitizen .singleMemberUsLlc = .worldwideIncome ∧
    evaluateForm5472Disposition .singleMemberUsLlc = .unknownRequiresUsTaxCounsel ∧
    canEmitDomesticTaxClearance .residentCitizen .singleMemberUsLlc = false := by decide

end PhComplianceLean.Modules.OpcForeignIncome
