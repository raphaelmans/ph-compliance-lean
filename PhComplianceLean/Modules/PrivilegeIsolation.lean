import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.PrivilegeIsolation

  Issue #5 — Role-Separated Privilege Isolation & Direct-Billing Guardrails
  (Rule 130 §24(b), CPRA Canon II §26 / Canon III §43, R.A. 9298, BSP Circular No. 1198).

  Models role-separated document-vault access control for attorney-client privileged folders,
  cross-firm workspace isolation, and direct-billing payment-rail guardrails.

  DISCLAIMER: Tier 2 formal rule proof (internal model consistency only) — NOT official
  Philippine law, NOT legal or tax advice, and NOT reviewed by independent Philippine IBP
  counsel or a PRC CPA. Authoritative primary source mappings for each `SourceAnchor.citationId`
  live exclusively in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.PrivilegeIsolation

open PhComplianceLean

/-- Source anchor: 2019 Amendments to the Revised Rules on Evidence (A.M. No. 19-08-15-SC),
    Rule 130 §24(b) — attorney-client privilege & confidentiality precautions against third-party
    interception or access. -/
def rule130PrivilegeAnchor : SourceAnchor :=
  { citationId := "CIT-RULE-130-24B"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: Supreme Court CPRA (A.M. No. 22-09-01-SC), Canon II §26 — law firm
    exclusivity and separation from non-lawyer intermediaries or multi-disciplinary entities. -/
def cpraLawFirmIsolationAnchor : SourceAnchor :=
  { citationId := "CIT-CPRA-II-26"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: Supreme Court CPRA (A.M. No. 22-09-01-SC), Canon III §43 — prohibition
    against directly or indirectly splitting legal fees with non-lawyers. -/
def cpraFeeSplittingAnchor : SourceAnchor :=
  { citationId := "CIT-CPRA-III-43"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: Philippine Accountancy Act of 2004 (R.A. 9298 §§4, 26, 28, 31) —
    separate professional scope of PRC-licensed CPAs in public accountancy. -/
def ra9298CpaPracticeAnchor : SourceAnchor :=
  { citationId := "CIT-RA-9298"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: BSP Circular No. 1198 §§503.4–5 — merchant acquisition / payment-pooling
    boundaries prohibiting unlicensed escrow or pooled-fund collection by a directory platform. -/
def bspNoEscrowAnchor : SourceAnchor :=
  { citationId := "CIT-BSP-1198"
    layer := .lawRegulator
    effectiveDate := none
    status := .unreviewed }

/-- Bounded principal roles interacting with a founder's compliance workspace (Zero-SPI;
    practices are represented strictly by opaque numeric `firmId` handles). -/
inductive PrincipalRole where
  | founder
  | ibpLawyer (firmId : Nat)
  | prcCpa (firmId : Nat)
  | localPermittingLiaison (firmId : Nat)
  | platformAdmin
  deriving DecidableEq, Repr

/-- Returns the practice `firmId` for firm-affiliated professionals, and `none` for the
    founder (client principal) and platform administrator. -/
def PrincipalRole.firmId? : PrincipalRole → Option Nat
  | .founder => none
  | .ibpLawyer fid => some fid
  | .prcCpa fid => some fid
  | .localPermittingLiaison fid => some fid
  | .platformAdmin => none

/-- Bounded confidentiality & professional-scope classification for workspace folders. -/
inductive FolderClass where
  | privilegedLegal
  | taxAccounting
  | publicPermits
  | general
  deriving DecidableEq, Repr

/-- Source-anchor mapping for each folder confidentiality class. -/
def FolderClass.sourceAnchor : FolderClass → SourceAnchor
  | .privilegedLegal => rule130PrivilegeAnchor
  | .taxAccounting => ra9298CpaPracticeAnchor
  | .publicPermits =>
      { citationId := "CIT-RA-7160", layer := .lawRegulator, effectiveDate := none, status := .active }
  | .general =>
      { citationId := "CIT-RA-10173", layer := .lawRegulator, effectiveDate := some "2012-09-08", status := .active }

/-- Workspace folder metadata (opaque firm handle, folder class, and explicit founder grant). -/
structure WorkspaceFolder where
  ownerFirmId : Option Nat
  folderClass : FolderClass
  founderAuthorized : Bool
  deriving DecidableEq, Repr

/-- True when a folder is either unowned (`none`) or owned by the caller's exact firm `fid`.
    Always `false` for any folder owned by a different firm. -/
def firmMatchesOrUnowned (fid : Nat) (owner : Option Nat) : Bool :=
  match owner with
  | none => true
  | some ownerFid => fid == ownerFid

/-- Deterministic fail-closed read-access predicate for workspace folders.
    - `privilegedLegal`: readable ONLY by `founder`, OR by `ibpLawyer fid` when
      `folder.ownerFirmId = some fid` AND `folder.founderAuthorized = true`.
    - Non-lawyers (`prcCpa`, `localPermittingLiaison`, `platformAdmin`) NEVER read
      `privilegedLegal` folders.
    - Cross-firm reads (`actor.firmId? = some f1`, `folder.ownerFirmId = some f2`, `f1 ≠ f2`)
      ALWAYS return `false` across every folder class. -/
def canReadFolder (actor : PrincipalRole) (folder : WorkspaceFolder) : Bool :=
  match actor, folder.folderClass with
  | .founder, _ => true
  | .ibpLawyer fid, .privilegedLegal =>
      (folder.ownerFirmId == some fid) && folder.founderAuthorized
  | .ibpLawyer fid, .general =>
      firmMatchesOrUnowned fid folder.ownerFirmId && folder.founderAuthorized
  | .ibpLawyer _, .taxAccounting => false
  | .ibpLawyer _, .publicPermits => false
  | .prcCpa fid, .taxAccounting =>
      (folder.ownerFirmId == some fid) && folder.founderAuthorized
  | .prcCpa fid, .general =>
      firmMatchesOrUnowned fid folder.ownerFirmId && folder.founderAuthorized
  | .prcCpa _, .privilegedLegal => false
  | .prcCpa _, .publicPermits => false
  | .localPermittingLiaison fid, .publicPermits =>
      (folder.ownerFirmId == some fid) && folder.founderAuthorized
  | .localPermittingLiaison fid, .general =>
      firmMatchesOrUnowned fid folder.ownerFirmId && folder.founderAuthorized
  | .localPermittingLiaison _, .privilegedLegal => false
  | .localPermittingLiaison _, .taxAccounting => false
  | .platformAdmin, .general =>
      (folder.ownerFirmId == none) && folder.founderAuthorized
  | .platformAdmin, .privilegedLegal => false
  | .platformAdmin, .taxAccounting => false
  | .platformAdmin, .publicPermits => false

/-- Bounded payment and invoicing flows across founders, practices, and the software platform. -/
inductive BillingFlow where
  | directFounderToSinglePractice (firmId : Nat)
  | separatePracticeToPlatformSaas (firmId : Nat)
  | bundledMultiFirmInvoice
  | escrowOrPooledFunds
  | percentageLegalFeeSplit
  deriving DecidableEq, Repr

/-- Source-anchor mapping for each billing-flow guardrail. -/
def BillingFlow.sourceAnchor : BillingFlow → SourceAnchor
  | .directFounderToSinglePractice _ => cpraFeeSplittingAnchor
  | .separatePracticeToPlatformSaas _ => cpraFeeSplittingAnchor
  | .bundledMultiFirmInvoice => cpraLawFirmIsolationAnchor
  | .escrowOrPooledFunds => bspNoEscrowAnchor
  | .percentageLegalFeeSplit => cpraFeeSplittingAnchor

/-- Deterministic direct-billing guardrail evaluator (CPRA Canon II §26, Canon III §43,
    BSP Circular No. 1198). Allows ONLY direct founder-to-single-practice engagement billing
    or separate flat practice-to-platform SaaS subscriptions; strictly rejects bundled multi-firm
    invoices, platform escrow / pooled funds, and percentage legal fee splits. -/
def billingFlowAllowed : BillingFlow → Bool
  | .directFounderToSinglePractice _ => true
  | .separatePracticeToPlatformSaas _ => true
  | .bundledMultiFirmInvoice => false
  | .escrowOrPooledFunds => false
  | .percentageLegalFeeSplit => false

/-! ### Universal Theorems -/

/-- Universal Theorem 1 (Rule 130 §24(b) & CPRA Privilege Isolation):
    Non-lawyers — specifically `prcCpa`, `localPermittingLiaison`, and `platformAdmin` —
    can NEVER read a `privilegedLegal` folder, regardless of firm ownership or `founderAuthorized`. -/
theorem non_lawyer_never_reads_privileged_legal_folder
    (folder : WorkspaceFolder) (fid : Nat)
    (hPriv : folder.folderClass = .privilegedLegal) :
    canReadFolder (.prcCpa fid) folder = false ∧
    canReadFolder (.localPermittingLiaison fid) folder = false ∧
    canReadFolder .platformAdmin folder = false := by
  unfold canReadFolder
  rw [hPriv]
  exact ⟨rfl, rfl, rfl⟩

/-- Universal Theorem 2 (Cross-Firm Workspace Isolation — Rule 130 §24(b) & CPRA Canon II §26):
    If `actor` belongs to firm `f1`, `folder.ownerFirmId = some f2`, and `f1 ≠ f2`, then
    `canReadFolder actor folder = false` across ALL folder classes and authorization flags. -/
theorem cross_firm_workspace_isolation
    (actor : PrincipalRole) (folder : WorkspaceFolder) (f1 f2 : Nat)
    (hActorFirm : actor.firmId? = some f1)
    (hOwnerFirm : folder.ownerFirmId = some f2)
    (hDiff : f1 ≠ f2) :
    canReadFolder actor folder = false := by
  have hNeq12 : (f1 == f2) = false := beq_false_of_ne hDiff
  have hNeq21 : (f2 == f1) = false := beq_false_of_ne (Ne.symm hDiff)
  cases actor with
  | founder =>
      simp [PrincipalRole.firmId?] at hActorFirm
  | platformAdmin =>
      simp [PrincipalRole.firmId?] at hActorFirm
  | ibpLawyer fid =>
      simp [PrincipalRole.firmId?] at hActorFirm
      subst hActorFirm
      cases hCls : folder.folderClass <;>
        simp [canReadFolder, firmMatchesOrUnowned, hCls, hOwnerFirm, hNeq12, hNeq21]
  | prcCpa fid =>
      simp [PrincipalRole.firmId?] at hActorFirm
      subst hActorFirm
      cases hCls : folder.folderClass <;>
        simp [canReadFolder, firmMatchesOrUnowned, hCls, hOwnerFirm, hNeq12, hNeq21]
  | localPermittingLiaison fid =>
      simp [PrincipalRole.firmId?] at hActorFirm
      subst hActorFirm
      cases hCls : folder.folderClass <;>
        simp [canReadFolder, firmMatchesOrUnowned, hCls, hOwnerFirm, hNeq12, hNeq21]

/-- Universal Theorem 3 (Direct-Billing & Anti-Pooling Guardrail — CPRA Canon III §43 &
    BSP Circular No. 1198): Bundled multi-firm invoices, escrow / pooled funds, and percentage
    legal fee splits ALL evaluate to `false` under `billingFlowAllowed`. -/
theorem no_bundled_escrow_or_fee_split_billing :
    billingFlowAllowed .bundledMultiFirmInvoice = false ∧
    billingFlowAllowed .escrowOrPooledFunds = false ∧
    billingFlowAllowed .percentageLegalFeeSplit = false := by
  exact ⟨rfl, rfl, rfl⟩

/-- Universal Theorem 4 (Strict Privilege Access Characterization — Rule 130 §24(b)):
    A `privilegedLegal` folder is readable iff the actor is `founder`, OR the actor is
    `ibpLawyer fid` for the folder's exact `ownerFirmId = some fid` with `founderAuthorized = true`. -/
theorem privileged_legal_read_only_founder_or_authorized_owning_lawyer
    (actor : PrincipalRole) (folder : WorkspaceFolder)
    (hPriv : folder.folderClass = .privilegedLegal) :
    canReadFolder actor folder = true ↔
      actor = .founder ∨
      (∃ fid, actor = .ibpLawyer fid ∧ folder.ownerFirmId = some fid ∧ folder.founderAuthorized = true) := by
  cases actor with
  | founder =>
      simp [canReadFolder]
  | ibpLawyer fid =>
      constructor
      · intro hRead
        simp [canReadFolder, hPriv] at hRead
        exact Or.inr ⟨fid, rfl, hRead.1, hRead.2⟩
      · intro h
        rcases h with hFounder | ⟨fid', hEq, hOwner, hAuth⟩
        · cases hFounder
        · cases hEq
          simp [canReadFolder, hPriv, hOwner, hAuth]
  | prcCpa fid =>
      simp [canReadFolder, hPriv]
  | localPermittingLiaison fid =>
      simp [canReadFolder, hPriv]
  | platformAdmin =>
      simp [canReadFolder, hPriv]

/-- Universal Theorem 5 (Direct-Billing Exhaustiveness):
    Every billing flow approved by `billingFlowAllowed` is strictly either direct
    founder-to-single-practice billing or a separate practice-to-platform SaaS subscription. -/
theorem allowed_billing_flow_is_direct_or_separate_saas
    (flow : BillingFlow)
    (hAllowed : billingFlowAllowed flow = true) :
    (∃ fid, flow = .directFounderToSinglePractice fid) ∨
    (∃ fid, flow = .separatePracticeToPlatformSaas fid) := by
  cases flow with
  | directFounderToSinglePractice fid => exact Or.inl ⟨fid, rfl⟩
  | separatePracticeToPlatformSaas fid => exact Or.inr ⟨fid, rfl⟩
  | bundledMultiFirmInvoice => simp [billingFlowAllowed] at hAllowed
  | escrowOrPooledFunds => simp [billingFlowAllowed] at hAllowed
  | percentageLegalFeeSplit => simp [billingFlowAllowed] at hAllowed

/-! ### Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1: Platform admin, same-firm-ID CPA, and local permitting liaison are all
    blocked from reading a `privilegedLegal` folder even when `founderAuthorized = true`. -/
theorem neg_non_lawyers_blocked_from_privileged_legal_folder :
    let privFolder : WorkspaceFolder := {
      ownerFirmId := some 10
      folderClass := .privilegedLegal
      founderAuthorized := true
    }
    canReadFolder .platformAdmin privFolder = false ∧
    canReadFolder (.prcCpa 10) privFolder = false ∧
    canReadFolder (.localPermittingLiaison 10) privFolder = false := by
  decide

/-- Negative Check 2: Cross-firm lawyers and unauthorized same-firm lawyers are blocked from
    `privilegedLegal` folders, and cross-firm CPAs are blocked from another firm's `taxAccounting`
    and `general` folders. -/
theorem neg_cross_firm_and_unauthorized_reads_fail :
    let privFirm10 : WorkspaceFolder := {
      ownerFirmId := some 10
      folderClass := .privilegedLegal
      founderAuthorized := true
    }
    let privFirm10Unauth : WorkspaceFolder := {
      ownerFirmId := some 10
      folderClass := .privilegedLegal
      founderAuthorized := false
    }
    let taxFirm10 : WorkspaceFolder := {
      ownerFirmId := some 10
      folderClass := .taxAccounting
      founderAuthorized := true
    }
    canReadFolder (.ibpLawyer 20) privFirm10 = false ∧
    canReadFolder (.ibpLawyer 10) privFirm10Unauth = false ∧
    canReadFolder (.prcCpa 20) taxFirm10 = false := by
  decide

/-- Negative Check 3: Prohibited billing structures (`bundledMultiFirmInvoice`,
    `escrowOrPooledFunds`, `percentageLegalFeeSplit`) fail closed while direct single-practice
    and separate practice SaaS billing pass. -/
theorem neg_prohibited_billing_flows_rejected :
    billingFlowAllowed .bundledMultiFirmInvoice = false ∧
    billingFlowAllowed .escrowOrPooledFunds = false ∧
    billingFlowAllowed .percentageLegalFeeSplit = false ∧
    billingFlowAllowed (.directFounderToSinglePractice 10) = true ∧
    billingFlowAllowed (.separatePracticeToPlatformSaas 10) = true := by
  decide

end PhComplianceLean.Modules.PrivilegeIsolation
