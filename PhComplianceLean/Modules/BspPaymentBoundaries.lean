import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.BspPaymentBoundaries

  Issue #16: Formalize BSP Payment System Boundaries: Direct Billing vs. OPS, MAL &
  Closed-Loop EMI (R.A. 11127, BSP Circular Nos. 1049, 1166, and 1198).

  Encodes:
  - Bounded payment architecture taxonomy (`PaymentArchitecture`) and deterministic BSP
    regulatory trigger classification (`BspTriggerResult`, `evaluateBspBoundary`).
  - Separation of direct merchant billing without third-party custody and strictly
    single-issuer closed-loop stored value (BSP Circular No. 1166 §702 carve-out) from:
    (a) escrow / fund pooling / collect-and-remit merchant acquisition (R.A. 11127 §§4(l),
        10; BSP Circular No. 1049 App. 1(c); BSP Circular No. 1198 §§1(d), 503.4, 503.6–503.7),
    (b) open-loop stored-value wallets accepted by third-party merchants (BSP Circular No.
        1166 §702 & §2 EMI-NBFI authorization), and
    (c) borderline non-custodial payment facilitation / POS payment-info routing / split-
        settlement orchestration (BSP Circular No. 1198 §503.5 non-acquiring MPAA &
        Circular No. 1049 App. 1(b)), which type-enforces fail-closed Layer `U` escalation
        to `.unknownEscalateBspCounsel` so lack of custody never fabricates automatic
        BSP exemption.

  DISCLAIMER: Tier 2 formal rule proof (internal model consistency only) — NOT official
  Philippine law, NOT legal or regulatory advice, and NOT reviewed by independent Philippine
  IBP counsel or a BSP fintech specialist. Authoritative primary source mappings for each
  `SourceAnchor.citationId` live exclusively in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.BspPaymentBoundaries

open PhComplianceLean

/-- Source anchor: National Payment Systems Act (R.A. 11127 §§4(l), 4(p), 4(r)–(s), 10,
    19–20) — statutory definitions of Payment System and Operator of a Payment System (OPS)
    and mandatory BSP OPS registration. Effective date left `none` pending verification of
    publication effectivity. -/
def ra11127OpsAnchor : SourceAnchor :=
  { citationId := "CIT-RA-11127"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: BSP Circular No. 1049, Series of 2019 (MORPS Part I, §101 & Appendix 1) —
    Rules and Regulations on the Registration of Operators of Payment Systems (OPS),
    covering platforms that collect funds on behalf of sellers/service providers or operate
    payment-instrument acceptance networks. Effective date left `none` pending verification
    of publication effectivity. -/
def bspCir1049OpsAnchor : SourceAnchor :=
  { citationId := "CIT-BSP-1049"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: BSP Circular No. 1166, Series of 2023 (§702 & §2) — Amendments to the
    Regulations on Electronic Money (E-money) and Operations of Electronic Money Issuers
    (EMI-NBFI), establishing the open-loop EMI licensing boundary vs. the strictly
    single-issuer closed-loop electronic wallet carve-out. Effective date left `none` pending
    verification of publication effectivity. -/
def bspCir1166EmiAnchor : SourceAnchor :=
  { citationId := "CIT-BSP-1166"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: BSP Circular No. 1198, Series of 2024 (MORPS Part Five, §§1(c)–(d),
    503.2, 503.4–503.7) — Regulatory Framework for Merchant Payment Acceptance Activities
    (MPAA) and prior Merchant Acquisition License (MAL) requirements for accepting and
    processing payment transactions resulting in transfer of funds to merchants. Effective
    date left `none` pending verification of publication effectivity. -/
def bspCir1198MalAnchor : SourceAnchor :=
  { citationId := "CIT-BSP-1198"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: Layer `U` (`.unresolved`, `.unreviewed`) escalation hook for borderline
    non-custodial payment facilitation, POS payment-info routing, and sub-merchant split-
    settlement API integrations under BSP Circular No. 1198 §503.5 (non-acquiring MPAA) and
    BSP Circular No. 1049 Appendix 1(b). Absence of fund custody NEVER grants automatic BSP
    exemption without independent counsel / BSP PSOD classification. -/
def bspBorderlineFacilitationUnknownAnchor : SourceAnchor :=
  { citationId := "CIT-BSP-1198"
    layer := .unresolved
    effectiveDate := none
    status := .unreviewed }

/-- Statutory regulatory thresholds encoded for operational boundary modeling (pending
    independent IBP counsel / BSP specialist verification):
    - BSP Circular No. 1198 §503.6: OPS-MAL Category A (₱5M) & Category B (₱10M) minimum
      paid-in capital.
    - BSP Circular No. 1198 §503.7.b: maximum 2-business-day merchant settlement window.
    - BSP Circular No. 1166 §2(d): Small-scale (₱100M) & Large-scale (₱200M) EMI-NBFI
      minimum capitalization. -/
def malCategoryAMinCapitalPhp : Nat := 5000000
def malCategoryBMinCapitalPhp : Nat := 10000000
def malMaxSettlementBusinessDays : Nat := 2
def emiSmallScaleMinCapitalPhp : Nat := 100000000
def emiLargeScaleMinCapitalPhp : Nat := 200000000

/-- Bounded Philippine payment architecture classifications (Zero-SPI categorical tags):
    - `directBillingNoCustody`: direct merchant billing for own goods/services via a
      BSP-licensed payment gateway, with zero custody or pooling of third-party funds and
      zero third-party payment-info switching.
    - `escrowOrCollectAndRemit`: collecting buyer funds into the platform's own account
      (escrow, pooling, or collect-and-remit) and settling/remitting to third-party
      merchants or service providers.
    - `openLoopStoredValue`: pre-funded stored-value wallet accepted as payment by
      third-party merchants/entities beyond the issuer and its subsidiaries/affiliates.
    - `closedLoopStoredValue`: strictly single-issuer prepaid credits redeemable solely for
      the issuer's (and its subsidiaries'/affiliates') own goods/services, non-withdrawable
      and non-transferable to third parties (BSP Circular No. 1166 §702 carve-out).
    - `borderlineFacilitationUnknown`: non-custodial payment facilitation, POS payment-info
      routing/switching, or marketplace split-settlement API orchestration requiring counsel
      or BSP PSOD classification under BSP Circular No. 1198 §503.5 / Circular No. 1049. -/
inductive PaymentArchitecture where
  | directBillingNoCustody
  | escrowOrCollectAndRemit
  | openLoopStoredValue
  | closedLoopStoredValue
  | borderlineFacilitationUnknown
  deriving DecidableEq, Repr

def PaymentArchitecture.code : PaymentArchitecture → String
  | .directBillingNoCustody => "direct_billing_no_custody"
  | .escrowOrCollectAndRemit => "escrow_or_collect_and_remit"
  | .openLoopStoredValue => "open_loop_stored_value"
  | .closedLoopStoredValue => "closed_loop_stored_value"
  | .borderlineFacilitationUnknown => "borderline_facilitation_unknown"

/-- Source-anchor mapping pinning each `PaymentArchitecture` to its governing statutory
    circular or Layer `U` fail-closed escalation hook. -/
def PaymentArchitecture.sourceAnchor : PaymentArchitecture → SourceAnchor
  | .directBillingNoCustody => ra11127OpsAnchor
  | .escrowOrCollectAndRemit => bspCir1198MalAnchor
  | .openLoopStoredValue => bspCir1166EmiAnchor
  | .closedLoopStoredValue => bspCir1166EmiAnchor
  | .borderlineFacilitationUnknown => bspBorderlineFacilitationUnknownAnchor

/-- Deterministic BSP payment boundary evaluation outcome.
    - `noMalOrEmiTrigger`: within the modeled non-MAL / non-EMI safe boundary (subject to
      separate BIR/DTI/DPA obligations and counsel review of actual integration).
    - `escalateBspMal`: triggers OPS + Merchant Acquisition License (MAL) escalation under
      R.A. 11127, BSP Circular No. 1049, and BSP Circular No. 1198.
    - `escalateBspEmi`: triggers Electronic Money Issuer (EMI-NBFI) Certificate of
      Authority escalation under BSP Circular No. 1166.
    - `unknownEscalateBspCounsel`: fail-closed Layer `U` outcome requiring independent
      counsel / BSP PSOD classification (e.g., non-acquiring MPAA under Circular 1198 §503.5). -/
inductive BspTriggerResult where
  | noMalOrEmiTrigger
  | escalateBspMal
  | escalateBspEmi
  | unknownEscalateBspCounsel
  deriving DecidableEq, Repr

def BspTriggerResult.code : BspTriggerResult → String
  | .noMalOrEmiTrigger => "no_mal_or_emi_trigger"
  | .escalateBspMal => "escalate_bsp_mal"
  | .escalateBspEmi => "escalate_bsp_emi"
  | .unknownEscalateBspCounsel => "unknown_escalate_bsp_counsel"

/-- True iff the BSP boundary evaluation returned the fail-closed Layer `U` unknown variant. -/
def BspTriggerResult.isUnknown : BspTriggerResult → Bool
  | .unknownEscalateBspCounsel => true
  | _ => false

/-- True iff the result requires BSP licensing, registration, or counsel escalation. -/
def BspTriggerResult.requiresBspEscalation : BspTriggerResult → Bool
  | .noMalOrEmiTrigger => false
  | .escalateBspMal => true
  | .escalateBspEmi => true
  | .unknownEscalateBspCounsel => true

/-- Early-stage launch gate without a BSP MAL, EMI, or formal BSP counsel clearance:
    fails closed (`false`) for MAL triggers, EMI triggers, and Layer `U` unknowns. -/
def BspTriggerResult.allowsEarlyStageLaunchWithoutBspLicense : BspTriggerResult → Bool
  | .noMalOrEmiTrigger => true
  | .escalateBspMal => false
  | .escalateBspEmi => false
  | .unknownEscalateBspCounsel => false

/-- Deterministic evaluator mapping each `PaymentArchitecture` to its `BspTriggerResult`
    under R.A. 11127 and BSP Circular Nos. 1049, 1166, and 1198. -/
def evaluateBspBoundary (arch : PaymentArchitecture) : BspTriggerResult :=
  match arch with
  | .directBillingNoCustody => .noMalOrEmiTrigger
  | .escrowOrCollectAndRemit => .escalateBspMal
  | .openLoopStoredValue => .escalateBspEmi
  | .closedLoopStoredValue => .noMalOrEmiTrigger
  | .borderlineFacilitationUnknown => .unknownEscalateBspCounsel

/-- Categorical payment-flow feature flags (Zero-SPI) used to classify concrete product
    integrations into `PaymentArchitecture` with strict priority given to higher-risk
    triggers (open-loop EMI -> escrow/collect-and-remit MAL -> borderline non-custodial
    facilitation -> closed-loop stored value -> direct billing). -/
structure PaymentFlowProfile where
  holdsOrCollectsThirdPartyFunds : Bool
  issuesStoredValueWallet : Bool
  usableAtThirdPartyMerchants : Bool
  routesOrFacilitatesThirdPartyPaymentInfo : Bool
  deriving DecidableEq, Repr

/-- Deterministic fail-closed classifier from concrete payment-flow flags to
    `PaymentArchitecture`. Crucially, even when `holdsOrCollectsThirdPartyFunds = false`,
    routing or facilitating third-party payment information classifies as
    `.borderlineFacilitationUnknown` (never silently `.directBillingNoCustody`). -/
def classifyPaymentArchitecture (flow : PaymentFlowProfile) : PaymentArchitecture :=
  if flow.issuesStoredValueWallet && flow.usableAtThirdPartyMerchants then
    .openLoopStoredValue
  else if flow.holdsOrCollectsThirdPartyFunds then
    .escrowOrCollectAndRemit
  else if flow.routesOrFacilitatesThirdPartyPaymentInfo then
    .borderlineFacilitationUnknown
  else if flow.issuesStoredValueWallet then
    .closedLoopStoredValue
  else
    .directBillingNoCustody

/-! ### Required Universal Theorems -/

/-- Required Universal Theorem 1 (Direct Billing Without Custody):
    For every `arch : PaymentArchitecture`, whenever `arch = .directBillingNoCustody`,
    `evaluateBspBoundary arch` returns `.noMalOrEmiTrigger` (never `.escalateBspMal`
    and never `.escalateBspEmi`), with `requiresBspEscalation = false`. -/
theorem directBillingNoCustody_doesNotTriggerMalOrEmi
    (arch : PaymentArchitecture)
    (hArch : arch = .directBillingNoCustody) :
    evaluateBspBoundary arch = .noMalOrEmiTrigger ∧
    evaluateBspBoundary arch ≠ .escalateBspMal ∧
    evaluateBspBoundary arch ≠ .escalateBspEmi ∧
    (evaluateBspBoundary arch).requiresBspEscalation = false := by
  subst hArch
  exact ⟨rfl, by decide, by decide, rfl⟩

/-- Required Universal Theorem 2 (Escrow / Collect-and-Remit Triggers BSP MAL Escalation):
    For every `arch : PaymentArchitecture`, whenever `arch = .escrowOrCollectAndRemit`,
    `evaluateBspBoundary arch` unconditionally returns `.escalateBspMal` (R.A. 11127,
    BSP Circular No. 1049 App. 1(c), BSP Circular No. 1198 §§1(d), 503.4), never
    `.noMalOrEmiTrigger`, and blocks launch without a BSP license. -/
theorem escrowOrCollectAndRemit_triggersBspMalEscalation
    (arch : PaymentArchitecture)
    (hArch : arch = .escrowOrCollectAndRemit) :
    evaluateBspBoundary arch = .escalateBspMal ∧
    evaluateBspBoundary arch ≠ .noMalOrEmiTrigger ∧
    (evaluateBspBoundary arch).requiresBspEscalation = true ∧
    (evaluateBspBoundary arch).allowsEarlyStageLaunchWithoutBspLicense = false := by
  subst hArch
  exact ⟨rfl, by decide, rfl, rfl⟩

/-- Required Universal Theorem 3 (Open-Loop Stored Value Triggers BSP EMI Escalation):
    For every `arch : PaymentArchitecture`, whenever `arch = .openLoopStoredValue`,
    `evaluateBspBoundary arch` unconditionally returns `.escalateBspEmi` (BSP Circular
    No. 1166 §702 & §2 EMI-NBFI), never `.noMalOrEmiTrigger`, and blocks launch without
    a BSP EMI-NBFI Certificate of Authority. -/
theorem openLoopStoredValue_triggersBspEmiEscalation
    (arch : PaymentArchitecture)
    (hArch : arch = .openLoopStoredValue) :
    evaluateBspBoundary arch = .escalateBspEmi ∧
    evaluateBspBoundary arch ≠ .noMalOrEmiTrigger ∧
    (evaluateBspBoundary arch).requiresBspEscalation = true ∧
    (evaluateBspBoundary arch).allowsEarlyStageLaunchWithoutBspLicense = false := by
  subst hArch
  exact ⟨rfl, by decide, rfl, rfl⟩

/-- Required Universal Theorem 4 (Borderline Facilitation Returns Fail-Closed Unknown):
    For every `arch : PaymentArchitecture`, whenever `arch = .borderlineFacilitationUnknown`,
    `evaluateBspBoundary arch` unconditionally fails closed to `.unknownEscalateBspCounsel`,
    never returns `.noMalOrEmiTrigger`, sets `.isUnknown = true`, carries a Layer `U`
    (`.unresolved`) source anchor, and blocks unreviewed launch. -/
theorem borderlineFacilitation_returnsUnknown
    (arch : PaymentArchitecture)
    (hArch : arch = .borderlineFacilitationUnknown) :
    evaluateBspBoundary arch = .unknownEscalateBspCounsel ∧
    evaluateBspBoundary arch ≠ .noMalOrEmiTrigger ∧
    (evaluateBspBoundary arch).isUnknown = true ∧
    arch.sourceAnchor.layer = .unresolved ∧
    (evaluateBspBoundary arch).allowsEarlyStageLaunchWithoutBspLicense = false := by
  subst hArch
  exact ⟨rfl, by decide, rfl, rfl, rfl⟩

/-! ### Supplementary Universal Invariants -/

/-- Supplementary Universal Theorem 5 (BSP Circular No. 1166 §702 Closed-Loop Carve-Out):
    Strictly single-issuer closed-loop stored value evaluates to `.noMalOrEmiTrigger`
    (never `.escalateBspEmi`), while any stored-value wallet accepted by third-party
    merchants classifies as `.openLoopStoredValue` and triggers `.escalateBspEmi`. -/
theorem closedLoopCarveOut_distinctFromOpenLoopEmi
    (flow : PaymentFlowProfile)
    (hWallet : flow.issuesStoredValueWallet = true)
    (hThirdParty : flow.usableAtThirdPartyMerchants = true) :
    evaluateBspBoundary .closedLoopStoredValue = .noMalOrEmiTrigger ∧
    evaluateBspBoundary .closedLoopStoredValue ≠ .escalateBspEmi ∧
    classifyPaymentArchitecture flow = .openLoopStoredValue ∧
    evaluateBspBoundary (classifyPaymentArchitecture flow) = .escalateBspEmi := by
  have hClass : classifyPaymentArchitecture flow = .openLoopStoredValue := by
    unfold classifyPaymentArchitecture
    simp [hWallet, hThirdParty]
  refine ⟨rfl, by decide, hClass, ?_⟩
  rw [hClass]
  rfl

/-- Supplementary Universal Theorem 6 (No Custody ≠ Automatic BSP Exemption):
    (a) Universally, any non-custodial flow without a wallet that routes or facilitates
        third-party payment information (BSP Circular No. 1198 §503.5 / Circular No. 1049
        App. 1(b)) classifies as `.borderlineFacilitationUnknown` and evaluates to
        `.unknownEscalateBspCounsel`.
    (b) Formally, `holdsOrCollectsThirdPartyFunds = false` and
        `issuesStoredValueWallet = false` do NOT imply `.noMalOrEmiTrigger`. -/
theorem noCustodyAlone_neverImpliesAutomaticBspExemption :
    (∀ flow : PaymentFlowProfile,
      flow.holdsOrCollectsThirdPartyFunds = false →
      flow.issuesStoredValueWallet = false →
      flow.routesOrFacilitatesThirdPartyPaymentInfo = true →
      classifyPaymentArchitecture flow = .borderlineFacilitationUnknown ∧
      evaluateBspBoundary (classifyPaymentArchitecture flow) = .unknownEscalateBspCounsel) ∧
    ¬ (∀ flow : PaymentFlowProfile,
      flow.holdsOrCollectsThirdPartyFunds = false →
      flow.issuesStoredValueWallet = false →
      evaluateBspBoundary (classifyPaymentArchitecture flow) = .noMalOrEmiTrigger) := by
  constructor
  · intro flow hNoCustody hNoWallet hRoutes
    have hClass : classifyPaymentArchitecture flow = .borderlineFacilitationUnknown := by
      unfold classifyPaymentArchitecture
      simp [hNoCustody, hNoWallet, hRoutes]
    exact ⟨hClass, by rw [hClass]; rfl⟩
  · intro hAll
    let nonCustodialSwitch : PaymentFlowProfile := {
      holdsOrCollectsThirdPartyFunds := false
      issuesStoredValueWallet := false
      usableAtThirdPartyMerchants := false
      routesOrFacilitatesThirdPartyPaymentInfo := true
    }
    have hContra :
        evaluateBspBoundary (classifyPaymentArchitecture nonCustodialSwitch) = .noMalOrEmiTrigger :=
      hAll nonCustodialSwitch rfl rfl
    cases hContra

/-- Supplementary Universal Theorem 7 (Exact Launch-Without-BSP-License Characterization):
    Across all `PaymentArchitecture` values, `allowsEarlyStageLaunchWithoutBspLicense`
    holds iff the architecture is `.directBillingNoCustody` or `.closedLoopStoredValue`. -/
theorem launchWithoutBspLicense_iff_directOrClosedLoop (arch : PaymentArchitecture) :
    (evaluateBspBoundary arch).allowsEarlyStageLaunchWithoutBspLicense = true ↔
      (arch = .directBillingNoCustody ∨ arch = .closedLoopStoredValue) := by
  cases arch <;> decide

/-- Supplementary Universal Theorem 8 (Alignment with `Model.lean` Platform Guardrails):
    Whenever `f.holdsEscrowOrPooledFunds = true`, `Model.lean`'s `platformGuardrailsPass f`
    fails closed to `false`, matching the `.escalateBspMal` trigger on
    `.escrowOrCollectAndRemit`. -/
theorem escrowOrPooledFunds_failsPlatformGuardrailsAndTriggersMal
    (f : PlatformFeatureFlags)
    (hEscrow : f.holdsEscrowOrPooledFunds = true) :
    platformGuardrailsPass f = false ∧
    evaluateBspBoundary .escrowOrCollectAndRemit = .escalateBspMal := by
  refine ⟨?_, rfl⟩
  unfold platformGuardrailsPass
  simp [hEscrow]

/-! ### Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1 (Escrow/Collect-and-Remit & Open-Loop Stored Value Fail Launch Gate):
    Both marketplace escrow/collect-and-remit and multi-merchant open-loop stored-value
    wallets fail `allowsEarlyStageLaunchWithoutBspLicense`, never evaluate to
    `.noMalOrEmiTrigger`, and trigger their respective BSP MAL / EMI escalations. -/
theorem neg_escrow_and_open_loop_fail_launch_gate :
    let marketplaceEscrow : PaymentFlowProfile := {
      holdsOrCollectsThirdPartyFunds := true
      issuesStoredValueWallet := false
      usableAtThirdPartyMerchants := false
      routesOrFacilitatesThirdPartyPaymentInfo := true
    }
    let marketplaceWallet : PaymentFlowProfile := {
      holdsOrCollectsThirdPartyFunds := true
      issuesStoredValueWallet := true
      usableAtThirdPartyMerchants := true
      routesOrFacilitatesThirdPartyPaymentInfo := true
    }
    classifyPaymentArchitecture marketplaceEscrow = .escrowOrCollectAndRemit ∧
    evaluateBspBoundary (classifyPaymentArchitecture marketplaceEscrow) = .escalateBspMal ∧
    (evaluateBspBoundary (classifyPaymentArchitecture marketplaceEscrow) == .noMalOrEmiTrigger) = false ∧
    (evaluateBspBoundary (classifyPaymentArchitecture marketplaceEscrow)).allowsEarlyStageLaunchWithoutBspLicense = false ∧
    classifyPaymentArchitecture marketplaceWallet = .openLoopStoredValue ∧
    evaluateBspBoundary (classifyPaymentArchitecture marketplaceWallet) = .escalateBspEmi ∧
    (evaluateBspBoundary (classifyPaymentArchitecture marketplaceWallet) == .noMalOrEmiTrigger) = false ∧
    (evaluateBspBoundary (classifyPaymentArchitecture marketplaceWallet)).allowsEarlyStageLaunchWithoutBspLicense = false := by
  decide

/-- Negative Check 2 (Non-Custodial Borderline Facilitation Never Auto-Exempts):
    A POS or marketplace platform that holds zero third-party funds and issues no wallet,
    yet routes/facilitates third-party payment credentials or split-settlement instructions
    (BSP Circular No. 1198 §503.5 boundary), fails closed to `.unknownEscalateBspCounsel`,
    carries Layer `U` (`.unresolved`), and fails `allowsEarlyStageLaunchWithoutBspLicense`. -/
theorem neg_non_custodial_borderline_facilitation_never_auto_exempt :
    let nonCustodialPosRouter : PaymentFlowProfile := {
      holdsOrCollectsThirdPartyFunds := false
      issuesStoredValueWallet := false
      usableAtThirdPartyMerchants := false
      routesOrFacilitatesThirdPartyPaymentInfo := true
    }
    classifyPaymentArchitecture nonCustodialPosRouter = .borderlineFacilitationUnknown ∧
    evaluateBspBoundary (classifyPaymentArchitecture nonCustodialPosRouter) = .unknownEscalateBspCounsel ∧
    (evaluateBspBoundary (classifyPaymentArchitecture nonCustodialPosRouter) == .noMalOrEmiTrigger) = false ∧
    (evaluateBspBoundary (classifyPaymentArchitecture nonCustodialPosRouter)).isUnknown = true ∧
    (classifyPaymentArchitecture nonCustodialPosRouter).sourceAnchor.layer = .unresolved ∧
    (evaluateBspBoundary (classifyPaymentArchitecture nonCustodialPosRouter)).allowsEarlyStageLaunchWithoutBspLicense = false := by
  decide

/-- Negative Check 3 (Open-Loop Wallet Cannot Claim Closed-Loop Carve-Out & Escrow Fails
    Platform Guardrails):
    A stored-value wallet accepted at independent third-party merchants never classifies as
    `.closedLoopStoredValue`, and enabling `holdsEscrowOrPooledFunds := true` fails
    `Model.lean`'s `platformGuardrailsPass` even when fee-splitting and paid rankings are off. -/
theorem neg_open_loop_rejects_closed_loop_and_escrow_fails_guardrails :
    let multiMerchantWallet : PaymentFlowProfile := {
      holdsOrCollectsThirdPartyFunds := false
      issuesStoredValueWallet := true
      usableAtThirdPartyMerchants := true
      routesOrFacilitatesThirdPartyPaymentInfo := false
    }
    let escrowFlags : PlatformFeatureFlags := {
      allowsFeeSplitting := false
      allowsPaidFeaturedRank := false
      holdsEscrowOrPooledFunds := true
    }
    (classifyPaymentArchitecture multiMerchantWallet == .closedLoopStoredValue) = false ∧
    classifyPaymentArchitecture multiMerchantWallet = .openLoopStoredValue ∧
    evaluateBspBoundary (classifyPaymentArchitecture multiMerchantWallet) = .escalateBspEmi ∧
    platformGuardrailsPass escrowFlags = false := by
  decide

end PhComplianceLean.Modules.BspPaymentBoundaries
