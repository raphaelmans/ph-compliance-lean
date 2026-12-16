import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.MarketplaceWithholding

  Issue #9: Formalize E-Marketplace Creditable Withholding & PHP 500,000 Declaration Gates
  under BIR RR No. 16-2023 and BIR RMC No. 8-2024.

  DISCLAIMER: Tier 2 formal rule proof (internal model consistency only) — NOT official
  Philippine law, NOT legal or tax advice, and NOT reviewed by independent Philippine IBP
  counsel or a PRC CPA. Authoritative primary source mappings for each `SourceAnchor.citationId`
  live in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.MarketplaceWithholding

open PhComplianceLean

/-- Source anchor: BIR Revenue Regulations No. 16-2023 — imposes a 1% creditable withholding
    tax (CWT) on one-half (1/2) of the gross remittances by e-marketplace operators and digital
    financial services providers to sellers/merchants, subject to the PHP 500,000 annual gross
    remittances threshold and independent statutory exemption rules. Effectivity date left
    `none` (issuance/enforcement dates are never substituted for statutory effectivity without
    independent verification). -/
def rr16_2023Anchor : SourceAnchor :=
  { citationId := "CIT-RR-16-2023"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: BIR Revenue Memorandum Circular No. 8-2024 — clarifies the Sworn Declaration
    exemption gate at the PHP 500,000 threshold, withholding triggers upon missing/late
    declarations, and full-remittance withholding when the operator detects threshold crossing
    during the taxable year. -/
def rmc8_2024Anchor : SourceAnchor :=
  { citationId := "CIT-RMC-8-2024"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor for disputed or unresolved Sworn Declaration / exemption facts (Layer `U`) —
    type-enforced to evaluate to `.unknown` / `none` rather than fabricating exemption clearance. -/
def disputedDeclarationUnknownAnchor : SourceAnchor :=
  { citationId := "CIT-RMC-8-2024"
    layer := .unresolved
    effectiveDate := none
    status := .unreviewed }

/-- Statutory annual gross-remittances threshold (PHP 500,000) under RR No. 16-2023 and
    RMC No. 8-2024. Equality (`≤ 500000`) does NOT breach the threshold. -/
def cwtThresholdPhp : Nat := 500000

/-- Numerator for the statutory CWT rate: 1% of one-half of gross remittance (`remit * 1 / 200`). -/
def cwtNum (remit : Nat) : Nat := remit * 1

/-- Denominator for the statutory CWT rate: `200` (corresponding to `1 / 100 * 1 / 2`). -/
def cwtDen : Nat := 200

/-- Equivalent statutory CWT rate expressed in basis points: `50` bps out of `10000` (0.5%). -/
def cwtBasisPoints : Nat := 50

/-- Basis-points denominator (`10000`). -/
def cwtBasisPointsDen : Nat := 10000

/-- Deterministic integer-PHP computation of the RR 16-2023 marketplace creditable withholding
    tax: `(remit * 1) / 200`, equivalent to 1% of one-half of `remit` (50 bps). -/
def computeMarketplaceCwtPhp (remit : Nat) : Nat :=
  cwtNum remit / cwtDen

/-- Status of the seller's BIR-received Sworn Declaration of annual gross remittances under
    RR No. 16-2023 / RMC No. 8-2024. `disputedUnknown` models unresolved documentation or
    verification disputes (Layer `U`). -/
inductive DeclarationStatus where
  | validTimely
  | missing
  | late
  | disputedUnknown
  deriving DecidableEq, Repr

/-- Bounded categorical / numeric input for e-marketplace CWT withholding evaluation
    (status flags and PHP amounts only; zero PII). -/
structure CwtInput where
  priorYearGrossPhp : Nat
  cumulativeGrossPhp : Nat
  currentRemittancePhp : Nat
  declaration : DeclarationStatus
  operatorDetectedCrossing : Bool
  hasIndependentRelief : Bool
  deriving DecidableEq, Repr

/-- Tri-state e-marketplace withholding outcome explicitly separating exemption, full-remittance
    withholding, and unresolved declaration disputes (`.unknown`). -/
inductive CwtDecision where
  | exemptNoWithholding
  | withholdFullRemittance (cwtPhp : Nat)
  | unknown
  deriving DecidableEq, Repr

/-- True iff the PHP 500,000 annual gross-remittances threshold has been breached via prior-year
    remittances strictly exceeding PHP 500,000, current-year cumulative remittances strictly
    exceeding PHP 500,000, or operator-detected crossing during the taxable year.
    Exact equality (`≤ 500000`) with `operatorDetectedCrossing = false` does NOT breach. -/
def breachesCwtThreshold (inp : CwtInput) : Bool :=
  inp.priorYearGrossPhp > cwtThresholdPhp ||
  inp.cumulativeGrossPhp > cwtThresholdPhp ||
  inp.operatorDetectedCrossing

/-- Deterministic evaluator for RR 16-2023 / RMC 8-2024 marketplace creditable withholding:
    - Independent statutory relief (`hasIndependentRelief = true`) yields `.exemptNoWithholding`.
    - Otherwise, any threshold breach (prior year > 500k, cumulative > 500k, or operator-detected
      crossing) triggers `.withholdFullRemittance` on the FULL `currentRemittancePhp` (not merely
      the excess over PHP 500,000), overriding any prior Sworn Declaration.
    - Otherwise (at or below PHP 500,000 with no detected crossing):
      * `validTimely` yields `.exemptNoWithholding`;
      * `missing` or `late` triggers `.withholdFullRemittance` on `currentRemittancePhp`;
      * `disputedUnknown` fails closed to `.unknown` (Layer `U`). -/
def evaluateCwt (inp : CwtInput) : CwtDecision :=
  if inp.hasIndependentRelief then
    .exemptNoWithholding
  else if breachesCwtThreshold inp then
    .withholdFullRemittance (computeMarketplaceCwtPhp inp.currentRemittancePhp)
  else
    match inp.declaration with
    | .validTimely => .exemptNoWithholding
    | .missing | .late =>
      .withholdFullRemittance (computeMarketplaceCwtPhp inp.currentRemittancePhp)
    | .disputedUnknown => .unknown

/-- Explicit `Option Bool` withholding obligation view:
    `some false` when exempt, `some true` when withholding applies, `none` when `.unknown`. -/
def requiresWithholdingOpt (inp : CwtInput) : Option Bool :=
  match evaluateCwt inp with
  | .exemptNoWithholding => some false
  | .withholdFullRemittance _ => some true
  | .unknown => none

/-- Explicit `Option Nat` withholding base (gross remittance subject to the 1%-of-half rate):
    `some 0` when exempt, `some inp.currentRemittancePhp` when withholding applies,
    `none` when `.unknown`. -/
def withholdingBasePhpOpt (inp : CwtInput) : Option Nat :=
  match evaluateCwt inp with
  | .exemptNoWithholding => some 0
  | .withholdFullRemittance _ => some inp.currentRemittancePhp
  | .unknown => none

/-- Explicit `Option Nat` computed CWT amount in PHP:
    `some 0` when exempt, `some cwtPhp` when withholding applies, `none` when `.unknown`. -/
def withholdingAmountPhpOpt (inp : CwtInput) : Option Nat :=
  match evaluateCwt inp with
  | .exemptNoWithholding => some 0
  | .withholdFullRemittance amt => some amt
  | .unknown => none

/-- Fail-closed exemption clearance predicate: returns `true` ONLY when `evaluateCwt` proves
    `.exemptNoWithholding`; both withholding triggers and `.unknown` return `false`. -/
def canClearAsExempt (inp : CwtInput) : Bool :=
  match evaluateCwt inp with
  | .exemptNoWithholding => true
  | .withholdFullRemittance _ | .unknown => false

/-! ### Universal Theorems -/

/-- Universal Theorem 1 (RR 16-2023 Statutory Rate Equivalence):
    For every gross remittance `remit : Nat`, `cwtNum remit / cwtDen` (`remit * 1 / 200`) is
    mathematically equivalent to `(1 / 100) * (1 / 2)` of `remit` and to `50 / 10000` (50 bps)
    both in exact cross-multiplied integer arithmetic and in integer floor division. -/
theorem marketplaceCwt_eqOnePercentOfHalfGrossRemittance (remit : Nat) :
    cwtNum remit * (100 * 2) = remit * 1 * cwtDen ∧
    cwtNum remit * cwtBasisPointsDen = remit * cwtBasisPoints * cwtDen ∧
    computeMarketplaceCwtPhp remit = (remit / 2) / 100 ∧
    computeMarketplaceCwtPhp remit = (remit / 100) / 2 ∧
    computeMarketplaceCwtPhp remit = (remit * cwtBasisPoints) / cwtBasisPointsDen := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · unfold cwtNum cwtDen
    omega
  · unfold cwtNum cwtDen cwtBasisPoints cwtBasisPointsDen
    omega
  · unfold computeMarketplaceCwtPhp cwtNum cwtDen
    rw [Nat.mul_one, Nat.div_div_eq_div_mul]
  · unfold computeMarketplaceCwtPhp cwtNum cwtDen
    rw [Nat.mul_one, Nat.div_div_eq_div_mul]
  · unfold computeMarketplaceCwtPhp cwtNum cwtDen cwtBasisPoints cwtBasisPointsDen
    rw [Nat.mul_one]
    have hDen : (10000 : Nat) = 200 * 50 := by decide
    rw [hDen, Nat.mul_div_mul_right remit 200 (by decide : 0 < 50)]

/-- Universal Theorem 2 (PHP 500,000 Equality & Valid Timely Declaration Gate):
    Whenever prior-year gross remittances and current-year cumulative gross remittances are
    both `≤ 500000` (including exact equality at PHP 500,000), no crossing has been detected
    by the operator, and the seller holds a `validTimely` Sworn Declaration, no threshold
    breach occurs and no marketplace CWT is withheld. -/
theorem validDeclaration_at500000_noThresholdBreach
    (inp : CwtInput)
    (hPrior : inp.priorYearGrossPhp ≤ cwtThresholdPhp)
    (hCum : inp.cumulativeGrossPhp ≤ cwtThresholdPhp)
    (hNoCross : inp.operatorDetectedCrossing = false)
    (hDecl : inp.declaration = .validTimely) :
    breachesCwtThreshold inp = false ∧
    evaluateCwt inp = .exemptNoWithholding ∧
    requiresWithholdingOpt inp = some false ∧
    withholdingAmountPhpOpt inp = some 0 := by
  have hPriorF : (inp.priorYearGrossPhp > cwtThresholdPhp) = false := by
    simp [Nat.not_lt.mpr hPrior]
  have hCumF : (inp.cumulativeGrossPhp > cwtThresholdPhp) = false := by
    simp [Nat.not_lt.mpr hCum]
  have hBreach : breachesCwtThreshold inp = false := by
    unfold breachesCwtThreshold
    simp [hPriorF, hCumF, hNoCross]
  have hEval : evaluateCwt inp = .exemptNoWithholding := by
    unfold evaluateCwt
    cases hRel : inp.hasIndependentRelief
    · simp [hBreach, hDecl]
    · simp
  refine ⟨hBreach, hEval, ?_, ?_⟩
  · unfold requiresWithholdingOpt
    simp [hEval]
  · unfold withholdingAmountPhpOpt
    simp [hEval]

/-- Universal Theorem 3 (Missing or Late Sworn Declaration Triggers Withholding):
    Absent independent statutory relief (`hasIndependentRelief = false`), a `missing` or
    `late` Sworn Declaration ALWAYS triggers creditable withholding on the full
    `currentRemittancePhp` — even when gross remittances are at or below PHP 500,000. -/
theorem missingOrLateDeclaration_triggersWithholding
    (inp : CwtInput)
    (hDecl : inp.declaration = .missing ∨ inp.declaration = .late)
    (hNoRelief : inp.hasIndependentRelief = false) :
    evaluateCwt inp = .withholdFullRemittance (computeMarketplaceCwtPhp inp.currentRemittancePhp) ∧
    requiresWithholdingOpt inp = some true ∧
    canClearAsExempt inp = false := by
  have hEval :
      evaluateCwt inp = .withholdFullRemittance (computeMarketplaceCwtPhp inp.currentRemittancePhp) := by
    unfold evaluateCwt
    simp only [hNoRelief, Bool.false_eq_true, ↓reduceIte]
    cases hB : breachesCwtThreshold inp
    · rcases hDecl with hDecl | hDecl <;> simp [hDecl]
    · simp
  refine ⟨hEval, ?_, ?_⟩
  · unfold requiresWithholdingOpt
    simp [hEval]
  · unfold canClearAsExempt
    simp [hEval]

/-- Universal Theorem 4 (Operator-Detected Crossing Withholds on Full Crossing & Subsequent
    Remittances):
    Whenever the e-marketplace operator detects a PHP 500,000 threshold crossing
    (`operatorDetectedCrossing = true`) and the seller has no independent statutory relief
    (`hasIndependentRelief = false`), withholding applies to the FULL crossing remittance
    `inp.currentRemittancePhp` (not merely the excess over PHP 500,000) AND to every
    subsequent remittance `laterRemittancePhp`, regardless of any prior Sworn Declaration. -/
theorem operatorDetectedCrossing_withholdsOnCrossingAndLaterRemittances
    (inp : CwtInput)
    (laterRemittancePhp : Nat)
    (hCross : inp.operatorDetectedCrossing = true)
    (hNoRelief : inp.hasIndependentRelief = false) :
    let laterInp : CwtInput :=
      { inp with
        cumulativeGrossPhp := inp.cumulativeGrossPhp + laterRemittancePhp
        currentRemittancePhp := laterRemittancePhp
        operatorDetectedCrossing := true }
    breachesCwtThreshold inp = true ∧
    evaluateCwt inp = .withholdFullRemittance (computeMarketplaceCwtPhp inp.currentRemittancePhp) ∧
    withholdingBasePhpOpt inp = some inp.currentRemittancePhp ∧
    breachesCwtThreshold laterInp = true ∧
    evaluateCwt laterInp = .withholdFullRemittance (computeMarketplaceCwtPhp laterRemittancePhp) ∧
    withholdingBasePhpOpt laterInp = some laterRemittancePhp := by
  intro laterInp
  have hBreach1 : breachesCwtThreshold inp = true := by
    unfold breachesCwtThreshold
    simp [hCross]
  have hEval1 :
      evaluateCwt inp = .withholdFullRemittance (computeMarketplaceCwtPhp inp.currentRemittancePhp) := by
    unfold evaluateCwt
    simp [hNoRelief, hBreach1]
  have hBreach2 : breachesCwtThreshold laterInp = true := by
    unfold breachesCwtThreshold
    simp [laterInp]
  have hEval2 :
      evaluateCwt laterInp = .withholdFullRemittance (computeMarketplaceCwtPhp laterRemittancePhp) := by
    unfold evaluateCwt
    rw [hBreach2]
    simp [laterInp, hNoRelief]
  refine ⟨hBreach1, hEval1, ?_, hBreach2, hEval2, ?_⟩
  · unfold withholdingBasePhpOpt
    simp [hEval1]
  · unfold withholdingBasePhpOpt
    simp [hEval2, laterInp]

/-- Universal Theorem 5 (Full Crossing Remittance Strictly Exceeds Excess Over PHP 500,000):
    For any seller starting strictly below PHP 500,000 (`priorCum < 500000`) whose crossing
    remittance `remit` pushes cumulative gross above PHP 500,000 (`priorCum + remit > 500000`),
    the full crossing remittance base `remit` is strictly greater than the excess
    `(priorCum + remit) - 500000`, confirming full-remittance withholding is strictly broader
    than excess-only withholding. -/
theorem crossingRemittance_fullBaseStrictlyExceedsExcessOver500k
    (priorCum remit : Nat)
    (hBefore : priorCum < cwtThresholdPhp)
    (hAfter : priorCum + remit > cwtThresholdPhp) :
    (priorCum + remit) - cwtThresholdPhp < remit := by
  unfold cwtThresholdPhp at *
  omega

/-- Universal Theorem 6 (Layer U Fail-Closed Disputed Declaration):
    When a seller is at or below the PHP 500,000 threshold without independent relief and
    their Sworn Declaration status is `disputedUnknown`, the evaluator returns `.unknown` /
    `none` and fail-closed `canClearAsExempt = false` — never fabricating green exemption. -/
theorem disputedDeclaration_atOrBelowThreshold_returnsUnknown
    (inp : CwtInput)
    (hNoRelief : inp.hasIndependentRelief = false)
    (hNoBreach : breachesCwtThreshold inp = false)
    (hDisp : inp.declaration = .disputedUnknown) :
    evaluateCwt inp = .unknown ∧
    requiresWithholdingOpt inp = none ∧
    withholdingAmountPhpOpt inp = none ∧
    canClearAsExempt inp = false := by
  have hEval : evaluateCwt inp = .unknown := by
    unfold evaluateCwt
    simp [hNoRelief, hNoBreach, hDisp]
  refine ⟨hEval, ?_, ?_, ?_⟩
  · unfold requiresWithholdingOpt
    simp [hEval]
  · unfold withholdingAmountPhpOpt
    simp [hEval]
  · unfold canClearAsExempt
    simp [hEval]

/-! ### Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1 (Missing Declaration Below PHP 500,000 Triggers Withholding):
    A seller well below PHP 500,000 with a `missing` Sworn Declaration and no independent
    relief fails exemption clearance and is withheld PHP 100 on a PHP 20,000 remittance
    (1% of half of PHP 20,000 = PHP 100). -/
theorem neg_missing_declaration_below_500k_triggers_withholding :
    let inp : CwtInput := {
      priorYearGrossPhp := 120000,
      cumulativeGrossPhp := 80000,
      currentRemittancePhp := 20000,
      declaration := .missing,
      operatorDetectedCrossing := false,
      hasIndependentRelief := false
    }
    breachesCwtThreshold inp = false ∧
    evaluateCwt inp = .withholdFullRemittance 100 ∧
    requiresWithholdingOpt inp = some true ∧
    canClearAsExempt inp = false := by decide

/-- Negative Check 2 (Disputed Declaration at Exact PHP 500,000 Never Fabricates Exemption):
    A seller at exact PHP 500,000 with a `disputedUnknown` Sworn Declaration and no
    independent relief fails closed to `.unknown` / `none` and `canClearAsExempt = false`. -/
theorem neg_disputed_declaration_at_500k_fails_green_clearance :
    let inp : CwtInput := {
      priorYearGrossPhp := 500000,
      cumulativeGrossPhp := 500000,
      currentRemittancePhp := 40000,
      declaration := .disputedUnknown,
      operatorDetectedCrossing := false,
      hasIndependentRelief := false
    }
    breachesCwtThreshold inp = false ∧
    evaluateCwt inp = .unknown ∧
    requiresWithholdingOpt inp = none ∧
    withholdingAmountPhpOpt inp = none ∧
    canClearAsExempt inp = false := by decide

/-- Negative Check 3 (Crossing Remittance Withholds on Full Amount, Not Excess Only):
    A seller with a prior `validTimely` Sworn Declaration whose PHP 100,000 remittance crosses
    PHP 500,000 (PHP 450,000 -> PHP 550,000, excess = PHP 50,000) is withheld PHP 500 (1% of
    half of the full PHP 100,000), strictly distinct from excess-only withholding (PHP 250),
    and cannot clear as exempt. -/
theorem neg_crossing_remittance_withholds_full_not_excess_only :
    let inp : CwtInput := {
      priorYearGrossPhp := 300000,
      cumulativeGrossPhp := 550000,
      currentRemittancePhp := 100000,
      declaration := .validTimely,
      operatorDetectedCrossing := true,
      hasIndependentRelief := false
    }
    breachesCwtThreshold inp = true ∧
    evaluateCwt inp = .withholdFullRemittance 500 ∧
    withholdingBasePhpOpt inp = some 100000 ∧
    computeMarketplaceCwtPhp 100000 ≠ computeMarketplaceCwtPhp 50000 ∧
    canClearAsExempt inp = false := by decide

end PhComplianceLean.Modules.MarketplaceWithholding
