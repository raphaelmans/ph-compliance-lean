import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.DataPrivacyRoles

  Issue #11 — Model PIC vs. PIP Roles, Outsourcing DPA vs. Data Sharing & PI/SPI
  Lawful-Basis Gates (R.A. 10173 §§12–13, IRR §§20/44).

  Encodes:
  - Bounded Data Privacy Act roles (`DataRole`), transfer patterns (`TransferKind`), and
    required contractual instruments (`ContractInstrument`), with fail-closed Layer `U`
    escalation on joint-controller or unresolved role mappings.
  - Separation of ordinary Personal Information (`ordinaryPi`, R.A. 10173 §12) from
    Sensitive Personal Information (`sensitivePi`) and Privileged Information
    (`privilegedInfo`, R.A. 10173 §13), preventing reliance on §12-only bases for SPI
    or privileged data.
  - Day-1 baseline Data Privacy Act obligations (DPO designation, security measures,
    privacy notice, and processor accountability under R.A. 10173 §§20–21 & IRR §§26–28)
    applying unconditionally regardless of NPC mandatory registration thresholds.

  DISCLAIMER: Tier 2 formal rule proof (internal model consistency only) — NOT official
  Philippine law, NOT legal or tax advice, and NOT reviewed by independent Philippine IBP
  counsel, an accredited DPO, or a PRC CPA. Authoritative primary source mappings for each
  `SourceAnchor.citationId` live exclusively in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.DataPrivacyRoles

open PhComplianceLean

/-- Source anchor: Data Privacy Act of 2012 (R.A. 10173 §§3(g)–(l), 11–14, 20–21) —
    statutory PIC/PIP definitions, PI vs. SPI/privileged lawful-basis gates (§§12–13),
    subcontracting/outsourcing (§14), and Day-1 baseline security & accountability duties. -/
def ra10173CoreAnchor : SourceAnchor :=
  { citationId := "CIT-RA-10173"
    layer := .lawRegulator
    effectiveDate := some "2012-09-08"
    status := .active }

/-- Source anchor: 2016 Implementing Rules and Regulations (IRR) of R.A. 10173
    (§§20, 26–28, 43–47) — private-sector data sharing (§20), Day-1 organizational/physical/
    technical safeguards (§§26–28), mandatory PIC–PIP outsourcing DPA clauses (§§43–45), and
    separate mandatory DPS/DPO registration thresholds (§§46–47). Effective date left `none`
    pending independent counsel verification of publication effectivity. -/
def ra10173IrrRolesAnchor : SourceAnchor :=
  { citationId := "CIT-RA-10173-IRR-20-44"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: NPC Circular No. 2020-03 (Data Sharing Agreements) — clarifies PIC-to-PIC
    data sharing lawful-basis and accountability rules distinct from PIC-to-PIP outsourcing.
    Marked `.unreviewed` pending primary PDF and independent counsel review. -/
def npc2020_03DsaAnchor : SourceAnchor :=
  { citationId := "CIT-NPC-2020-03"
    layer := .lawRegulator
    effectiveDate := none
    status := .unreviewed }

/-- Source anchor for joint-controller or unresolved role allocations (Layer `U`) —
    type-enforced to fail closed to `.unknownReviewRequired` rather than fabricating
    green compliance clearance. -/
def jointControllerUnknownAnchor : SourceAnchor :=
  { citationId := "CIT-RA-10173-IRR-20-44"
    layer := .unresolved
    effectiveDate := none
    status := .unreviewed }

/-- Statutory data-processing actor roles under R.A. 10173 §3(h)–(i), with explicit
    fail-closed variant for joint-controller or unresolved control allocations. -/
inductive DataRole where
  | pic
  | pip
  | jointControllerUnknown
  deriving DecidableEq, Repr

/-- Bounded inter-party personal-data transfer classifications under R.A. 10173 & 2016 IRR.
    - `picToPip`: outsourcing / subcontracting where a PIP processes strictly on the PIC's
      documented instructions (R.A. 10173 §14; IRR §§43–45).
    - `picToIndependentPic`: data sharing between two independent PICs (IRR §20; NPC
      Circular No. 2020-03).
    - `jointUnknown`: joint-controller or unresolved role allocation (Layer `U`). -/
inductive TransferKind where
  | picToPip
  | picToIndependentPic
  | jointUnknown
  deriving DecidableEq, Repr

/-- Required contractual / governance instrument corresponding to a `TransferKind`. -/
inductive ContractInstrument where
  | outsourcingDpa
  | dataSharingAgreement
  | unknownReviewRequired
  deriving DecidableEq, Repr

/-- Personal data categories under R.A. 10173 §3(g), (k), (l) (Zero-SPI categorical tags). -/
inductive DataCategory where
  | ordinaryPi
  | sensitivePi
  | privilegedInfo
  deriving DecidableEq, Repr

/-- Lawful-basis tier asserted for a personal-data processing or transfer operation:
    - `sec12OrdinaryOnly`: basis available only under R.A. 10173 §12 (e.g., §12(b) contract
      fulfillment or §12(f) legitimate interest), which CANNOT justify SPI or privileged info.
    - `sec13SpecificBasis`: strict R.A. 10173 §13 exception (e.g., §13(a) prior purpose-
      specific consent—from all parties for privileged info—§13(b) law/regulation, or §13(f)
      legal claims / public authority).
    - `none`: no lawful basis established. -/
inductive LawfulBasis where
  | sec12OrdinaryOnly
  | sec13SpecificBasis
  | none
  deriving DecidableEq, Repr

/-- Maps a sender/recipient role pair to its governing `TransferKind`.
    Any pair involving `jointControllerUnknown` or a non-PIC originator fails closed to
    `.jointUnknown` pending counsel review. -/
def classifyTransfer (sender recipient : DataRole) : TransferKind :=
  match sender, recipient with
  | .pic, .pip => .picToPip
  | .pic, .pic => .picToIndependentPic
  | _, _ => .jointUnknown

/-- Deterministic mapping from `TransferKind` to required contractual instrument:
    - `picToPip` -> `outsourcingDpa` (R.A. 10173 §14; IRR §44)
    - `picToIndependentPic` -> `dataSharingAgreement` (IRR §20; NPC Circular No. 2020-03)
    - `jointUnknown` -> `unknownReviewRequired` (Layer `U` fail-closed). -/
def requiredAgreement (t : TransferKind) : ContractInstrument :=
  match t with
  | .picToPip => .outsourcingDpa
  | .picToIndependentPic => .dataSharingAgreement
  | .jointUnknown => .unknownReviewRequired

/-- Source-anchor mapping for each contractual instrument outcome. -/
def ContractInstrument.sourceAnchor : ContractInstrument → SourceAnchor
  | .outsourcingDpa => ra10173IrrRolesAnchor
  | .dataSharingAgreement => npc2020_03DsaAnchor
  | .unknownReviewRequired => jointControllerUnknownAnchor

/-- Source-anchor mapping for each personal data category under R.A. 10173 §§12–13. -/
def DataCategory.sourceAnchor : DataCategory → SourceAnchor
  | .ordinaryPi => ra10173CoreAnchor
  | .sensitivePi => ra10173CoreAnchor
  | .privilegedInfo => ra10173CoreAnchor

/-- Lawful-basis sufficiency gate under R.A. 10173 §§12–13:
    - `ordinaryPi` is permitted under `sec12OrdinaryOnly` or `sec13SpecificBasis`.
    - `sensitivePi` and `privilegedInfo` are prohibited by default under §13 and return
      `false` for `sec12OrdinaryOnly` and `none`; only `sec13SpecificBasis` satisfies §13. -/
def lawfulBasisSufficient (cat : DataCategory) (basis : LawfulBasis) : Bool :=
  match cat, basis with
  | .ordinaryPi, .sec12OrdinaryOnly => true
  | .ordinaryPi, .sec13SpecificBasis => true
  | .ordinaryPi, .none => false
  | .sensitivePi, .sec13SpecificBasis => true
  | .sensitivePi, .sec12OrdinaryOnly => false
  | .sensitivePi, .none => false
  | .privilegedInfo, .sec13SpecificBasis => true
  | .privilegedInfo, .sec12OrdinaryOnly => false
  | .privilegedInfo, .none => false

/-- Day-1 baseline R.A. 10173 obligations (DPO designation, organizational/physical/technical
    safeguards, privacy notice, and breach-response readiness under R.A. 10173 §§20–21 &
    IRR §§26–28) apply unconditionally regardless of employee headcount or SPI record count
    (no small-business exemption from substantive DPA compliance). -/
def day1BaselineDpaRequired (_employees _spiRecords : Nat) : Bool := true

/-- Categorical compliance check bundle for an inter-party personal-data transfer
    (Zero-SPI: no personal names, IDs, or record payloads). -/
structure DataTransferAssessment where
  transfer : TransferKind
  instrumentExecuted : ContractInstrument
  dataCategory : DataCategory
  basis : LawfulBasis
  day1BaselineInPlace : Bool
  deriving DecidableEq, Repr

/-- Deterministic fail-closed transfer compliance evaluator:
    1. Day-1 baseline DPA safeguards must be in place (`day1BaselineInPlace = true`).
    2. Transfer role mapping must be resolved (`transfer ≠ .jointUnknown`).
    3. The executed instrument must match `requiredAgreement req.transfer`.
    4. The asserted lawful basis must satisfy `lawfulBasisSufficient` for `req.dataCategory`. -/
def transferCompliant (req : DataTransferAssessment) : Bool :=
  req.day1BaselineInPlace &&
  req.transfer != .jointUnknown &&
  req.instrumentExecuted == requiredAgreement req.transfer &&
  lawfulBasisSufficient req.dataCategory req.basis

/-! ### Required Universal Theorems -/

/-- Required Universal Theorem 1 (R.A. 10173 §14 & IRR §44 — PIC-to-PIP Outsourcing DPA):
    A PIC-to-PIP transfer always maps to `.outsourcingDpa` (never `.dataSharingAgreement`),
    and every compliant transfer assessment with `req.transfer = .picToPip` must have an
    executed `.outsourcingDpa`. -/
theorem picToPip_requiresOutsourcingDpa
    (req : DataTransferAssessment)
    (hTransfer : req.transfer = .picToPip) :
    requiredAgreement .picToPip = .outsourcingDpa ∧
    requiredAgreement .picToPip ≠ .dataSharingAgreement ∧
    classifyTransfer .pic .pip = .picToPip ∧
    (transferCompliant req = true → req.instrumentExecuted = .outsourcingDpa) := by
  refine ⟨rfl, by decide, rfl, ?_⟩
  intro hComp
  cases req with
  | mk tr inst cat basis day1 =>
    simp only at hTransfer
    subst hTransfer
    cases day1 <;> cases inst <;> cases cat <;> cases basis <;>
      simp [transferCompliant, requiredAgreement, lawfulBasisSufficient] at hComp ⊢

/-- Required Universal Theorem 2 (IRR §20 & NPC Circular No. 2020-03 — PIC-to-Independent-PIC
    Data Sharing Agreement & Lawful Basis):
    A PIC-to-independent-PIC transfer always maps to `.dataSharingAgreement` (never
    `.outsourcingDpa`), and every compliant transfer assessment with
    `req.transfer = .picToIndependentPic` requires BOTH an executed `.dataSharingAgreement`
    AND a sufficient non-`.none` lawful basis under R.A. 10173 §§12–13. -/
theorem picToIndependentPic_requiresDataSharingBasis
    (req : DataTransferAssessment)
    (hTransfer : req.transfer = .picToIndependentPic) :
    requiredAgreement .picToIndependentPic = .dataSharingAgreement ∧
    requiredAgreement .picToIndependentPic ≠ .outsourcingDpa ∧
    classifyTransfer .pic .pic = .picToIndependentPic ∧
    (transferCompliant req = true →
      req.instrumentExecuted = .dataSharingAgreement ∧
      lawfulBasisSufficient req.dataCategory req.basis = true ∧
      req.basis ≠ .none) := by
  refine ⟨rfl, by decide, rfl, ?_⟩
  intro hComp
  cases req with
  | mk tr inst cat basis day1 =>
    simp only at hTransfer
    subst hTransfer
    cases day1 <;> cases inst <;> cases cat <;> cases basis <;>
      simp [transferCompliant, requiredAgreement, lawfulBasisSufficient] at hComp ⊢

/-- Required Universal Theorem 3 (R.A. 10173 §§12–13 — SPI & Privileged Info Gate):
    For both `sensitivePi` and `privilegedInfo`, relying on `sec12OrdinaryOnly` (or `none`)
    always evaluates to `false`, and any sufficient lawful basis MUST be `sec13SpecificBasis`. -/
theorem spiOrPrivileged_cannotRelyOnSec12Alone
    (cat : DataCategory)
    (hHigh : cat = .sensitivePi ∨ cat = .privilegedInfo) :
    lawfulBasisSufficient cat .sec12OrdinaryOnly = false ∧
    lawfulBasisSufficient cat .none = false ∧
    (∀ basis : LawfulBasis, lawfulBasisSufficient cat basis = true →
      basis = .sec13SpecificBasis) := by
  rcases hHigh with rfl | rfl
  · refine ⟨rfl, rfl, ?_⟩
    intro basis hSuff
    cases basis <;> simp [lawfulBasisSufficient] at hSuff ⊢
  · refine ⟨rfl, rfl, ?_⟩
    intro basis hSuff
    cases basis <;> simp [lawfulBasisSufficient] at hSuff ⊢

/-- Required Universal Theorem 4 (R.A. 10173 §§20–21 & IRR §§26–28, 46–47 — Day-1 Baseline
    Applies Regardless of NPC Registration Thresholds):
    For every employee headcount `employees : Nat` and SPI volume `spiRecords : Nat` —
    including micro entities strictly below the 250-employee and 1,000-SPI registration
    thresholds — `day1BaselineDpaRequired employees spiRecords = true`. -/
theorem day1BaselineDpa_appliesRegardlessOfRegistrationThreshold
    (employees spiRecords : Nat) :
    day1BaselineDpaRequired employees spiRecords = true ∧
    ((employees < npcEmployeeThreshold ∧ spiRecords < npcSpiThreshold) →
      day1BaselineDpaRequired employees spiRecords = true) := by
  exact ⟨rfl, fun _ => rfl⟩

/-! ### Supplementary Universal Invariants -/

/-- Supplementary Universal Theorem 5 (Layer U Fail-Closed Joint/Unknown Role Escalation):
    Whenever either actor has role `.jointControllerUnknown`, `classifyTransfer` yields
    `.jointUnknown`, `requiredAgreement` yields `.unknownReviewRequired` (Layer `U`),
    and `transferCompliant` always fails closed to `false`. -/
theorem jointOrUnknownRole_failsClosedToReviewRequired
    (sender recipient : DataRole)
    (req : DataTransferAssessment)
    (hJointRole : sender = .jointControllerUnknown ∨ recipient = .jointControllerUnknown)
    (hReqJoint : req.transfer = .jointUnknown) :
    classifyTransfer sender recipient = .jointUnknown ∧
    requiredAgreement .jointUnknown = .unknownReviewRequired ∧
    (ContractInstrument.sourceAnchor .unknownReviewRequired).layer = .unresolved ∧
    transferCompliant req = false := by
  refine ⟨?_, rfl, rfl, ?_⟩
  · rcases hJointRole with rfl | rfl
    · cases recipient <;> rfl
    · cases sender <;> rfl
  · cases req with
    | mk tr inst cat basis day1 =>
      simp only at hReqJoint
      subst hReqJoint
      cases day1 <;> cases inst <;> cases cat <;> cases basis <;>
        simp [transferCompliant]

/-- Supplementary Universal Theorem 6 (Alignment with `Model.lean` Checklist):
    For every `FounderProfile`, even when `requiresNpcDpoRegistration p = false`,
    Day-1 baseline DPA compliance remains required (`day1BaselineDpaRequired = true`) and
    `.npcBaselineDpa` is always present in `generateChecklist p`. -/
theorem day1BaselineDpa_holdsEvenWhenNpcRegistrationNotTriggered
    (p : FounderProfile) :
    day1BaselineDpaRequired p.employees p.spiRecords = true ∧
    .npcBaselineDpa ∈ generateChecklist p ∧
    (requiresNpcDpoRegistration p = false →
      day1BaselineDpaRequired p.employees p.spiRecords = true ∧
      .npcBaselineDpa ∈ generateChecklist p) := by
  have hMem : .npcBaselineDpa ∈ generateChecklist p := by
    unfold generateChecklist
    cases hReg : requiresNpcDpoRegistration p <;> simp
  exact ⟨rfl, hMem, fun _ => ⟨rfl, hMem⟩⟩

/-! ### Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1 (SPI & Privileged Info Rejected Under Sec. 12 Alone):
    Even with the matching contract instrument and Day-1 baseline safeguards in place,
    attempting to process `sensitivePi` (e.g., government IDs / TINs / Senior-PWD IDs)
    or `privilegedInfo` (e.g., attorney-client intake communications) using only
    `sec12OrdinaryOnly` fails closed under both `lawfulBasisSufficient` and `transferCompliant`. -/
theorem neg_spi_and_privileged_rejected_under_sec12_only :
    let spiShareReq : DataTransferAssessment := {
      transfer := .picToIndependentPic,
      instrumentExecuted := .dataSharingAgreement,
      dataCategory := .sensitivePi,
      basis := .sec12OrdinaryOnly,
      day1BaselineInPlace := true
    }
    let privOutsourceReq : DataTransferAssessment := {
      transfer := .picToPip,
      instrumentExecuted := .outsourcingDpa,
      dataCategory := .privilegedInfo,
      basis := .sec12OrdinaryOnly,
      day1BaselineInPlace := true
    }
    lawfulBasisSufficient .sensitivePi .sec12OrdinaryOnly = false ∧
    lawfulBasisSufficient .privilegedInfo .sec12OrdinaryOnly = false ∧
    transferCompliant spiShareReq = false ∧
    transferCompliant privOutsourceReq = false := by decide

/-- Negative Check 2 (Mismatched PIC–PIP vs. PIC–PIC Instruments Fail Closed):
    Treating an independent partner firm (`picToIndependentPic`) as a mere processor under
    an `outsourcingDpa`, or substituting a `dataSharingAgreement` for a `picToPip`
    outsourcing engagement, fails closed even with a valid `sec13SpecificBasis`. -/
theorem neg_mismatched_dpa_and_dsa_instruments_fail_closed :
    let wrongDpaForPicPic : DataTransferAssessment := {
      transfer := .picToIndependentPic,
      instrumentExecuted := .outsourcingDpa,
      dataCategory := .sensitivePi,
      basis := .sec13SpecificBasis,
      day1BaselineInPlace := true
    }
    let wrongDsaForPicPip : DataTransferAssessment := {
      transfer := .picToPip,
      instrumentExecuted := .dataSharingAgreement,
      dataCategory := .ordinaryPi,
      basis := .sec12OrdinaryOnly,
      day1BaselineInPlace := true
    }
    transferCompliant wrongDpaForPicPic = false ∧
    transferCompliant wrongDsaForPicPip = false ∧
    requiredAgreement .picToIndependentPic ≠ .outsourcingDpa ∧
    requiredAgreement .picToPip ≠ .dataSharingAgreement := by decide

/-- Negative Check 3 (Joint/Unknown Roles & Missing Day-1 Baseline Fail Closed):
    Unresolved joint-controller arrangements route to `.unknownReviewRequired` (Layer `U`)
    and never pass `transferCompliant`; a tiny 1-employee, 0-SPI startup still requires
    Day-1 baseline DPA compliance (`day1BaselineDpaRequired 1 0 = true`) and fails closed
    when `day1BaselineInPlace = false`. -/
theorem neg_joint_unknown_and_missing_day1_baseline_fail_closed :
    let jointReq : DataTransferAssessment := {
      transfer := .jointUnknown,
      instrumentExecuted := .unknownReviewRequired,
      dataCategory := .ordinaryPi,
      basis := .sec12OrdinaryOnly,
      day1BaselineInPlace := true
    }
    let missingDay1Req : DataTransferAssessment := {
      transfer := .picToPip,
      instrumentExecuted := .outsourcingDpa,
      dataCategory := .ordinaryPi,
      basis := .sec12OrdinaryOnly,
      day1BaselineInPlace := false
    }
    requiredAgreement .jointUnknown = .unknownReviewRequired ∧
    (ContractInstrument.sourceAnchor .unknownReviewRequired).layer = .unresolved ∧
    transferCompliant jointReq = false ∧
    day1BaselineDpaRequired 1 0 = true ∧
    transferCompliant missingDay1Req = false := by decide

end PhComplianceLean.Modules.DataPrivacyRoles
