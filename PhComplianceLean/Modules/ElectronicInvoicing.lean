import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.ElectronicInvoicing

  Issue #7: Distinguish Electronic Invoice Issuance (PTI) from Electronic Sales Reporting
  (ESRS/PTT) under RR No. 26-2025 and RMC No. 98-2026.

  DISCLAIMER: Tier 2 formal rule proof (internal model consistency only) — NOT official
  Philippine law, NOT legal or tax advice, and NOT reviewed by independent Philippine IBP
  counsel or a PRC CPA. Authoritative primary source mappings for each `SourceAnchor.citationId`
  live in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.ElectronicInvoicing

open PhComplianceLean

/-- Source anchor: BIR RR No. 26-2025 (Official Digest) — extends the Phase 1 structured
    electronic invoice issuance deadline to December 31, 2026 for covered non-Micro taxpayers
    (e-commerce, CAS/invoicing software, medium/large cohorts), while separating electronic
    sales reporting (ESRS) triggers. Effectivity date left `none` (issuance date is never
    substituted for statutory effectivity). -/
def rr26_2025Anchor : SourceAnchor :=
  { citationId := "CIT-RR-26-2025"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: BIR RMC No. 98-2026 (Official Digest) — distinguishes electronic invoice
    issuance requiring a matching Permit to Issue (PTI) and EIS certification within 6 months
    from PTI issuance from separate Electronic Sales Reporting System (ESRS) / Permit to
    Transmit (PTT) obligations, and confirms an ordinary PDF is not a qualifying structured
    electronic invoice. Marked `.unreviewed` pending full circular / RMC 110 / RMC 112 text
    and independent CPA/counsel review. -/
def rmc98_2026Anchor : SourceAnchor :=
  { citationId := "CIT-RMC-98-2026"
    layer := .lawRegulator
    effectiveDate := none
    status := .unreviewed }

/-- Source anchor for overlapping or ambiguous taxpayer cohort facts (Layer `U`) —
    type-enforced to evaluate to `.unknown` / `none` rather than fabricating certainty. -/
def overlappingCohortUnknownAnchor : SourceAnchor :=
  { citationId := "CIT-RMC-98-2026"
    layer := .unresolved
    effectiveDate := none
    status := .unreviewed }

/-- Bounded taxpayer cohort taxonomy for RR 26-2025 / RMC 98-2026 electronic invoicing scope.
    `overlappingUnknown` captures unresolved classification, mixed activities, or branch-reach
    ambiguity (Layer `U`). -/
inductive TaxpayerCohort where
  | micro
  | smallEcommerceOrCas
  | medium
  | large
  | overlappingUnknown
  deriving DecidableEq, Repr

/-- Tri-state electronic invoicing mandate decision explicitly separating mandated cohorts,
    Micro exemption, and unresolved/overlapping cohorts (`.unknown`). -/
inductive EisDecision where
  | dueBy20261231
  | exemptMicro
  | unknown
  deriving DecidableEq, Repr

/-- Categorical / numeric state for electronic invoice issuance (PTI / EIS certification)
    and separate Electronic Sales Reporting System (ESRS / PTT) triggers (zero PII). -/
structure EInvoiceState where
  cohort : TaxpayerCohort
  hasMatchingPti : Bool
  ptiIssuedMonth : Nat
  hasSeparateEsrsTrigger : Bool
  ordinaryPdfOnly : Bool
  deriving DecidableEq, Repr

/-- Explicit `Option Bool` mandate evaluation for the December 31, 2026 deadline:
    - `some true` for covered initial non-Micro cohorts (`smallEcommerceOrCas | medium | large`),
    - `some false` for `micro`,
    - `none` for `overlappingUnknown` (Layer `U`). -/
def dueBy20261231Opt : TaxpayerCohort → Option Bool
  | .smallEcommerceOrCas => some true
  | .medium => some true
  | .large => some true
  | .micro => some false
  | .overlappingUnknown => none

/-- Tri-state EIS mandate classification returning `.unknown` on `overlappingUnknown`. -/
def classifyEisMandate : TaxpayerCohort → EisDecision
  | .smallEcommerceOrCas => .dueBy20261231
  | .medium => .dueBy20261231
  | .large => .dueBy20261231
  | .micro => .exemptMicro
  | .overlappingUnknown => .unknown

/-- Fail-closed Boolean predicate for the December 31, 2026 electronic invoice mandate:
    `true` for `smallEcommerceOrCas | medium | large`, `false` for `micro`, and fail-closed
    `false` for `overlappingUnknown` (use `dueBy20261231Opt` / `classifyEisMandate` to inspect
    explicit `none` / `.unknown` status). -/
def dueBy20261231 (c : TaxpayerCohort) : Bool :=
  match dueBy20261231Opt c with
  | some b => b
  | none => false

/-- True iff the taxpayer can validly issue a qualifying structured electronic invoice:
    requires BOTH a matching Permit to Issue (`hasMatchingPti = true`) AND a qualifying
    structured electronic format (`ordinaryPdfOnly = false`). -/
def canIssueElectronicInvoice (s : EInvoiceState) : Bool :=
  s.hasMatchingPti && !s.ordinaryPdfOnly

/-- EIS certification deadline month: 6 months from PTI issuance month. -/
def eisCertificationDeadlineMonth (ptiIssuedMonth : Nat) : Nat :=
  ptiIssuedMonth + 6

/-- True iff Electronic Sales Reporting System (ESRS) / Permit to Transmit (PTT) applies:
    governed solely by `s.hasSeparateEsrsTrigger`, strictly independent of electronic invoice
    issuance mandates alone. -/
def requiresEsrsOrPtt (s : EInvoiceState) : Bool :=
  s.hasSeparateEsrsTrigger

/-! ### Universal Theorems -/

/-- Universal Theorem 1 (RR 26-2025 / RMC 98-2026 Initial Non-Micro Cohort Deadline):
    Every initial covered non-Micro cohort (`smallEcommerceOrCas`, `medium`, or `large`)
    is due by December 31, 2026 under `dueBy20261231`, `dueBy20261231Opt`, and
    `classifyEisMandate`. -/
theorem initialNonMicroCohort_dueBy20261231
    (c : TaxpayerCohort)
    (hNonMicro : c = .smallEcommerceOrCas ∨ c = .medium ∨ c = .large) :
    dueBy20261231 c = true ∧
    dueBy20261231Opt c = some true ∧
    classifyEisMandate c = .dueBy20261231 := by
  rcases hNonMicro with rfl | rfl | rfl <;> decide

/-- Universal Theorem 2 (Matching PTI Prerequisite):
    Any state that qualifies to issue electronic invoices (`canIssueElectronicInvoice s = true`)
    necessarily holds a matching Permit to Issue (`s.hasMatchingPti = true`). -/
theorem electronicInvoice_requiresMatchingPti
    (s : EInvoiceState)
    (hCan : canIssueElectronicInvoice s = true) :
    s.hasMatchingPti = true := by
  unfold canIssueElectronicInvoice at hCan
  exact (Bool.and_eq_true _ _).mp hCan |>.1

/-- Corollary 2a (Fail-Closed Missing PTI):
    Without a matching PTI (`s.hasMatchingPti = false`), `canIssueElectronicInvoice s = false`. -/
theorem noMatchingPti_blocksElectronicInvoice
    (s : EInvoiceState)
    (hNoPti : s.hasMatchingPti = false) :
    canIssueElectronicInvoice s = false := by
  unfold canIssueElectronicInvoice
  simp [hNoPti]

/-- Universal Theorem 3 (6-Month EIS Certification Window):
    For every PTI issuance month `ptiIssuedMonth`, the EIS certification deadline is exactly
    `ptiIssuedMonth + 6` (6 months from PTI issuance). -/
theorem eisCertification_dueSixMonthsFromPti
    (ptiIssuedMonth : Nat) :
    eisCertificationDeadlineMonth ptiIssuedMonth = ptiIssuedMonth + 6 ∧
    eisCertificationDeadlineMonth ptiIssuedMonth - ptiIssuedMonth = 6 := by
  unfold eisCertificationDeadlineMonth
  exact ⟨rfl, Nat.add_sub_cancel_left ptiIssuedMonth 6⟩

/-- Universal Theorem 4 (Invoice Issuance != ESRS/PTT Sales Reporting):
    Absent a separate ESRS trigger (`s.hasSeparateEsrsTrigger = false`), electronic invoice
    mandate status alone NEVER triggers ESRS or PTT — even if the taxpayer is in a mandated
    non-Micro cohort with a matching PTI and structured electronic invoicing enabled. -/
theorem invoiceMandate_aloneDoesNotTriggerEsrsOrPtt
    (s : EInvoiceState)
    (hNoEsrs : s.hasSeparateEsrsTrigger = false) :
    requiresEsrsOrPtt s = false ∧
    requiresEsrsOrPtt
      { s with cohort := .large, hasMatchingPti := true, ordinaryPdfOnly := false } = false := by
  unfold requiresEsrsOrPtt
  exact ⟨hNoEsrs, hNoEsrs⟩

/-- Universal Theorem 5 (Ordinary PDF Is Not a Qualifying Electronic Invoice):
    Whenever `s.ordinaryPdfOnly = true`, `canIssueElectronicInvoice s = false` regardless of
    cohort or whether a PTI has been issued. -/
theorem ordinaryPdfAlone_notQualifyingElectronicInvoice
    (s : EInvoiceState)
    (hPdf : s.ordinaryPdfOnly = true) :
    canIssueElectronicInvoice s = false := by
  unfold canIssueElectronicInvoice
  simp [hPdf]

/-- Universal Theorem 6 (Layer U Fail-Closed Unknown Cohort):
    An `overlappingUnknown` taxpayer cohort always evaluates to `none` / `.unknown` and
    fail-closed `false` under `dueBy20261231`. -/
theorem overlappingUnknownCohort_evaluatesToUnknown :
    dueBy20261231Opt .overlappingUnknown = none ∧
    classifyEisMandate .overlappingUnknown = .unknown ∧
    dueBy20261231 .overlappingUnknown = false := by
  decide

/-- Universal Theorem 7 (Micro Taxpayer Exemption):
    A `micro` taxpayer cohort is excluded from the December 31, 2026 initial mandate. -/
theorem microCohort_exemptFrom20261231Mandate :
    dueBy20261231 .micro = false ∧
    dueBy20261231Opt .micro = some false ∧
    classifyEisMandate .micro = .exemptMicro := by
  decide

/-! ### Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1 (Ordinary PDF Fails Even With Matching PTI):
    A large taxpayer with a matching PTI who only generates ordinary PDF invoices fails
    `canIssueElectronicInvoice`. -/
theorem ordinary_pdf_with_pti_fails_einvoice_check :
    let s : EInvoiceState := {
      cohort := .large,
      hasMatchingPti := true,
      ptiIssuedMonth := 10,
      hasSeparateEsrsTrigger := false,
      ordinaryPdfOnly := true
    }
    dueBy20261231 s.cohort = true ∧
    canIssueElectronicInvoice s = false ∧
    requiresEsrsOrPtt s = false := by decide

/-- Negative Check 2 (Missing PTI Fails Structured E-Invoice Issuance & No Automatic ESRS):
    A small e-commerce / CAS taxpayer without a matching PTI is due by 2026-12-31, cannot
    validly issue electronic invoices, and does not trigger ESRS/PTT without a separate trigger. -/
theorem missing_pti_fails_einvoice_and_esrs_check :
    let s : EInvoiceState := {
      cohort := .smallEcommerceOrCas,
      hasMatchingPti := false,
      ptiIssuedMonth := 0,
      hasSeparateEsrsTrigger := false,
      ordinaryPdfOnly := false
    }
    dueBy20261231 s.cohort = true ∧
    canIssueElectronicInvoice s = false ∧
    requiresEsrsOrPtt s = false := by decide

/-- Negative Check 3 (Overlapping Unknown Cohort Never Fabricates Mandate Certainty):
    An `overlappingUnknown` cohort evaluates to `none` / `.unknown` and fail-closed `false`,
    while a matching PTI issued in month 12 sets EIS certification deadline at month 18
    without triggering ESRS/PTT when `hasSeparateEsrsTrigger = false`. -/
theorem overlapping_unknown_cohort_fails_certainty_check :
    let s : EInvoiceState := {
      cohort := .overlappingUnknown,
      hasMatchingPti := true,
      ptiIssuedMonth := 12,
      hasSeparateEsrsTrigger := false,
      ordinaryPdfOnly := false
    }
    dueBy20261231Opt s.cohort = none ∧
    classifyEisMandate s.cohort = .unknown ∧
    dueBy20261231 s.cohort = false ∧
    eisCertificationDeadlineMonth s.ptiIssuedMonth = 18 ∧
    requiresEsrsOrPtt s = false := by decide

end PhComplianceLean.Modules.ElectronicInvoicing
