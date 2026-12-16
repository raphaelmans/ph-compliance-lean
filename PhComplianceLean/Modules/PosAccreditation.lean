import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.PosAccreditation

  Issue #6: Separate POS Software Accreditation, Merchant PTU, SPM and ESP Authorization
  (RMO 24-2023, RR 6-2022, 2026 BIR Citizen's Charter Item 25, Sep 14 2026 BIR Advisory,
  and RMC 110-2026).

  DISCLAIMER: Tier 2 formal rule proof (internal model consistency only) — NOT official
  Philippine law, NOT legal or tax advice, and NOT reviewed by independent Philippine IBP
  counsel or a PRC CPA. Authoritative primary source mappings for each `citationId` live
  in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.PosAccreditation

open PhComplianceLean

/-- Source anchor: BIR RMO No. 24-2023 Official Digest — separates POS/Sales Machine supplier
    accreditation from merchant PTU registration and classifies ordering machines / online
    platform ordering software as Special Purpose Machines (SPMs) exempt from supplier
    accreditation yet subject to PTU registration. -/
def rmo242023Anchor : SourceAnchor :=
  { citationId := "CIT-RMO-24-2023"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: 2026 BIR Citizen's Charter Item 25 — restricts POS/CRM PTU filing to the
    software supplier/provider eAccReg account and SPM PTU filing to the taxpayer account. -/
def birCharterItem25Anchor : SourceAnchor :=
  { citationId := "CIT-BIR-CHARTER-2026-ITEM25"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: BIR RR No. 6-2022 Official Digest — removes the 5-year validity period
    for merchant PTUs (valid unless revoked for cause or unapproved major modification). -/
def rr62022Anchor : SourceAnchor :=
  { citationId := "CIT-RR-6-2022"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: BIR Public Advisory dated September 14, 2026 — clarifies that BIR has not
    accredited, authorized, certified, or endorsed any e-Invoicing Service Provider (ESP)
    and temporarily suspends ESP onboarding. -/
def sep14AdvisoryAnchor : SourceAnchor :=
  { citationId := "CIT-BIR-EIS-ADVISORY-2026-09-14"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: BIR RMC No. 110-2026 (EIS / ESP solution accreditation framework;
    pending primary PDF retrieval and independent counsel/CPA reconciliation). -/
def rmc1102026Anchor : SourceAnchor :=
  { citationId := "CIT-BIR-RMC-110-2026"
    layer := .lawRegulator
    effectiveDate := none
    status := .unreviewed }

/-- Source anchor: Unresolved classification boundary (Layer U) for cloud-only ordering apps
    and hybrid CAS-POS deployments pending primary RMO text and RDO/counsel review. -/
def unresolvedClassificationAnchor : SourceAnchor :=
  { citationId := "CIT-RMO-24-2023"
    layer := .unresolved
    effectiveDate := none
    status := .unreviewed }

/-- Bounded classification of sales, ordering, and accounting machine/software architectures
    (categorical flags only; zero PII). -/
inductive MachineClass where
  | posSystem
  | spmMachine
  | casHybrid
  | ambiguousOrderingSoftware
  deriving DecidableEq, Repr

/-- Regulatory regime snapshot for BIR e-Invoicing Service Provider (ESP) authorization. -/
inductive EspRegimeSnapshot where
  | sep14AdvisoryFreeze
  | rmc110SolutionAccreditation
  deriving DecidableEq, Repr

/-- Required BIR deployment authorization track (type-enforces `.unknown` on ambiguous
    ordering software and hybrid CAS-POS deployments). -/
inductive DeploymentStatus where
  | requiresSupplierAccreditationAndPtu
  | requiresTaxpayerPtuOnly
  | requiresMatchingEspCert
  | unknown
  deriving DecidableEq, Repr

/-- Authorized eAccReg filer role for Permit to Use (PTU) applications under 2026 BIR
    Citizen's Charter Item 25 and RMO 24-2023. -/
inductive PtuFilerRole where
  | supplierOnly
  | taxpayerDirect
  | unresolved
  deriving DecidableEq, Repr

/-- Status-flag-only merchant PTU record (zero PII, zero TIN/MIN strings). -/
structure PtuRecord where
  issued : Bool
  revokedForCause : Bool
  unapprovedMajorModification : Bool
  yearsSinceIssue : Nat
  deriving DecidableEq, Repr

/-- Deterministic evaluator mapping a `MachineClass` (and whether the deployment acts as an
    ESP solution) to its required BIR `DeploymentStatus`.
    - `ambiguousOrderingSoftware` and `casHybrid` always fail closed to `.unknown`.
    - `posSystem` (standard POS track) requires supplier accreditation plus supplier-filed PTU.
    - `spmMachine` (classified SPM track) requires taxpayer-filed PTU only (no accreditation).
    - Non-ambiguous deployments acting as an ESP require a matching valid ESP certificate. -/
def evaluateMachineDeployment (machine : MachineClass) (actsAsEsp : Bool := false) : DeploymentStatus :=
  match machine with
  | .ambiguousOrderingSoftware => .unknown
  | .casHybrid => .unknown
  | .posSystem =>
    if actsAsEsp then .requiresMatchingEspCert
    else .requiresSupplierAccreditationAndPtu
  | .spmMachine =>
    if actsAsEsp then .requiresMatchingEspCert
    else .requiresTaxpayerPtuOnly

/-- True only when the deployment track requires BIR supplier software accreditation
    under RMO 24-2023. -/
def requiresSupplierAccreditation : DeploymentStatus → Bool
  | .requiresSupplierAccreditationAndPtu => true
  | .requiresTaxpayerPtuOnly => false
  | .requiresMatchingEspCert => false
  | .unknown => false

/-- True when the deployment track requires merchant Permit to Use (PTU) registration. -/
def requiresMerchantPtu : DeploymentStatus → Bool
  | .requiresSupplierAccreditationAndPtu => true
  | .requiresTaxpayerPtuOnly => true
  | .requiresMatchingEspCert => false
  | .unknown => false

/-- Returns the authorized eAccReg PTU filer role for a given `DeploymentStatus`. -/
def ptuFilerForStatus : DeploymentStatus → PtuFilerRole
  | .requiresSupplierAccreditationAndPtu => .supplierOnly
  | .requiresTaxpayerPtuOnly => .taxpayerDirect
  | .requiresMatchingEspCert => .unresolved
  | .unknown => .unresolved

/-- Validates whether `filer` is permitted to submit the eAccReg PTU application for
    `machine` under 2026 BIR Citizen's Charter Item 25. Ambiguous and hybrid classes
    always fail closed (`false`). -/
def ptuFilingRoleValid (machine : MachineClass) (filer : PtuFilerRole) : Bool :=
  match machine, filer with
  | .posSystem, .supplierOnly => true
  | .spmMachine, .taxpayerDirect => true
  | _, _ => false

/-- Maps each `DeploymentStatus` to its pinned `SourceAnchor`. -/
def deploymentStatusAnchor : DeploymentStatus → SourceAnchor
  | .requiresSupplierAccreditationAndPtu => rmo242023Anchor
  | .requiresTaxpayerPtuOnly => rmo242023Anchor
  | .requiresMatchingEspCert => rmc1102026Anchor
  | .unknown => unresolvedClassificationAnchor

/-- RR 6-2022 removed the 5-year validity period for merchant PTUs: age alone never expires
    a PTU regardless of how many years have elapsed since issuance. -/
def ptuExpiresByAgeOnly (_yearsSinceIssue : Nat) : Bool := false

/-- Merchant PTU validity depends on active issuance and absence of revocation grounds
    (cause revocation or unapproved major modification), never on age alone. -/
def isPtuValid (ptu : PtuRecord) : Bool :=
  ptu.issued && !ptu.revokedForCause && !ptu.unapprovedMajorModification &&
  !ptuExpiresByAgeOnly ptu.yearsSinceIssue

/-- Deterministic ESP production deployment gate:
    - Under `.sep14AdvisoryFreeze` (Sep 14, 2026 BIR Public Advisory), BIR has accredited
      zero ESPs and suspended onboarding, so production ESP deployment is blocked (`false`).
    - Under `.rmc110SolutionAccreditation` (RMC 110-2026 framework), production ESP
      deployment is permitted iff the provider holds a matching valid BIR ESP certificate. -/
def espDeploymentPermitted (regime : EspRegimeSnapshot) (hasMatchingValidCert : Bool) : Bool :=
  match regime with
  | .sep14AdvisoryFreeze => false
  | .rmc110SolutionAccreditation => hasMatchingValidCert

/-! ## Universal Invariant Theorems -/

/-- Universal Theorem 1 (RMO 24-2023 & 2026 BIR Citizen's Charter Item 25):
    A regulated POS system (`.posSystem`, non-ESP track) requires supplier software
    accreditation and merchant PTU registration, and accepts eAccReg PTU filing ONLY
    from `.supplierOnly` (never direct taxpayer filing). -/
theorem pos_requiresAccreditationAndSupplierFiledPtu (filer : PtuFilerRole) :
    evaluateMachineDeployment .posSystem false = .requiresSupplierAccreditationAndPtu ∧
    requiresSupplierAccreditation (evaluateMachineDeployment .posSystem false) = true ∧
    requiresMerchantPtu (evaluateMachineDeployment .posSystem false) = true ∧
    ptuFilerForStatus (evaluateMachineDeployment .posSystem false) = .supplierOnly ∧
    (ptuFilingRoleValid .posSystem filer = true ↔ filer = .supplierOnly) := by
  refine ⟨rfl, rfl, rfl, rfl, ?_⟩
  cases filer <;> decide

/-- Universal Theorem 2 (RMO 24-2023 & 2026 BIR Citizen's Charter Item 25):
    A classified Special Purpose Machine (`.spmMachine`, non-ESP track) is exempt from
    supplier software accreditation yet still requires merchant PTU registration, and
    accepts eAccReg PTU filing ONLY from `.taxpayerDirect`. -/
theorem classifiedSpm_requiresPtuNotAccreditation (filer : PtuFilerRole) :
    evaluateMachineDeployment .spmMachine false = .requiresTaxpayerPtuOnly ∧
    requiresSupplierAccreditation (evaluateMachineDeployment .spmMachine false) = false ∧
    requiresMerchantPtu (evaluateMachineDeployment .spmMachine false) = true ∧
    ptuFilerForStatus (evaluateMachineDeployment .spmMachine false) = .taxpayerDirect ∧
    (ptuFilingRoleValid .spmMachine filer = true ↔ filer = .taxpayerDirect) := by
  refine ⟨rfl, rfl, rfl, rfl, ?_⟩
  cases filer <;> decide

/-- Universal Theorem 3 (RR 6-2022 Removal of 5-Year PTU Validity):
    For every `yearsSinceIssue : Nat` and every `PtuRecord`, elapsed age alone never
    expires a merchant PTU and changing `yearsSinceIssue` never alters `isPtuValid`. -/
theorem posPtu_ageAloneDoesNotExpire
    (ptu : PtuRecord) (yearsSinceIssue : Nat) :
    ptuExpiresByAgeOnly yearsSinceIssue = false ∧
    isPtuValid { ptu with yearsSinceIssue := yearsSinceIssue } = isPtuValid ptu := by
  simp [isPtuValid, ptuExpiresByAgeOnly]

/-- Universal Theorem 4 (Sep 14, 2026 BIR Public Advisory & RMC 110-2026):
    Production ESP deployment is permitted ONLY under `.rmc110SolutionAccreditation` with
    `hasMatchingValidCert = true`. Missing certificates fail closed under every regime, and
    `.sep14AdvisoryFreeze` blocks ESP deployment regardless of claimed credentials. -/
theorem espProduction_requiresMatchingValidCertificate
    (regime : EspRegimeSnapshot) (hasMatchingValidCert : Bool) :
    (espDeploymentPermitted regime hasMatchingValidCert = true →
      regime = .rmc110SolutionAccreditation ∧ hasMatchingValidCert = true) ∧
    espDeploymentPermitted regime false = false ∧
    espDeploymentPermitted .sep14AdvisoryFreeze hasMatchingValidCert = false := by
  refine ⟨?_, ?_, ?_⟩
  · intro hPerm
    cases regime with
    | sep14AdvisoryFreeze => simp [espDeploymentPermitted] at hPerm
    | rmc110SolutionAccreditation =>
      simp [espDeploymentPermitted] at hPerm
      exact ⟨rfl, hPerm⟩
  · cases regime <;> rfl
  · rfl

/-- Universal Theorem 5 (Fail-Closed Ambiguity — RMO 24-2023 SPM Trap & Hybrid CAS-POS):
    For every `actsAsEsp : Bool` and every `filer : PtuFilerRole`, ambiguous ordering
    software and hybrid CAS-POS deployments always evaluate to `.unknown` and never
    receive automatic eAccReg PTU filing approval. -/
theorem ambiguousOrderingSoftware_returnsUnknown
    (actsAsEsp : Bool) (filer : PtuFilerRole) :
    evaluateMachineDeployment .ambiguousOrderingSoftware actsAsEsp = .unknown ∧
    evaluateMachineDeployment .casHybrid actsAsEsp = .unknown ∧
    ptuFilingRoleValid .ambiguousOrderingSoftware filer = false ∧
    ptuFilingRoleValid .casHybrid filer = false := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · cases actsAsEsp <;> rfl
  · cases actsAsEsp <;> rfl
  · cases filer <;> rfl
  · cases filer <;> rfl

/-! ## Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1 (Role Separation): A merchant/taxpayer cannot file a POS PTU directly,
    and a software supplier cannot file an SPM PTU on behalf of the merchant. -/
theorem neg_wrong_ptu_filer_role_rejected :
    ptuFilingRoleValid .posSystem .taxpayerDirect = false ∧
    ptuFilingRoleValid .spmMachine .supplierOnly = false ∧
    ptuFilingRoleValid .posSystem .unresolved = false := by
  decide

/-- Negative Check 2 (ESP Freeze & Uncertified Deployment): ESP deployment fails closed
    during the Sep 14, 2026 advisory freeze even with a claimed certificate, and fails
    closed under RMC 110-2026 when no matching valid certificate is held. -/
theorem neg_esp_blocked_under_freeze_or_missing_cert :
    espDeploymentPermitted .sep14AdvisoryFreeze true = false ∧
    espDeploymentPermitted .sep14AdvisoryFreeze false = false ∧
    espDeploymentPermitted .rmc110SolutionAccreditation false = false := by
  decide

/-- Negative Check 3 (Revocation vs. Age & Fail-Closed Ambiguity): While a 10-year-old
    active PTU remains valid under RR 6-2022, revocation for cause or an unapproved major
    modification invalidates the PTU; ambiguous ordering software and CAS-POS hybrids both
    fail closed to `.unknown` with Layer `U` anchoring. -/
theorem neg_revoked_ptu_and_ambiguous_hybrid_fail_closed :
    let agedActivePtu : PtuRecord := {
      issued := true, revokedForCause := false,
      unapprovedMajorModification := false, yearsSinceIssue := 10
    }
    let revokedPtu : PtuRecord := { agedActivePtu with revokedForCause := true }
    let unapprovedModPtu : PtuRecord := { agedActivePtu with unapprovedMajorModification := true }
    isPtuValid agedActivePtu = true ∧
    isPtuValid revokedPtu = false ∧
    isPtuValid unapprovedModPtu = false ∧
    evaluateMachineDeployment .ambiguousOrderingSoftware false = .unknown ∧
    evaluateMachineDeployment .casHybrid true = .unknown ∧
    (deploymentStatusAnchor .unknown).layer = .unresolved := by
  decide

end PhComplianceLean.Modules.PosAccreditation
