import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.DigitalServicesVat

  Issue #8: Model Digital-Services VAT & Remittance Allocation (R.A. 12023,
  BIR RR No. 3-2025, and BIR RMC No. 47-2025).

  DISCLAIMER: Tier 2 formal rule proof (internal model consistency only) — NOT official
  Philippine law, NOT legal or tax advice, and NOT reviewed by independent Philippine IBP
  counsel or a PRC CPA. Authoritative primary source mappings for each `SourceAnchor.citationId`
  live in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.DigitalServicesVat

open PhComplianceLean

/-- Source anchor: R.A. 12023 (VAT on Digital Services Act, amending NIRC §§105, 108,
    inserting §§108-A and 108-B) — imposes 12% VAT on digital services consumed in the
    Philippines, including services supplied by nonresident digital service providers.
    Effective date left `none` pending independent counsel/CPA reconciliation of statutory
    effectivity vs. collection rollout dates. -/
def ra12023Anchor : SourceAnchor :=
  { citationId := "CIT-RA-12023"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: BIR Revenue Regulations No. 3-2025 — implementing rules for R.A. 12023
    allocating remittance responsibility between resident VAT DSPs, nonresident DSPs (B2C),
    and Philippine business buyers under the reverse-charge mechanism (within 10 days after
    the end of the month). -/
def rr3_2025Anchor : SourceAnchor :=
  { citationId := "CIT-RR-3-2025"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: BIR Revenue Memorandum Circular No. 47-2025 — clarifies operational
    mechanics under RR No. 3-2025, including that both VAT-registered and non-VAT-registered
    Philippine business buyers reverse-charge and remit VAT on nonresident digital services
    within 10 days after month-end. Marked `.unreviewed` pending independent CPA/counsel review. -/
def rmc47_2025Anchor : SourceAnchor :=
  { citationId := "CIT-RMC-47-2025"
    layer := .lawRegulator
    effectiveDate := none
    status := .unreviewed }

/-- Source anchor for disputed consumption location or unresolved buyer capacity (Layer `U`) —
    type-enforced to fail closed to `.unknown` rather than fabricating remittance certainty. -/
def disputedDigitalLocationUnknownAnchor : SourceAnchor :=
  { citationId := "CIT-RR-3-2025"
    layer := .unresolved
    effectiveDate := none
    status := .unreviewed }

/-- Digital Service Provider (DSP) tax-residency classification under R.A. 12023. -/
inductive DspResidency where
  | residentVat
  | nonresident
  deriving DecidableEq, Repr

/-- Philippine buyer capacity classification for digital services consumption (categorical only;
    zero PII or TIN strings). `disputedUnknown` captures unresolved buyer business status or
    conflicting residency/consumption indicators (Layer `U`). -/
inductive BuyerCapacity where
  | phConsumerB2c
  | phBusinessVatB2b
  | phBusinessNonVatB2b
  | disputedUnknown
  deriving DecidableEq, Repr

/-- Remittance allocation outcome for 12% digital-services VAT under R.A. 12023,
    RR No. 3-2025, and RMC No. 47-2025. Always fails closed to `.unknown` when location
    of consumption or buyer capacity is disputed. -/
inductive VatRemittanceOutcome where
  | ordinaryResidentVat
  | nonresidentProviderRemits
  | phBuyerReverseChargeWithin10Days
  | unknown
  deriving DecidableEq, Repr

/-- Categorical / numeric transaction descriptor for digital-services VAT evaluation
    (zero PII, zero customer identifiers). -/
structure DigitalServiceTransaction where
  residency : DspResidency
  buyer : BuyerCapacity
  disputedLocation : Bool
  taxableBaseCentavos : Nat
  deriving DecidableEq, Repr

/-- Combined deterministic evaluation result for a digital-services transaction. -/
structure DigitalVatEvaluation where
  outcome : VatRemittanceOutcome
  vatCentavos : Nat
  buyerReverseChargeDueDaysAfterMonthEnd : Option Nat
  deriving DecidableEq, Repr

/-- Statutory standard Philippine VAT rate numerator (12%) under NIRC §108 / R.A. 12023. -/
def standardDigitalVatRatePct : Nat := 12

/-- Exact denominator (100) for standard 12% VAT ratio arithmetic. -/
def standardDigitalVatDen : Nat := 100

/-- Exact integer numerator of 12% digital-services VAT (`baseCentavos * 12` over `100`). -/
def standardDigitalVatNum (baseCentavos : Nat) : Nat :=
  baseCentavos * standardDigitalVatRatePct

/-- Standard 12% digital-services VAT in centavos using exact integer division. -/
def computeDigitalVatCentavos (baseCentavos : Nat) : Nat :=
  (baseCentavos * 12) / 100

/-- Statutory reverse-charge remittance deadline in calendar days after the end of the month
    for Philippine business buyers (BIR Form 1600-VT, RR No. 3-2025 / RMC No. 47-2025). -/
def reverseChargeRemittanceDaysAfterMonthEnd : Nat := 10

/-- Returns `some 10` when the Philippine business buyer must reverse-charge and remit
    within 10 days after month-end; `none` otherwise. -/
def buyerReverseChargeDeadlineDays : VatRemittanceOutcome → Option Nat
  | .phBuyerReverseChargeWithin10Days => some reverseChargeRemittanceDaysAfterMonthEnd
  | .ordinaryResidentVat => none
  | .nonresidentProviderRemits => none
  | .unknown => none

/-- Deterministic remittance-allocation evaluator under R.A. 12023, RR No. 3-2025, and
    RMC No. 47-2025:
    - Any disputed consumption location (`disputedLocation = true`) or unresolved buyer
      capacity (`buyer = .disputedUnknown`) fails closed to `.unknown`.
    - Resident VAT DSPs with resolved location and buyer capacity use `.ordinaryResidentVat`.
    - Nonresident DSPs supplying PH B2C consumers remit VAT directly (`.nonresidentProviderRemits`).
    - Nonresident DSPs supplying PH B2B buyers — BOTH VAT-registered (`phBusinessVatB2b`) and
      non-VAT-registered (`phBusinessNonVatB2b`) — trigger buyer reverse-charge remittance
      within 10 days after month-end (`.phBuyerReverseChargeWithin10Days`). -/
def allocateDigitalVatRemittance
    (res : DspResidency)
    (buyer : BuyerCapacity)
    (disputedLocation : Bool) : VatRemittanceOutcome :=
  if disputedLocation then
    .unknown
  else
    match buyer with
    | .disputedUnknown => .unknown
    | .phConsumerB2c =>
      match res with
      | .residentVat => .ordinaryResidentVat
      | .nonresident => .nonresidentProviderRemits
    | .phBusinessVatB2b | .phBusinessNonVatB2b =>
      match res with
      | .residentVat => .ordinaryResidentVat
      | .nonresident => .phBuyerReverseChargeWithin10Days

/-- Full transaction evaluator combining remittance allocation, 12% VAT computation,
    and buyer reverse-charge deadline metadata. -/
def evaluateDigitalVat (tx : DigitalServiceTransaction) : DigitalVatEvaluation :=
  let outcome := allocateDigitalVatRemittance tx.residency tx.buyer tx.disputedLocation
  { outcome := outcome
    vatCentavos := computeDigitalVatCentavos tx.taxableBaseCentavos
    buyerReverseChargeDueDaysAfterMonthEnd := buyerReverseChargeDeadlineDays outcome }

/-- True iff the remittance allocation failed closed to `.unknown`. -/
def isUnknownOutcome : VatRemittanceOutcome → Bool
  | .unknown => true
  | _ => false

/-- Maps each remittance allocation outcome to its governing `SourceAnchor`. -/
def outcomeSourceAnchor : VatRemittanceOutcome → SourceAnchor
  | .ordinaryResidentVat => ra12023Anchor
  | .nonresidentProviderRemits => rr3_2025Anchor
  | .phBuyerReverseChargeWithin10Days => rmc47_2025Anchor
  | .unknown => disputedDigitalLocationUnknownAnchor

/-! ### Universal Theorems -/

/-- Universal Theorem 1 (Standard 12% Digital-Services VAT Ratio & Exact Arithmetic):
    For every taxable base `baseCentavos : Nat`, the digital-services VAT equals exactly
    `baseCentavos * 12 / 100` (exact ratio `(baseCentavos * 12) / 100`), and for every
    whole-peso base `basePesos * 100` centavos, `computeDigitalVatCentavos` equals
    exact `basePesos * 12` centavos with zero rounding remainder. -/
theorem standardDigitalVat_eqTwelvePercentOfTaxableBase
    (baseCentavos : Nat) :
    standardDigitalVatNum baseCentavos = baseCentavos * 12 ∧
    standardDigitalVatDen = 100 ∧
    computeDigitalVatCentavos baseCentavos = (baseCentavos * 12) / 100 ∧
    computeDigitalVatCentavos (baseCentavos * 100) = baseCentavos * 12 := by
  refine ⟨rfl, rfl, rfl, ?_⟩
  unfold computeDigitalVatCentavos
  have hComm : baseCentavos * 100 * 12 = (baseCentavos * 12) * 100 := by
    rw [Nat.mul_assoc, Nat.mul_comm 100 12, ← Nat.mul_assoc]
  rw [hComm]
  exact Nat.mul_div_cancel (baseCentavos * 12) (by decide : 0 < 100)

/-- Universal Theorem 2 (Resident VAT DSP Uses Ordinary VAT Regime):
    Whenever consumption location is undisputed (`disputedLocation = false`) and buyer
    capacity is resolved (`buyer ≠ .disputedUnknown`), a resident VAT-registered DSP
    always falls under `.ordinaryResidentVat` — regardless of whether the buyer is B2C,
    VAT-registered B2B, or non-VAT-registered B2B. -/
theorem residentVatDsp_usesOrdinaryVatRegime
    (buyer : BuyerCapacity)
    (hResolved : buyer ≠ .disputedUnknown) :
    allocateDigitalVatRemittance .residentVat buyer false = .ordinaryResidentVat ∧
    buyerReverseChargeDeadlineDays (allocateDigitalVatRemittance .residentVat buyer false) = none := by
  cases buyer with
  | phConsumerB2c => decide
  | phBusinessVatB2b => decide
  | phBusinessNonVatB2b => decide
  | disputedUnknown => exact absurd rfl hResolved

/-- Universal Theorem 3 (Nonresident DSP — PH B2C Consumer Remittance):
    For every digital-services transaction where a nonresident DSP supplies a resolved
    Philippine B2C consumer with undisputed PH consumption location, the nonresident
    provider is allocated remittance responsibility (`.nonresidentProviderRemits`),
    with no buyer reverse-charge deadline and 12% VAT computed on the taxable base. -/
theorem nonresidentDsp_phB2c_providerRemits
    (tx : DigitalServiceTransaction)
    (hRes : tx.residency = .nonresident)
    (hBuyer : tx.buyer = .phConsumerB2c)
    (hLoc : tx.disputedLocation = false) :
    allocateDigitalVatRemittance tx.residency tx.buyer tx.disputedLocation =
      .nonresidentProviderRemits ∧
    evaluateDigitalVat tx =
      { outcome := .nonresidentProviderRemits
        vatCentavos := computeDigitalVatCentavos tx.taxableBaseCentavos
        buyerReverseChargeDueDaysAfterMonthEnd := none } := by
  simp [evaluateDigitalVat, hRes, hBuyer, hLoc, allocateDigitalVatRemittance,
    buyerReverseChargeDeadlineDays]

/-- Universal Theorem 4 (Nonresident DSP — PH B2B Reverse Charge Within 10 Days After Month-End):
    For BOTH VAT-registered (`phBusinessVatB2b`) and non-VAT-registered (`phBusinessNonVatB2b`)
    Philippine business buyers purchasing from a nonresident DSP with undisputed PH consumption
    location, VAT remittance allocates to `.phBuyerReverseChargeWithin10Days` with a statutory
    10-day post-month-end filing/remittance deadline (RR No. 3-2025 / RMC No. 47-2025). -/
theorem nonresidentDsp_phB2b_buyerRemitsWithinTenDaysAfterMonthEnd
    (buyer : BuyerCapacity)
    (hB2b : buyer = .phBusinessVatB2b ∨ buyer = .phBusinessNonVatB2b) :
    allocateDigitalVatRemittance .nonresident buyer false = .phBuyerReverseChargeWithin10Days ∧
    buyerReverseChargeDeadlineDays (allocateDigitalVatRemittance .nonresident buyer false) =
      some 10 := by
  rcases hB2b with rfl | rfl <;> decide

/-- Universal Theorem 5 (Disputed Consumption Location or Unresolved Buyer Capacity Fails Closed):
    For every DSP residency and every buyer capacity, if `disputedLocation = true` OR
    `buyer = .disputedUnknown`, remittance allocation always returns `.unknown` (Layer `U`),
    never fabricating resident VAT, nonresident remittance, or buyer reverse-charge certainty. -/
theorem disputedDigitalLocation_returnsUnknown
    (res : DspResidency)
    (buyer : BuyerCapacity)
    (disputedLocation : Bool)
    (hDisputed : disputedLocation = true ∨ buyer = .disputedUnknown) :
    allocateDigitalVatRemittance res buyer disputedLocation = .unknown ∧
    isUnknownOutcome (allocateDigitalVatRemittance res buyer disputedLocation) = true ∧
    (outcomeSourceAnchor (allocateDigitalVatRemittance res buyer disputedLocation)).layer =
      .unresolved := by
  rcases hDisputed with rfl | rfl
  · cases res <;> cases buyer <;> decide
  · cases res <;> cases disputedLocation <;> decide

/-! ### Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1 (Disputed Location Never Fabricates Ordinary VAT or Provider Remittance):
    Even when a resident VAT DSP bills a PH B2C consumer or a nonresident DSP bills a PH
    VAT-registered business, a disputed consumption location forces `.unknown` and Layer `U`. -/
theorem neg_disputedLocation_failsClosed_check :
    let outResident := allocateDigitalVatRemittance .residentVat .phConsumerB2c true
    let outNonres := allocateDigitalVatRemittance .nonresident .phBusinessVatB2b true
    outResident = .unknown ∧
    outResident ≠ .ordinaryResidentVat ∧
    outNonres = .unknown ∧
    outNonres ≠ .phBuyerReverseChargeWithin10Days ∧
    buyerReverseChargeDeadlineDays outNonres = none ∧
    (outcomeSourceAnchor outResident).layer = .unresolved := by decide

/-- Negative Check 2 (Non-VAT PH Business Buyer Still Triggers 10-Day Reverse Charge):
    Under RR No. 3-2025 / RMC No. 47-2025, a non-VAT-registered PH business buyer purchasing
    from a nonresident DSP is NOT treated as B2C provider-remittance; it must reverse-charge
    and remit within 10 days after month-end. On a PHP 10,000.00 base (`1000000` centavos),
    12% digital VAT is exactly PHP 1,200.00 (`120000` centavos). -/
theorem neg_nonVatPhBusinessBuyer_notB2cProviderRemit_check :
    let tx : DigitalServiceTransaction := {
      residency := .nonresident,
      buyer := .phBusinessNonVatB2b,
      disputedLocation := false,
      taxableBaseCentavos := 1000000
    }
    let eval := evaluateDigitalVat tx
    eval.outcome = .phBuyerReverseChargeWithin10Days ∧
    eval.outcome ≠ .nonresidentProviderRemits ∧
    eval.outcome ≠ .ordinaryResidentVat ∧
    eval.vatCentavos = 120000 ∧
    eval.buyerReverseChargeDueDaysAfterMonthEnd = some 10 := by decide

/-- Negative Check 3 (Unresolved Buyer Capacity Fails Closed Even With Undisputed Location):
    When buyer capacity is `.disputedUnknown` and location is undisputed, neither a resident
    nor a nonresident DSP receives a definitive remittance allocation — both return `.unknown`. -/
theorem neg_disputedBuyerCapacity_failsClosed_check :
    let txNonres : DigitalServiceTransaction := {
      residency := .nonresident,
      buyer := .disputedUnknown,
      disputedLocation := false,
      taxableBaseCentavos := 100000
    }
    let outResident := allocateDigitalVatRemittance .residentVat .disputedUnknown false
    let evalNonres := evaluateDigitalVat txNonres
    outResident = .unknown ∧
    evalNonres.outcome = .unknown ∧
    evalNonres.outcome ≠ .nonresidentProviderRemits ∧
    evalNonres.outcome ≠ .phBuyerReverseChargeWithin10Days ∧
    evalNonres.vatCentavos = 12000 ∧
    evalNonres.buyerReverseChargeDueDaysAfterMonthEnd = none := by decide

end PhComplianceLean.Modules.DigitalServicesVat
