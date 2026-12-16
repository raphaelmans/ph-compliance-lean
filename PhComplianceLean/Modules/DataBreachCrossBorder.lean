import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.DataBreachCrossBorder

  Issue #12: Formalize 72-Hour Data Breach Notification, ASIR & Cross-Border Transfer
  Accountability (R.A. 10173 §§20(f)/21, 2016 IRR §§38–41/50, and NPC Advisory No. 18-01).

  DISCLAIMER: Tier 2 formal rule proof (internal model consistency only) — NOT official
  Philippine law, NOT legal or privacy advice, and NOT reviewed by independent Philippine
  IBP counsel or an accredited Data Protection Officer. Authoritative primary source
  mappings for each `SourceAnchor.citationId` live in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.DataBreachCrossBorder

open PhComplianceLean

/-- Source anchor: R.A. 10173 (Data Privacy Act of 2012) §§20(f) & 21 — establishes the
    three cumulative statutory conditions for mandatory personal data breach notification
    and the principle of accountability following personal data transferred domestically or
    internationally via contractual or other reasonable safeguards. -/
def ra10173BreachAndAccountabilityAnchor : SourceAnchor :=
  { citationId := "CIT-RA-10173"
    layer := .lawRegulator
    effectiveDate := some "2012-09-08"
    status := .active }

/-- Source anchor: Implementing Rules and Regulations (2016 IRR) of R.A. 10173 §§38–41 & 50 —
    specifies the 72-hour notification deadline to the NPC and affected data subjects (§38),
    mandatory documentation of all security incidents and Annual Security Incident Reports
    (§41), and accountability plus comparable contractual protection for cross-border
    transfers (§50). Effective date left `none` pending counsel confirmation of official
    publication effectivity date. -/
def ra10173IrrBreachCrossBorderAnchor : SourceAnchor :=
  { citationId := "CIT-RA-10173-IRR"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: NPC Advisory No. 18-01 (Guidelines on Security Incident and Personal Data
    Breach Reportorial Requirements, referencing NPC Circular No. 16-03 §22) — governs Annual
    Security Incident Report (ASIR) submission by PICs and PIPs. Marked `.unreviewed` pending
    independent counsel verification of current NPC reporting schedules and Circular 16-03. -/
def npcAsirGuidanceAnchor : SourceAnchor :=
  { citationId := "CIT-NPC-ADV-18-01"
    layer := .lawRegulator
    effectiveDate := none
    status := .unreviewed }

/-- Source anchor for disputed breach risk assessment (Layer `U`, `.unreviewed`) —
    type-enforced to escalate to `.unknownEscalateDpo` rather than silently downgrading
    a potentially notifiable breach to `.logOnly`. -/
def disputedBreachRiskUnknownAnchor : SourceAnchor :=
  { citationId := "CIT-RA-10173-IRR"
    layer := .unresolved
    effectiveDate := none
    status := .unreviewed }

/-- Categorical personal data breach risk profile under R.A. 10173 §20(f) and IRR §38(b)
    (status flags only; zero SPI or affected-individual identifiers). -/
structure BreachProfile where
  involvesSpiOrFraudData : Bool
  unauthorizedAcquisitionLikely : Bool
  realRiskSeriousHarm : Bool
  riskDisputed : Bool
  deriving DecidableEq, Repr

/-- Deterministic disposition for a security incident or personal data breach.
    Always fails closed to `.unknownEscalateDpo` whenever risk evaluation is disputed. -/
inductive BreachDecision where
  | notifyWithin72Hours
  | logOnly
  | unknownEscalateDpo
  deriving DecidableEq, Repr

/-- Statutory mandatory notification window in hours upon knowledge or reasonable belief
    by the PIC or PIP (IRR §38(a)). -/
def breachDeadlineHours : Nat := 72

/-- Deterministic breach notification evaluator under R.A. 10173 §20(f) and IRR §§38–41:
    1. Any disputed risk assessment (`riskDisputed = true`) fails closed to
       `.unknownEscalateDpo` for immediate DPO / counsel escalation.
    2. When all three cumulative statutory prongs hold and risk is undisputed, mandatory
       notification is triggered (`.notifyWithin72Hours`).
    3. Otherwise, the incident is recorded in internal breach/incident logs (`.logOnly`)
       for IRR §41 documentation and Annual Security Incident Report tracking. -/
def evaluateBreach (b : BreachProfile) : BreachDecision :=
  if b.riskDisputed then
    .unknownEscalateDpo
  else if b.involvesSpiOrFraudData && b.unauthorizedAcquisitionLikely && b.realRiskSeriousHarm then
    .notifyWithin72Hours
  else
    .logOnly

/-- Returns `some 72` (`some breachDeadlineHours`) when mandatory breach notification is
    triggered, and `none` when the incident is log-only or escalated as disputed. -/
def breachNotificationWindowHours : BreachDecision → Option Nat
  | .notifyWithin72Hours => some breachDeadlineHours
  | .logOnly => none
  | .unknownEscalateDpo => none

/-- Under IRR §41, ALL security incidents and personal data breaches — including non-notifiable
    incidents — must be documented in written incident logs available to the NPC upon request. -/
def requiresIncidentDocumentation (_b : BreachProfile) : Bool :=
  true

/-- Categorical cloud hosting region classification for cross-border transfer governance
    under R.A. 10173 §21 and IRR §50. -/
inductive CloudHostingRegion where
  | philippinesLocal
  | foreignUsOrSg
  deriving DecidableEq, Repr

/-- Cross-border transfer governance obligations attaching to a Personal Information Controller
    (PIC) under R.A. 10173 §21 and IRR §50. -/
structure TransferGovernance where
  picRemainsAccountable : Bool
  requiresContractualSafeguards : Bool
  deriving DecidableEq, Repr

/-- Evaluates PIC accountability and cross-border contractual safeguard requirements by
    cloud hosting region (R.A. 10173 §21; IRR §50):
    - Under both local and foreign hosting, the PIC remains accountable for personal data
      under its control or custody (`picRemainsAccountable = true`).
    - Under foreign US or Singapore cloud hosting (`foreignUsOrSg`), BOTH PIC accountability
      AND contractual/comparable-protection safeguards are mandatory. -/
def evaluateCrossBorder : CloudHostingRegion → TransferGovernance
  | .philippinesLocal =>
    { picRemainsAccountable := true
      requiresContractualSafeguards := false }
  | .foreignUsOrSg =>
    { picRemainsAccountable := true
      requiresContractualSafeguards := true }

/-- Annual Security Incident Report (ASIR) tracking predicate under IRR §41(b) and
    NPC Advisory No. 18-01: every active Personal Information Controller must track and
    submit its annual security incident summary report. -/
def asirRequired (isActivePic : Bool) : Bool :=
  isActivePic

/-! ### Required Universal Theorems -/

/-- Required Universal Theorem 1 (R.A. 10173 §20(f) & IRR §38 72-Hour Notification Window):
    Whenever all three cumulative statutory criteria hold (SPI/fraud-enabling data, likely
    unauthorized acquisition, and real risk of serious harm) and risk is undisputed,
    `evaluateBreach` returns `.notifyWithin72Hours` with an exact 72-hour notification window. -/
theorem notifiableBreach_triggers72HourNotificationWindow
    (b : BreachProfile)
    (hSpi : b.involvesSpiOrFraudData = true)
    (hUnauth : b.unauthorizedAcquisitionLikely = true)
    (hHarm : b.realRiskSeriousHarm = true)
    (hUndisputed : b.riskDisputed = false) :
    evaluateBreach b = .notifyWithin72Hours ∧
    breachNotificationWindowHours (evaluateBreach b) = some 72 ∧
    breachDeadlineHours = 72 := by
  cases b with
  | mk spi unauth harm disputed =>
    simp only at hSpi hUnauth hHarm hUndisputed
    subst hSpi; subst hUnauth; subst hHarm; subst hUndisputed
    decide

/-- Required Universal Theorem 2 (R.A. 10173 §21 & IRR §50 Cross-Border Accountability Gate):
    For every cloud hosting region, the PIC unconditionally retains accountability, and for
    foreign US or Singapore hosting (`foreignUsOrSg`), BOTH `picRemainsAccountable = true`
    AND `requiresContractualSafeguards = true`. -/
theorem crossBorderHosting_retainsPicAccountabilityAndContractGate
    (r : CloudHostingRegion) :
    (evaluateCrossBorder r).picRemainsAccountable = true ∧
    (r = .foreignUsOrSg →
      (evaluateCrossBorder r).picRemainsAccountable = true ∧
      (evaluateCrossBorder r).requiresContractualSafeguards = true) := by
  cases r <;> decide

/-- Required Universal Theorem 3 (IRR §41(b) & NPC Advisory No. 18-01 Annual Security Incident
    Report Tracking):
    For every active Personal Information Controller (`isActivePic = true`), ASIR reporting is
    always required regardless of whether any individual incident `b` triggered mandatory
    72-hour notification, and every incident `b` remains subject to written documentation. -/
theorem annualSecurityIncidentReport_alwaysTrackedForActivePic
    (isActivePic : Bool)
    (hActive : isActivePic = true)
    (b : BreachProfile) :
    asirRequired isActivePic = true ∧
    requiresIncidentDocumentation b = true := by
  subst hActive
  exact ⟨rfl, rfl⟩

/-- Required Universal Theorem 4 (Layer U Fail-Closed Disputed Breach Risk Escalation):
    For every breach profile where risk assessment is disputed (`riskDisputed = true`),
    `evaluateBreach` unconditionally fails closed to `.unknownEscalateDpo` and never
    returns `.logOnly` or `.notifyWithin72Hours`. -/
theorem disputedBreachRisk_escalatesToUnknown
    (b : BreachProfile)
    (hDisputed : b.riskDisputed = true) :
    evaluateBreach b = .unknownEscalateDpo ∧
    evaluateBreach b ≠ .logOnly ∧
    evaluateBreach b ≠ .notifyWithin72Hours := by
  unfold evaluateBreach
  simp [hDisputed]

/-! ### Supplementary Universal Invariant -/

/-- Supplementary Universal Theorem 5 (Undisputed Non-Notifiable Incident Logs Internally):
    When risk is undisputed and at least one of the three cumulative R.A. 10173 §20(f)
    criteria is absent, the incident evaluates to `.logOnly` (no 72-hour mandatory window)
    while remaining documented under IRR §41. -/
theorem missingBreachProng_withoutDispute_routesToLogOnly
    (b : BreachProfile)
    (hUndisputed : b.riskDisputed = false)
    (hMissing :
      b.involvesSpiOrFraudData = false ∨
      b.unauthorizedAcquisitionLikely = false ∨
      b.realRiskSeriousHarm = false) :
    evaluateBreach b = .logOnly ∧
    breachNotificationWindowHours (evaluateBreach b) = none ∧
    requiresIncidentDocumentation b = true := by
  cases b with
  | mk spi unauth harm disputed =>
    simp only at hUndisputed hMissing
    subst hUndisputed
    rcases hMissing with h1 | h2 | h3
    · subst h1; cases unauth <;> cases harm <;> decide
    · subst h2; cases spi <;> cases harm <;> decide
    · subst h3; cases spi <;> cases unauth <;> decide

/-! ### Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1 (Disputed Breach Risk Never Silently Downgraded to Log-Only):
    Even when all three risk booleans are uncertain or false, a disputed breach risk fails
    closed to `.unknownEscalateDpo` and is strictly unequal to `.logOnly`. -/
theorem neg_disputed_breach_never_downgraded_to_log_only :
    let disputedLowFlag : BreachProfile := {
      involvesSpiOrFraudData := false,
      unauthorizedAcquisitionLikely := false,
      realRiskSeriousHarm := false,
      riskDisputed := true
    }
    let disputedHighFlag : BreachProfile := {
      involvesSpiOrFraudData := true,
      unauthorizedAcquisitionLikely := true,
      realRiskSeriousHarm := true,
      riskDisputed := true
    }
    evaluateBreach disputedLowFlag = .unknownEscalateDpo ∧
    evaluateBreach disputedLowFlag ≠ .logOnly ∧
    evaluateBreach disputedHighFlag = .unknownEscalateDpo ∧
    evaluateBreach disputedHighFlag ≠ .notifyWithin72Hours := by decide

/-- Negative Check 2 (Foreign Cloud Hosting Never Waives Accountability or Contractual Gate):
    Hosting personal data on foreign US or Singapore cloud servers never yields
    `picRemainsAccountable = false` and never yields `requiresContractualSafeguards = false`. -/
theorem neg_foreign_cloud_hosting_never_waives_accountability_or_contract_gate :
    let gov := evaluateCrossBorder .foreignUsOrSg
    gov.picRemainsAccountable ≠ false ∧
    gov.requiresContractualSafeguards ≠ false ∧
    gov = { picRemainsAccountable := true, requiresContractualSafeguards := true } := by decide

/-- Negative Check 3 (Missing Statutory Prong Does Not Fire 72-Hour Notice, Yet Active PIC
    Still Tracks ASIR & Incident Log):
    An undisputed incident lacking real risk of serious harm does not trigger
    `.notifyWithin72Hours`, but an active PIC cannot skip ASIR tracking or written logging. -/
theorem neg_non_notifiable_incident_still_requires_asir_and_logging_for_active_pic :
    let nonNotifiable : BreachProfile := {
      involvesSpiOrFraudData := true,
      unauthorizedAcquisitionLikely := true,
      realRiskSeriousHarm := false,
      riskDisputed := false
    }
    evaluateBreach nonNotifiable ≠ .notifyWithin72Hours ∧
    breachNotificationWindowHours (evaluateBreach nonNotifiable) = none ∧
    requiresIncidentDocumentation nonNotifiable = true ∧
    asirRequired true = true := by decide

end PhComplianceLean.Modules.DataBreachCrossBorder
