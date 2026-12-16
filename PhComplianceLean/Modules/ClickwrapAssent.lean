import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.ClickwrapAssent

  Issue #14: Formalize Affirmative Clickwrap Assent & Electronic Contract Validity Gates
  (Electronic Commerce Act of 2000, R.A. 8792 §§7(c), 8–9, 16).

  Encodes:
  - Bounded electronic assent mechanisms (`AssentMechanism`) distinguishing affirmative
    unchecked clickwrap (`uncheckedExplicitClick`) from passive browsewrap
    (`passiveBrowsewrap`) and pre-checked checkboxes (`precheckedCheckbox`).
  - Deterministic clickwrap submission validity gate (`clickwrapGatePasses`) enforcing
    explicit unchecked clickwrap, active user confirmation, recorded terms version, and
    absence of statutory notarization formalities (R.A. 8792 §§7(c), 8–9, 16).
  - Fail-closed Layer `U` notarized-instrument escalation (`evaluateNotarizedInstrument`)
    returning `.unknown` whenever `requiresNotarization = true` (e.g., notarized deeds,
    SPAs, or public instruments requiring independent counsel review under R.A. 8792 §7(c)).

  DISCLAIMER: Tier 2 formal rule proof (internal model consistency only) — NOT official
  Philippine law, NOT legal or tax advice, and NOT reviewed by independent Philippine
  IBP counsel. Authoritative primary source mappings for each `SourceAnchor.citationId`
  live exclusively in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.ClickwrapAssent

open PhComplianceLean

/-- Source anchor: Electronic Commerce Act of 2000 (R.A. 8792 §§7(c), 8–9, 16) —
    legal recognition of electronic documents and formalities proviso (§7(c)),
    recognition and legal presumption of electronic signatures (§§8–9), and formation
    and validity of electronic contracts (§16). Effective date left `none` pending
    independent counsel verification of publication effectivity. -/
def ra8792ClickwrapAnchor : SourceAnchor :=
  { citationId := "CIT-RA-8792"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: Layer `U` (`.unresolved`, `.unreviewed`) escalation hook for
    R.A. 8792 §7(c) statutory formalities proviso — instruments requiring notarization
    (e.g., public instruments, deeds, or special powers of attorney) cannot rely on
    unnotarized clickwrap and fail closed to `.unknown` pending independent IBP counsel
    review of wet-ink or e-notarization requirements. -/
def notarizedInstrumentEscalationAnchor : SourceAnchor :=
  { citationId := "CIT-RA-8792-SEC7C-NOTARIAL-U"
    layer := .unresolved
    effectiveDate := none
    status := .unreviewed }

/-- Bounded UI assent capture mechanisms evaluated under R.A. 8792 §§8–9, 16.
    - `passiveBrowsewrap`: passive footer/link notice without affirmative user action.
    - `precheckedCheckbox`: pre-ticked box failing affirmative non-default consent.
    - `uncheckedExplicitClick`: initially unchecked control requiring an affirmative user
      click to proceed (aligned with R.A. 8792 §8(c)). -/
inductive AssentMechanism where
  | passiveBrowsewrap
  | precheckedCheckbox
  | uncheckedExplicitClick
  deriving DecidableEq, Repr

/-- Source-anchor mapping for each assent mechanism. -/
def AssentMechanism.sourceAnchor : AssentMechanism → SourceAnchor
  | .passiveBrowsewrap => ra8792ClickwrapAnchor
  | .precheckedCheckbox => ra8792ClickwrapAnchor
  | .uncheckedExplicitClick => ra8792ClickwrapAnchor

/-- Categorical submission audit payload (Zero-SPI; boolean control flags only). -/
structure SubmissionPayload where
  mechanism : AssentMechanism
  userActivelyConfirmed : Bool
  termsVersionRecorded : Bool
  requiresNotarization : Bool
  deriving DecidableEq, Repr

/-- Categorical disposition for notarization formalities check under R.A. 8792 §7(c).
    Instruments requiring notarization MUST fail closed to `.unknown` for independent
    counsel review rather than passing a simple clickwrap gate. -/
inductive NotarizationDisposition where
  | clickwrapEligible
  | unknown
  deriving DecidableEq, Repr

/-- True iff notarization evaluation returned the fail-closed Layer `U` `.unknown` variant. -/
def NotarizationDisposition.isUnknown : NotarizationDisposition → Bool
  | .clickwrapEligible => false
  | .unknown => true

/-- Source-anchor mapping for notarization disposition outcomes. -/
def NotarizationDisposition.sourceAnchor : NotarizationDisposition → SourceAnchor
  | .clickwrapEligible => ra8792ClickwrapAnchor
  | .unknown => notarizedInstrumentEscalationAnchor

/-- Deterministic fail-closed evaluator for notarized instruments under R.A. 8792 §7(c):
    returns `.unknown` whenever `requiresNotarization = true` (notarized deeds, SPAs,
    and public instruments require independent counsel review). -/
def evaluateNotarizedInstrument (requiresNotarization : Bool) : NotarizationDisposition :=
  if requiresNotarization then .unknown else .clickwrapEligible

/-- Deterministic affirmative clickwrap validity gate (R.A. 8792 §§7(c), 8–9, 16):
    returns `true` ONLY when:
    1. `mechanism = .uncheckedExplicitClick`,
    2. `userActivelyConfirmed = true`,
    3. `termsVersionRecorded = true`, and
    4. `requiresNotarization = false`. -/
def clickwrapGatePasses (s : SubmissionPayload) : Bool :=
  (s.mechanism == .uncheckedExplicitClick) &&
  s.userActivelyConfirmed &&
  s.termsVersionRecorded &&
  !s.requiresNotarization

/-! ### Required Universal Theorems -/

/-- Required Universal Theorem 1 (R.A. 8792 §§8(c), 16 — Browsewrap Rejection):
    For every `SubmissionPayload`, passive browsewrap (`.passiveBrowsewrap`) ALWAYS
    fails `clickwrapGatePasses`, regardless of all other flags. -/
theorem passiveBrowsewrap_failsClickwrapGate
    (s : SubmissionPayload)
    (hMech : s.mechanism = .passiveBrowsewrap) :
    clickwrapGatePasses s = false := by
  cases s with
  | mk mech confirmed recorded notarized =>
    simp only at hMech
    subst hMech
    simp [clickwrapGatePasses]

/-- Required Universal Theorem 2 (R.A. 8792 §§8–9, 16 — Pre-Checked Box Rejection):
    For every `SubmissionPayload`, a pre-checked checkbox (`.precheckedCheckbox`) ALWAYS
    fails `clickwrapGatePasses`, regardless of all other flags. -/
theorem precheckedBox_failsAffirmativeAssentGate
    (s : SubmissionPayload)
    (hMech : s.mechanism = .precheckedCheckbox) :
    clickwrapGatePasses s = false := by
  cases s with
  | mk mech confirmed recorded notarized =>
    simp only at hMech
    subst hMech
    simp [clickwrapGatePasses]

/-- Required Universal Theorem 3 (R.A. 8792 §§7(c), 8–9, 16 — Exact Gate Characterization):
    For every `SubmissionPayload`, `clickwrapGatePasses s = true` if and only if
    `s.mechanism = .uncheckedExplicitClick`, `s.userActivelyConfirmed = true`,
    `s.termsVersionRecorded = true`, and `s.requiresNotarization = false`. -/
theorem electronicSubmission_requiresExplicitAssentAndTermsVersion
    (s : SubmissionPayload) :
    clickwrapGatePasses s = true ↔
      (s.mechanism = .uncheckedExplicitClick ∧
       s.userActivelyConfirmed = true ∧
       s.termsVersionRecorded = true ∧
       s.requiresNotarization = false) := by
  cases s with
  | mk mech confirmed recorded notarized =>
    cases mech <;> cases confirmed <;> cases recorded <;> cases notarized <;>
      simp [clickwrapGatePasses]

/-- Required Universal Theorem 4 (R.A. 8792 §7(c) — Notarized Instrument Fail-Closed Gate):
    For every `SubmissionPayload` with `s.requiresNotarization = true`, simple clickwrap
    fails (`clickwrapGatePasses s = false`), `evaluateNotarizedInstrument` escalates to
    `.unknown` (`isUnknown = true`), and the resulting disposition carries a Layer `U`
    (`.unresolved`) source anchor requiring independent counsel review. -/
theorem notarizedInstrument_failsSimpleClickwrapGate
    (s : SubmissionPayload)
    (hNotar : s.requiresNotarization = true) :
    clickwrapGatePasses s = false ∧
    evaluateNotarizedInstrument s.requiresNotarization = .unknown ∧
    (evaluateNotarizedInstrument s.requiresNotarization).isUnknown = true ∧
    (NotarizationDisposition.sourceAnchor
      (evaluateNotarizedInstrument s.requiresNotarization)).layer = .unresolved := by
  cases s with
  | mk mech confirmed recorded notarized =>
    simp only at hNotar
    subst hNotar
    refine ⟨?_, rfl, rfl, rfl⟩
    cases mech <;> cases confirmed <;> cases recorded <;>
      simp [clickwrapGatePasses]

/-! ### Supplementary Universal Invariants -/

/-- Supplementary Universal Theorem 5 (Missing Confirmation or Unrecorded Terms Version):
    For every `SubmissionPayload`, omitting active user confirmation OR omitting the
    recorded terms version ALWAYS causes `clickwrapGatePasses` to evaluate to `false`. -/
theorem missingConfirmationOrTermsVersion_failsClickwrapGate
    (s : SubmissionPayload)
    (hMissing : s.userActivelyConfirmed = false ∨ s.termsVersionRecorded = false) :
    clickwrapGatePasses s = false := by
  cases s with
  | mk mech confirmed recorded notarized =>
    simp only at hMissing
    rcases hMissing with rfl | rfl <;>
      cases mech <;> simp [clickwrapGatePasses]

/-- Supplementary Universal Theorem 6 (Notarization Escalation Equivalence):
    `evaluateNotarizedInstrument req = .unknown` if and only if `req = true`. -/
theorem evaluateNotarizedInstrument_unknown_iff_requiresNotarization
    (req : Bool) :
    evaluateNotarizedInstrument req = .unknown ↔ req = true := by
  cases req <;> decide

/-! ### Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1 (Browsewrap & Pre-Checked Checkbox Always Fail Closed):
    Even with active confirmation, a recorded terms version, and no notarization
    requirement, both `.passiveBrowsewrap` and `.precheckedCheckbox` fail
    `clickwrapGatePasses`. -/
theorem neg_passive_browsewrap_and_prechecked_checkbox_fail_closed :
    let browsewrapPayload : SubmissionPayload := {
      mechanism := .passiveBrowsewrap
      userActivelyConfirmed := true
      termsVersionRecorded := true
      requiresNotarization := false
    }
    let precheckedPayload : SubmissionPayload := {
      mechanism := .precheckedCheckbox
      userActivelyConfirmed := true
      termsVersionRecorded := true
      requiresNotarization := false
    }
    clickwrapGatePasses browsewrapPayload = false ∧
    clickwrapGatePasses precheckedPayload = false := by
  decide

/-- Negative Check 2 (Unconfirmed Click or Unrecorded Terms Version Fails Closed):
    Even with `.uncheckedExplicitClick` and `requiresNotarization = false`, missing
    either `userActivelyConfirmed` or `termsVersionRecorded` fails `clickwrapGatePasses`. -/
theorem neg_missing_confirmation_or_terms_version_fails_closed :
    let unconfirmedPayload : SubmissionPayload := {
      mechanism := .uncheckedExplicitClick
      userActivelyConfirmed := false
      termsVersionRecorded := true
      requiresNotarization := false
    }
    let unversionedPayload : SubmissionPayload := {
      mechanism := .uncheckedExplicitClick
      userActivelyConfirmed := true
      termsVersionRecorded := false
      requiresNotarization := false
    }
    clickwrapGatePasses unconfirmedPayload = false ∧
    clickwrapGatePasses unversionedPayload = false := by
  decide

/-- Negative Check 3 (Notarized Deed / SPA Escalates to Unknown & Fails Simple Clickwrap):
    Even when all clickwrap UI controls are satisfied (`.uncheckedExplicitClick`,
    active confirmation, and recorded terms version), a notarized instrument
    (`requiresNotarization = true`) fails `clickwrapGatePasses`, evaluates to
    `.unknown`, and maps to a Layer `U` (`.unresolved`) anchor. -/
theorem neg_notarized_instrument_escalates_unknown_and_fails_clickwrap :
    let notarizedSpaPayload : SubmissionPayload := {
      mechanism := .uncheckedExplicitClick
      userActivelyConfirmed := true
      termsVersionRecorded := true
      requiresNotarization := true
    }
    clickwrapGatePasses notarizedSpaPayload = false ∧
    evaluateNotarizedInstrument notarizedSpaPayload.requiresNotarization = .unknown ∧
    (NotarizationDisposition.sourceAnchor
      (evaluateNotarizedInstrument notarizedSpaPayload.requiresNotarization)).layer = .unresolved := by
  decide

end PhComplianceLean.Modules.ClickwrapAssent
