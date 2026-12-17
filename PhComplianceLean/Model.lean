import PhComplianceLean.Common

/-!
  PhComplianceLean.Model

  DISCLAIMER: Experimental operational research model only — NOT official Philippine law,
  NOT legal or tax advice, and NOT reviewed by independent Philippine counsel or a CPA.
  Formal proofs establish internal consistency with this model only.
  Authoritative `.gov.ph` source mappings for each `SourceAnchor.citationId` live in `SOURCES.md`.
-/
namespace PhComplianceLean

/-- Categorical status flags (Zero-SPI; never street addresses, TIN strings, or medical records). -/
inductive LocalityStatus where
  | resolved
  | notApplicable
  | unknown
  deriving DecidableEq, Repr

inductive PremisesUseStatus where
  | allowed
  | notApplicable
  | unknown
  deriving DecidableEq, Repr

inductive TinStatus where
  | absent
  | existsStatusOnly
  | unknown
  deriving DecidableEq, Repr

inductive CommencementTrigger where
  | notYet
  | firstSaleOccurred
  | regDocIssued30DayClock
  | unknown
  deriving DecidableEq, Repr

/-- Coordinated compliance lanes (non-linear: BIR timing is NOT gated behind every LGU permit). -/
inductive ComplianceLane where
  | namingLane
  | lguPremisesLane
  | birTaxLane
  | privacyLane
  deriving DecidableEq, Repr

def ComplianceLane.code : ComplianceLane → String
  | .namingLane => "naming"
  | .lguPremisesLane => "lgu_premises"
  | .birTaxLane => "bir_tax"
  | .privacyLane => "privacy"

/-- Tax regime classification with explicit `unknown` variant so ambiguous fact patterns
    never fabricate legal certainty. -/
inductive TaxRegimeResult where
  | opt8Percent
  | graduatedPlusPct
  | rcit20PlusPct
  | rcit25PlusPct
  | vatPlusGraduated
  | vatPlusRcit20
  | vatPlusRcit25
  | unknown (reason : String)
  deriving DecidableEq, Repr

def TaxRegimeResult.isUnknown : TaxRegimeResult → Bool
  | .unknown _ => true
  | _ => false

def TaxRegimeResult.code : TaxRegimeResult → String
  | .opt8Percent => "opt8Percent"
  | .graduatedPlusPct => "graduatedPlusPct"
  | .rcit20PlusPct => "rcit20PlusPct"
  | .rcit25PlusPct => "rcit25PlusPct"
  | .vatPlusGraduated => "vatPlusGraduated"
  | .vatPlusRcit20 => "vatPlusRcit20"
  | .vatPlusRcit25 => "vatPlusRcit25"
  | .unknown _ => "unknown"

/-- Hybrid jurisdiction scope: national remote vs. local LGU vs. local BIR RDO. -/
inductive JurisdictionScope where
  | nationalRemote
  | localLgu
  | localRdo
  deriving DecidableEq, Repr

/-- Bounded compliance preparation steps in this model. -/
inductive StepId where
  | dtiBn
  | secOpc
  | secCorp
  | lguLocalityUnresolved    -- Emitted when city or premises permission is unknown (Layer U)
  | lguBarangay
  | lguMayorsPermit
  | birCorPrimary            -- New BIR business registration (existingTin = absent)
  | birRecordUpdate          -- Existing TIN record update (existingTin = existsStatusOnly)
  | birTinStatusUnresolved   -- TIN status unknown (Layer U)
  | birAtpInvoicing
  | birVatRegistration
  | npcBaselineDpa
  | npcDpoRegistration
  | legacyBirArf500          -- Abolished under EOPT Act R.A. 11976 §34; must NEVER be scheduled
  | onlineBadgeOverdueTask   -- Suspended under RMC 113-2026 / 2026-10-26 BIR statement; must NEVER be overdue
  deriving DecidableEq, Repr

def StepId.code : StepId → String
  | .dtiBn => "dti_bn"
  | .secOpc => "sec_opc"
  | .secCorp => "sec_corp"
  | .lguLocalityUnresolved => "lgu_locality_unresolved"
  | .lguBarangay => "lgu_barangay"
  | .lguMayorsPermit => "lgu_mayors_permit"
  | .birCorPrimary => "bir_cor_primary"
  | .birRecordUpdate => "bir_record_update"
  | .birTinStatusUnresolved => "bir_tin_status_unresolved"
  | .birAtpInvoicing => "bir_atp_invoicing"
  | .birVatRegistration => "bir_vat_registration"
  | .npcBaselineDpa => "npc_baseline_dpa"
  | .npcDpoRegistration => "npc_dpo_registration"
  | .legacyBirArf500 => "legacy_bir_arf_500"
  | .onlineBadgeOverdueTask => "online_badge_overdue_task"

def StepId.lane : StepId → ComplianceLane
  | .dtiBn | .secOpc | .secCorp => .namingLane
  | .lguLocalityUnresolved | .lguBarangay | .lguMayorsPermit => .lguPremisesLane
  | .birCorPrimary | .birRecordUpdate | .birTinStatusUnresolved | .birAtpInvoicing
    | .birVatRegistration | .legacyBirArf500 | .onlineBadgeOverdueTask => .birTaxLane
  | .npcBaselineDpa | .npcDpoRegistration => .privacyLane

def StepId.sourceAnchor : StepId → SourceAnchor
  | .dtiBn => { citationId := "CIT-RA-863", layer := .lawRegulator, effectiveDate := none, status := .active }
  | .secOpc => { citationId := "CIT-RA-11232", layer := .lawRegulator, effectiveDate := some "2019-02-23", status := .active }
  | .secCorp => { citationId := "CIT-RA-11232", layer := .lawRegulator, effectiveDate := some "2019-02-23", status := .active }
  | .lguLocalityUnresolved => { citationId := "CIT-RA-7160", layer := .unresolved, effectiveDate := none, status := .unreviewed }
  | .lguBarangay => { citationId := "CIT-RA-7160", layer := .lawRegulator, effectiveDate := none, status := .active }
  | .lguMayorsPermit => { citationId := "CIT-RA-7160", layer := .lawRegulator, effectiveDate := none, status := .active }
  | .birCorPrimary => { citationId := "CIT-RMC-91-2024", layer := .lawRegulator, effectiveDate := none, status := .active }
  | .birRecordUpdate => { citationId := "CIT-RMC-91-2024", layer := .lawRegulator, effectiveDate := none, status := .active }
  | .birTinStatusUnresolved => { citationId := "CIT-RMC-91-2024", layer := .unresolved, effectiveDate := none, status := .unreviewed }
  | .birAtpInvoicing => { citationId := "CIT-RA-11976", layer := .lawRegulator, effectiveDate := some "2024-01-22", status := .active }
  | .birVatRegistration => { citationId := "CIT-RA-11976", layer := .lawRegulator, effectiveDate := some "2024-01-22", status := .active }
  | .npcBaselineDpa => { citationId := "CIT-RA-10173", layer := .lawRegulator, effectiveDate := some "2012-09-08", status := .active }
  | .npcDpoRegistration => { citationId := "CIT-NPC-2022-04", layer := .lawRegulator, effectiveDate := none, status := .unreviewed }
  | .legacyBirArf500 => { citationId := "CIT-BIR-ARF-500-LEGACY", layer := .lawRegulator, effectiveDate := some "2024-01-22", status := .superseded }
  | .onlineBadgeOverdueTask => { citationId := "CIT-RMC-113-2026", layer := .lawRegulator, effectiveDate := none, status := .suspended }

/-- Categorical / numeric facts (status flags only; zero PII). -/
structure FounderProfile where
  entity : EntityType
  annualGrossSalesPhp : Nat
  netTaxableIncomePhp : Nat
  totalAssetsExclLandPhp : Nat
  elects8Percent : Bool
  employees : Nat
  spiRecords : Nat
  highRiskCoreProcessing : Bool
  hasMixedOrCrossBorderAmbiguity : Bool
  locality : LocalityStatus := .resolved
  premisesUse : PremisesUseStatus := .allowed
  existingTin : TinStatus := .absent
  commencement : CommencementTrigger := .notYet
  deriving DecidableEq, Repr

/-- Statutory thresholds encoded for research demonstration (pending CPA verification). -/
def microThresholdPhp : Nat := 3000000
def vatThresholdPhp : Nat := 3000000
def createMsmeIncomeCapPhp : Nat := 5000000
def createMsmeAssetsCapPhp : Nat := 100000000
def npcEmployeeThreshold : Nat := 250
def npcSpiThreshold : Nat := 1000

/-- RR 8-2024: Micro taxpayer classification is strictly LESS THAN PHP 3,000,000
    (distinct from VAT and tax-election predicates). -/
def isMicroTaxpayer (p : FounderProfile) : Bool :=
  p.annualGrossSalesPhp < microThresholdPhp

def requiresVat (p : FounderProfile) : Bool :=
  p.annualGrossSalesPhp > vatThresholdPhp

def qualifiesCreateMsmeRcit (p : FounderProfile) : Bool :=
  p.netTaxableIncomePhp ≤ createMsmeIncomeCapPhp &&
  p.totalAssetsExclLandPhp ≤ createMsmeAssetsCapPhp

def npcSignal (employees spiRecords : Nat) (highRisk : Bool) : Bool :=
  employees ≥ npcEmployeeThreshold || spiRecords ≥ npcSpiThreshold || highRisk

def requiresNpcDpoRegistration (p : FounderProfile) : Bool :=
  npcSignal p.employees p.spiRecords p.highRiskCoreProcessing

/-- RMC 113-2026 / 2026-10-26 BIR statement: mandatory online registration-badge display
    and the October 31 deadline are suspended until further notice. -/
def onlineBadgeDisplayStatus : RuleStatus := .suspended

def emitsOverdueBadgeTask (status : RuleStatus) : Bool :=
  match status with
  | .active => true
  | .suspended | .superseded | .unreviewed => false

/-- True whenever any relevant factual prerequisite remains unresolved (`U`). -/
def hasUnresolvedRelevantFact (p : FounderProfile) : Bool :=
  p.locality != .resolved ||
  p.premisesUse != .allowed ||
  p.existingTin == .unknown ||
  p.commencement == .unknown ||
  p.hasMixedOrCrossBorderAmbiguity

/-- An unknown relevant fact can NEVER produce green preparation clearance. -/
def canEmitGreenClearance (p : FounderProfile) : Bool :=
  !hasUnresolvedRelevantFact p

/-- Bounded tax regime model grounded in NIRC, CREATE (R.A. 11534), and EOPT (R.A. 11976).
    Explicitly returns `.unknown` when mixed-income or cross-border ambiguity is flagged. -/
def classifyTaxRegime (p : FounderProfile) : TaxRegimeResult :=
  if p.hasMixedOrCrossBorderAmbiguity then
    .unknown "Mixed-income or cross-border facts require independent Philippine CPA / tax counsel review."
  else
    match p.entity with
    | .soleProp =>
      if requiresVat p then
        .vatPlusGraduated
      else if p.elects8Percent then
        .opt8Percent
      else
        .graduatedPlusPct
    | .opc | .corp =>
      if requiresVat p then
        if qualifiesCreateMsmeRcit p then .vatPlusRcit20 else .vatPlusRcit25
      else
        if qualifiesCreateMsmeRcit p then .rcit20PlusPct else .rcit25PlusPct

def entityRegStep : EntityType → StepId
  | .soleProp => .dtiBn
  | .opc => .secOpc
  | .corp => .secCorp

/-- Generates coordinated non-linear preparation lanes:
    1. Naming lane (DTI / SEC)
    2. LGU premises lane (unresolved if locality/premises unknown — never exports local example)
    3. BIR tax lane (NOT gated behind LGU permits per RMC 91-2024 Q3; existing TIN -> record update)
    4. Privacy lane (Day-1 DPA baseline + NPC Circular 2022-04 threshold) -/
def checklistFor (entity : EntityType) (locality : LocalityStatus) (premises : PremisesUseStatus)
    (tin : TinStatus) (vat npc : Bool) : List StepId :=
  let naming : List StepId := [entityRegStep entity]
  let lgu : List StepId :=
    if locality == .resolved && premises == .allowed then
      [.lguBarangay, .lguMayorsPermit]
    else
      [.lguLocalityUnresolved]
  let birBase : List StepId :=
    match tin with
    | .absent => [.birCorPrimary, .birAtpInvoicing]
    | .existsStatusOnly => [.birRecordUpdate, .birAtpInvoicing]
    | .unknown => [.birTinStatusUnresolved]
  let birWithVat := if vat then birBase ++ [.birVatRegistration] else birBase
  let privacy : List StepId :=
    if npc then [.npcBaselineDpa, .npcDpoRegistration] else [.npcBaselineDpa]
  naming ++ lgu ++ birWithVat ++ privacy

def generateChecklist (p : FounderProfile) : List StepId :=
  checklistFor p.entity p.locality p.premisesUse p.existingTin (requiresVat p)
    (requiresNpcDpoRegistration p)

/-- A single OR group, not a conjunction. These are model dependencies for preparation,
    not a claim that legislation prescribes checklist order. The unresolved track counts
    as a review topic only, never as evidence of registration. -/
def StepId.prerequisiteAlternatives : StepId → List StepId
  | .lguBarangay | .birCorPrimary | .birRecordUpdate | .birTinStatusUnresolved =>
    [.dtiBn, .secOpc, .secCorp]
  | .lguMayorsPermit => [.lguBarangay]
  | .birAtpInvoicing => [.birCorPrimary, .birRecordUpdate]
  | .birVatRegistration => [.birCorPrimary, .birRecordUpdate, .birTinStatusUnresolved]
  | .npcDpoRegistration => [.npcBaselineDpa]
  | _ => []

def hasBirTrack (seen : List StepId) : Bool :=
  StepId.birVatRegistration.prerequisiteAlternatives.any seen.contains

def prereqsSatisfied (seen : List StepId) (step : StepId) : Bool :=
  match step with
  | .legacyBirArf500 | .onlineBadgeOverdueTask => false
  | _ => step.prerequisiteAlternatives.isEmpty || step.prerequisiteAlternatives.any seen.contains

def checklistRespectsPrereqsAux (seen : List StepId) : List StepId → Bool
  | [] => true
  | s :: rest =>
    if prereqsSatisfied seen s then
      checklistRespectsPrereqsAux (s :: seen) rest
    else
      false

def checklistRespectsPrereqs (steps : List StepId) : Bool :=
  checklistRespectsPrereqsAux [] steps

/-- Three conduct indicators only, not a legal sufficiency test (CPRA Canon II §17, Canon III §43, BSP Cir. 1198). -/
structure EthicsFacts where
  allowsFeeSplitting : Bool
  allowsPaidFeaturedRank : Bool
  holdsEscrowOrPooledFunds : Bool
  deriving DecidableEq, Repr

def excludesListedConduct (f : EthicsFacts) : Bool :=
  !f.allowsFeeSplitting && !f.allowsPaidFeaturedRank && !f.holdsEscrowOrPooledFunds

end PhComplianceLean
