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

/-- Track 1: Government identity / tax registration status (status-flag only; zero PII). -/
inductive GovernmentRegStatus where
  | unregistered
  | dtiBnRegistered
  | secRegistered
  | birCorRegistered
  | unknown
  deriving DecidableEq, Repr

/-- Track 2: Local / sectoral operating permission status (premises-bound; zero PII). -/
inductive OperatingPermissionStatus where
  | notGranted
  | lguPermitActive
  | sanitaryPermitActive
  | expired
  | unknown
  deriving DecidableEq, Repr

structure ClearanceState where
  govReg : GovernmentRegStatus
  operatingPerm : OperatingPermissionStatus
  deriving DecidableEq, Repr

/-- True only when an active operating permission has actually been granted. -/
def hasOperatingPermission (s : ClearanceState) : Bool :=
  match s.operatingPerm with
  | .lguPermitActive | .sanitaryPermitActive => true
  | .notGranted | .expired | .unknown => false

/-- Updating government registration status (e.g., obtaining a DTI Business Name certificate)
    mutates ONLY `govReg`; it never grants operating permission. -/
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
    never that legal permission has transferred. -/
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
  | .unknown | .notApplicable => false

/-- Layer-aware export gate ensuring `.localExample` (`E`) respects `mayExportLocalExample`
    and `.unresolved` (`U`) is never exported as resolved local guidance. -/
def localExampleExportAllowed (layer : EvidenceLayer) (targetLocality : LocalityStatus) : Bool :=
  match layer with
  | .localExample => mayExportLocalExample targetLocality
  | .unresolved => false
  | .lawRegulator => true

/-! ### Universal Theorems -/

/-- Universal Theorem 1 (Clearance Separation — Act No. 3883 / R.A. 863 & DTI BNRS FAQ):
    Obtaining DTI Business Name registration never grants LGU/sanitary operating permission and
    leaves operating permission unchanged. -/
theorem dti_name_never_implies_operating_permission
    (s : ClearanceState)
    (hNoPerm : hasOperatingPermission s = false) :
    hasOperatingPermission (applyGovRegUpdate s .dtiBnRegistered) = false ∧
    (applyGovRegUpdate s .dtiBnRegistered).operatingPerm = s.operatingPerm := ⟨hNoPerm, rfl⟩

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

end PhComplianceLean.Modules.EvidenceReuse
