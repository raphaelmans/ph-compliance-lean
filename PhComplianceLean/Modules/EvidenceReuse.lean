import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.EvidenceReuse

  Issue #2: Candidate Evidence Reuse != Transferred Permission & Permit Expiry.

  DISCLAIMER: Experimental operational research model only — NOT official Philippine law,
  NOT legal or tax advice, and NOT reviewed by independent Philippine counsel or a CPA.
  Formal proofs establish Tier 2 internal consistency with this model only.
  Authoritative primary source mappings for each `SourceAnchor.citationId` live in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.EvidenceReuse

open PhComplianceLean

/-- Source anchor: Act No. 3883 / R.A. 863 & DTI BNRS FAQ — DTI Business Name registration
    grants trade-name registration only and is distinct from LGU operating permission. -/
def dtiNameSeparationAnchor : SourceAnchor :=
  { citationId := "CIT-DTI-BNRS-FAQ"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: P.D. 856 §§14, 17–18 & DOH Chapter III IRR §3(5) — sanitary permits are
    premises/site-bound and expire December 31 of the year of issuance, even when newly issued. -/
def sanitaryPermitExpiryAnchor : SourceAnchor :=
  { citationId := "CIT-PD-856-IRR"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: Named local LGU illustration (Layer E) — never exported to an unknown locality. -/
def localExampleNonExportAnchor : SourceAnchor :=
  { citationId := "CIT-RA-7160"
    layer := .localExample
    effectiveDate := none
    status := .unreviewed }

/-- Source anchor: Private platform / gateway onboarding review (Layer P) — mutable provider
    policy strictly separate from government registration and LGU operating permission. -/
def providerPolicySeparationAnchor : SourceAnchor :=
  { citationId := "CIT-BSP-1198"
    layer := .providerPolicy
    effectiveDate := none
    status := .unreviewed }

/-- Track 1 of 3: Government identity / tax registration status (status-flag only; zero PII). -/
inductive GovernmentRegStatus where
  | unregistered
  | dtiBnRegistered
  | secRegistered
  | birCorRegistered
  | unknown
  deriving DecidableEq, Repr

/-- Track 2 of 3: Local / sectoral operating permission status (premises-bound; zero PII). -/
inductive OperatingPermissionStatus where
  | notGranted
  | lguPermitActive
  | sanitaryPermitActive
  | expired
  | unknown
  deriving DecidableEq, Repr

/-- Track 3 of 3: Private provider / platform onboarding approval status (Layer P; zero PII). -/
inductive ProviderApprovalStatus where
  | notSubmitted
  | pendingReview
  | approved
  | rejected
  | suspended
  | unknown
  deriving DecidableEq, Repr

/-- Combined three-way clearance state enforcing strict independence between government
    registration, operating permission, and provider approval. -/
structure ClearanceState where
  govReg : GovernmentRegStatus
  operatingPerm : OperatingPermissionStatus
  providerApproval : ProviderApprovalStatus
  deriving DecidableEq, Repr

/-- True only when an active operating permission has actually been granted. -/
def hasOperatingPermission (s : ClearanceState) : Bool :=
  match s.operatingPerm with
  | .lguPermitActive | .sanitaryPermitActive => true
  | .notGranted | .expired | .unknown => false

/-- True only when the private provider has independently issued approval. -/
def hasProviderApproval (s : ClearanceState) : Bool :=
  match s.providerApproval with
  | .approved => true
  | .notSubmitted | .pendingReview | .rejected | .suspended | .unknown => false

/-- Updating government registration status (e.g., obtaining a DTI Business Name certificate)
    mutates ONLY `govReg`; it never grants operating permission or provider approval. -/
def applyGovRegUpdate (s : ClearanceState) (newReg : GovernmentRegStatus) : ClearanceState :=
  { s with govReg := newReg }

/-- Bounded documentary evidence kinds (status-flag taxonomy; zero PII). -/
inductive EvidenceKind where
  | dtiBnCertificate
  | secCertificate
  | birCor
  | lguMayorsPermit
  | sanitaryPermit
  | fireSafetyCert
  | healthCertificate
  deriving DecidableEq, Repr

/-- Lifecycle status of an existing evidence artifact. -/
inductive EvidenceStatus where
  | current
  | expired
  | revoked
  | superseded
  | unknown
  deriving DecidableEq, Repr

/-- Status-flag-only evidence record using opaque numeric IDs for site and entity (zero PII). -/
structure EvidenceRecord where
  kind : EvidenceKind
  siteId : Nat
  entityNameId : Nat
  issuedYear : Nat
  expiresYearEnd : Bool
  status : EvidenceStatus
  deriving DecidableEq, Repr

/-- Target evaluation context for candidate evidence reuse (status flags and opaque IDs only). -/
structure ReuseContext where
  currentSiteId : Nat
  currentEntityNameId : Nat
  currentYear : Nat
  targetLocality : LocalityStatus
  deriving DecidableEq, Repr

/-- True when a year-end expiring permit (e.g., PD 856 / DOH Ch. III IRR §3(5) sanitary permit
    expiring December 31, even when newly issued) has crossed into a later calendar year. -/
def isYearEndExpired (ev : EvidenceRecord) (currentYear : Nat) : Bool :=
  ev.expiresYearEnd && (currentYear > ev.issuedYear)

/-- Deterministic candidate evidence-reuse predicate.
    Returns `false` whenever:
    1. `ev.status` is not `.current`,
    2. the site changed (`ev.siteId ≠ ctx.currentSiteId`),
    3. the entity name changed (`ev.entityNameId ≠ ctx.currentEntityNameId`), or
    4. `ev.expiresYearEnd = true` and `ctx.currentYear > ev.issuedYear`
       (PD 856 / DOH IRR §3(5) December 31 year-end permit expiry).

    A `true` return means ONLY that the artifact is a candidate reference for review —
    never that legal permission or provider approval has transferred. -/
def canReuseEvidence (ev : EvidenceRecord) (ctx : ReuseContext) : Bool :=
  (ev.status == .current) &&
  (ev.siteId == ctx.currentSiteId) &&
  (ev.entityNameId == ctx.currentEntityNameId) &&
  !(isYearEndExpired ev ctx.currentYear)

/-- Named local LGU examples (EvidenceLayer `.localExample` / `E`) may NEVER be exported
    when the target locality is `.unknown`. -/
def mayExportLocalExample (targetLocality : LocalityStatus) : Bool :=
  match targetLocality with
  | .resolved => true
  | .unknown => false

/-- Layer-aware export gate ensuring `.localExample` (`E`) respects `mayExportLocalExample`
    and `.unresolved` (`U`) is never exported as resolved local guidance. -/
def localExampleExportAllowed (layer : EvidenceLayer) (targetLocality : LocalityStatus) : Bool :=
  match layer with
  | .localExample => mayExportLocalExample targetLocality
  | .unresolved => false
  | .lawRegulator | .providerPolicy | .syntheticAssume => true

/-- Target provider onboarding package state separating candidate documentary attachment
    from independent provider approval (Layer P). -/
structure ProviderPackageState where
  candidateEvidenceAttached : Bool
  providerApproval : ProviderApprovalStatus
  deriving DecidableEq, Repr

/-- True only when the target provider package has been independently approved. -/
def isProviderApproved (pkg : ProviderPackageState) : Bool :=
  match pkg.providerApproval with
  | .approved => true
  | .notSubmitted | .pendingReview | .rejected | .suspended | .unknown => false

/-- Attaching a candidate evidence record to a provider package updates ONLY
    `candidateEvidenceAttached` based on `canReuseEvidence`; it NEVER modifies
    `providerApproval`. -/
def attachCandidateEvidence
    (pkg : ProviderPackageState) (ev : EvidenceRecord) (ctx : ReuseContext) :
    ProviderPackageState :=
  if canReuseEvidence ev ctx then
    { pkg with candidateEvidenceAttached := true }
  else
    { pkg with candidateEvidenceAttached := false }

/-! ### Universal Theorems -/

/-- Universal Theorem 1 (Three-Way Clearance Separation — Act No. 3883 / R.A. 863 & DTI BNRS FAQ):
    Obtaining DTI Business Name registration never grants LGU/sanitary operating permission and
    leaves both operating-permission status and provider-approval status completely unchanged. -/
theorem dti_name_never_implies_operating_permission
    (s : ClearanceState)
    (hNoPerm : hasOperatingPermission s = false) :
    hasOperatingPermission (applyGovRegUpdate s .dtiBnRegistered) = false ∧
    (applyGovRegUpdate s .dtiBnRegistered).operatingPerm = s.operatingPerm ∧
    (applyGovRegUpdate s .dtiBnRegistered).providerApproval = s.providerApproval := by
  unfold applyGovRegUpdate
  exact ⟨hNoPerm, rfl, rfl⟩

/-- Universal Theorem 2 (Site-Change, Entity-Change, Status, and PD 856 / DOH IRR §3(5) Expiry):
    Candidate evidence reuse is invalidated (`canReuseEvidence ev ctx = false`) whenever the
    site changes, the entity name changes, a year-end expiring permit crosses past December 31
    (`ev.expiresYearEnd = true ∧ ctx.currentYear > ev.issuedYear`), or the evidence status is
    not `.current`. -/
theorem reuse_invalidated_on_site_change_or_expiry
    (ev : EvidenceRecord) (ctx : ReuseContext)
    (h : ev.siteId ≠ ctx.currentSiteId ∨
         ev.entityNameId ≠ ctx.currentEntityNameId ∨
         (ev.expiresYearEnd = true ∧ ctx.currentYear > ev.issuedYear) ∨
         ev.status ≠ .current) :
    canReuseEvidence ev ctx = false := by
  unfold canReuseEvidence isYearEndExpired
  rcases h with hSite | hEntity | ⟨hExp, hYear⟩ | hStatus
  · have hEq : (ev.siteId == ctx.currentSiteId) = false := beq_false_of_ne hSite
    simp [hEq]
  · have hEq : (ev.entityNameId == ctx.currentEntityNameId) = false := beq_false_of_ne hEntity
    simp [hEq]
  · simp [hExp, hYear]
  · have hEq : (ev.status == .current) = false := beq_false_of_ne hStatus
    simp [hEq]

/-- Universal Theorem 3 (Layer E / Layer U Non-Export Guardrail):
    Whenever `ctx.targetLocality = .unknown`, exporting a named local LGU example (`E`) is
    strictly blocked. -/
theorem unknown_locality_blocks_local_example_export
    (ctx : ReuseContext)
    (hUnknown : ctx.targetLocality = .unknown) :
    mayExportLocalExample ctx.targetLocality = false ∧
    localExampleExportAllowed .localExample ctx.targetLocality = false := by
  rw [hUnknown]
  constructor <;> decide

/-- Universal Theorem 4 (Candidate Reuse != Transferred Provider Approval):
    Attaching candidate evidence to a provider package — even when `canReuseEvidence ev ctx = true` —
    never alters `providerApproval` and never converts an unapproved package into an approved one. -/
theorem evidence_reuse_never_transfers_provider_approval
    (pkg : ProviderPackageState) (ev : EvidenceRecord) (ctx : ReuseContext)
    (hNotApproved : isProviderApproved pkg = false) :
    isProviderApproved (attachCandidateEvidence pkg ev ctx) = false ∧
    (attachCandidateEvidence pkg ev ctx).providerApproval = pkg.providerApproval := by
  unfold attachCandidateEvidence
  split <;> exact ⟨hNotApproved, rfl⟩

/-! ### Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1 (PD 856 / DOH Ch. III IRR §3(5)): A sanitary permit issued in 2025 with
    year-end Dec 31 expiry fails reuse in 2026 even when site, entity, and status match. -/
theorem dec31_sanitary_permit_next_year_fails_reuse :
    let ev : EvidenceRecord := {
      kind := .sanitaryPermit, siteId := 101, entityNameId := 1,
      issuedYear := 2025, expiresYearEnd := true, status := .current
    }
    let ctx : ReuseContext := {
      currentSiteId := 101, currentEntityNameId := 1,
      currentYear := 2026, targetLocality := .resolved
    }
    canReuseEvidence ev ctx = false := by decide

/-- Negative Check 2 (Premises-Bound Permit): Relocating to another site invalidates sanitary
    permit reuse even within the same calendar year and under the same entity name. -/
theorem relocated_site_sanitary_permit_fails_reuse :
    let ev : EvidenceRecord := {
      kind := .sanitaryPermit, siteId := 101, entityNameId := 1,
      issuedYear := 2026, expiresYearEnd := true, status := .current
    }
    let ctx : ReuseContext := {
      currentSiteId := 102, currentEntityNameId := 1,
      currentYear := 2026, targetLocality := .resolved
    }
    canReuseEvidence ev ctx = false := by decide

/-- Negative Check 3 (Three-Way Separation & Non-Transfer): DTI BN registration without an LGU
    permit fails operating permission, and attaching reusable DTI BN evidence to a pending
    provider package still fails provider approval. -/
theorem dti_bn_reuse_fails_operating_and_provider_approval :
    let st : ClearanceState := {
      govReg := .dtiBnRegistered,
      operatingPerm := .notGranted,
      providerApproval := .pendingReview
    }
    let ev : EvidenceRecord := {
      kind := .dtiBnCertificate, siteId := 101, entityNameId := 1,
      issuedYear := 2026, expiresYearEnd := false, status := .current
    }
    let ctx : ReuseContext := {
      currentSiteId := 101, currentEntityNameId := 1,
      currentYear := 2026, targetLocality := .resolved
    }
    let pkg : ProviderPackageState := {
      candidateEvidenceAttached := false,
      providerApproval := .pendingReview
    }
    hasOperatingPermission st = false ∧
    hasProviderApproval st = false ∧
    canReuseEvidence ev ctx = true ∧
    isProviderApproved (attachCandidateEvidence pkg ev ctx) = false := by decide

/-- Negative Check 4 (Unknown Locality): Exporting a named local LGU example (`E`) to an
    `.unknown` locality evaluates to `false`. -/
theorem unknown_locality_local_example_export_fails :
    mayExportLocalExample .unknown = false ∧
    localExampleExportAllowed .localExample .unknown = false := by decide

end PhComplianceLean.Modules.EvidenceReuse
