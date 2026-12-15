/-!
  PhComplianceLean.Model

  DISCLAIMER: Experimental operational research model only — NOT official Philippine law,
  NOT legal or tax advice, and NOT reviewed by independent Philippine counsel or a CPA.
  Formal proofs establish internal consistency with this model only.
-/
namespace PhComplianceLean

/-- Evidence layer taxonomy separating statutory rules from mutable provider policy and unknowns. -/
inductive EvidenceLayer where
  | lawRegulator      -- L: statute / regulator rule (pending professional interpretation)
  | providerPolicy    -- P: mutable private provider policy (never a legal exemption)
  | localExample      -- E: named local LGU illustration (never exported nationwide)
  | syntheticAssume   -- A: synthetic fixture assumption
  | unresolved        -- U: missing fact or open judgment
  deriving DecidableEq, Repr

/-- Philippine business entity types in the bounded digital-business vertical slice. -/
inductive EntityType where
  | soleProp
  | opc
  | corp
  deriving DecidableEq, Repr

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

/-- Bounded compliance preparation steps in the synthetic vertical slice. -/
inductive StepId where
  | dtiBn
  | secOpc
  | secCorp
  | lguBarangay
  | lguMayorsPermit
  | birCorPrimary
  | birAtpInvoicing
  | birVatRegistration
  | npcBaselineDpa
  | npcDpoRegistration
  | gatewayKybReady
  | legacyBirArf500  -- Abolished under EOPT Act R.A. 11976 §34; must NEVER be scheduled
  deriving DecidableEq, Repr

def StepId.code : StepId → String
  | .dtiBn => "dti_bn"
  | .secOpc => "sec_opc"
  | .secCorp => "sec_corp"
  | .lguBarangay => "lgu_barangay"
  | .lguMayorsPermit => "lgu_mayors_permit"
  | .birCorPrimary => "bir_cor_primary"
  | .birAtpInvoicing => "bir_atp_invoicing"
  | .birVatRegistration => "bir_vat_registration"
  | .npcBaselineDpa => "npc_baseline_dpa"
  | .npcDpoRegistration => "npc_dpo_registration"
  | .gatewayKybReady => "gateway_kyb_ready"
  | .legacyBirArf500 => "legacy_bir_arf_500"

/-- Categorical / numeric synthetic profile (status flags only; zero PII). -/
structure FounderProfile where
  entity : EntityType
  annualGrossSalesPhp : Nat
  netTaxableIncomePhp : Nat
  totalAssetsExclLandPhp : Nat
  elects8Percent : Bool
  employees : Nat
  spiRecords : Nat
  highRiskCoreProcessing : Bool
  needsPhGatewayKyb : Bool
  hasMixedOrCrossBorderAmbiguity : Bool
  deriving DecidableEq, Repr

/-- Statutory thresholds encoded for research demonstration (pending CPA verification). -/
def vatThresholdPhp : Nat := 3000000
def createMsmeIncomeCapPhp : Nat := 5000000
def createMsmeAssetsCapPhp : Nat := 100000000
def npcEmployeeThreshold : Nat := 250
def npcSpiThreshold : Nat := 1000

def requiresVat (p : FounderProfile) : Bool :=
  p.annualGrossSalesPhp > vatThresholdPhp

def qualifiesCreateMsmeRcit (p : FounderProfile) : Bool :=
  p.netTaxableIncomePhp ≤ createMsmeIncomeCapPhp &&
  p.totalAssetsExclLandPhp ≤ createMsmeAssetsCapPhp

def requiresNpcDpoRegistration (p : FounderProfile) : Bool :=
  p.employees ≥ npcEmployeeThreshold ||
  p.spiRecords ≥ npcSpiThreshold ||
  p.highRiskCoreProcessing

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

/-- Generates a topologically ordered synthetic preparation checklist. -/
def generateChecklist (p : FounderProfile) : List StepId :=
  let base : List StepId := [
    entityRegStep p.entity,
    .lguBarangay,
    .lguMayorsPermit,
    .birCorPrimary,
    .birAtpInvoicing
  ]
  let withVat := if requiresVat p then base ++ [.birVatRegistration] else base
  let withNpcBase := withVat ++ [.npcBaselineDpa]
  let withNpcReg := if requiresNpcDpoRegistration p then withNpcBase ++ [.npcDpoRegistration] else withNpcBase
  if p.needsPhGatewayKyb then withNpcReg ++ [.gatewayKybReady] else withNpcReg

/-- Prerequisite predicate checking whether earlier steps `seen` satisfy `step`. -/
def prereqsSatisfied (seen : List StepId) (step : StepId) : Bool :=
  let hasEntity := seen.contains .dtiBn || seen.contains .secOpc || seen.contains .secCorp
  match step with
  | .dtiBn => true
  | .secOpc => true
  | .secCorp => true
  | .lguBarangay => hasEntity
  | .lguMayorsPermit => seen.contains .lguBarangay
  | .birCorPrimary => hasEntity
  | .birAtpInvoicing => seen.contains .birCorPrimary
  | .birVatRegistration => seen.contains .birCorPrimary
  | .npcBaselineDpa => true
  | .npcDpoRegistration => seen.contains .npcBaselineDpa
  | .gatewayKybReady => seen.contains .birCorPrimary && seen.contains .lguMayorsPermit
  | .legacyBirArf500 => false

def checklistRespectsPrereqsAux (seen : List StepId) : List StepId → Bool
  | [] => true
  | s :: rest =>
    if prereqsSatisfied seen s then
      checklistRespectsPrereqsAux (s :: seen) rest
    else
      false

def checklistRespectsPrereqs (steps : List StepId) : Bool :=
  checklistRespectsPrereqsAux [] steps

/-- Platform ethics & payment-rail guardrail model (CPRA Canon II §17, Canon III §43, BSP Cir. 1198). -/
structure PlatformFeatureFlags where
  allowsFeeSplitting : Bool
  allowsPaidFeaturedRank : Bool
  holdsEscrowOrPooledFunds : Bool
  deriving DecidableEq, Repr

def platformGuardrailsPass (f : PlatformFeatureFlags) : Bool :=
  !f.allowsFeeSplitting && !f.allowsPaidFeaturedRank && !f.holdsEscrowOrPooledFunds

/-- Documentation firewall & primary-source citation graph models. -/
inductive CitationStatus where
  | active
  | superseded
  deriving DecidableEq, Repr

structure CitationEntry where
  id : String
  docSlug : String
  headingAnchor : String
  status : CitationStatus
  deriving DecidableEq, Repr

structure ResearchDoc where
  slug : String
  isPublic : Bool
  anchors : List String
  citedIds : List String
  reviewedBy : Option String
  claimsCounselVerified : Bool
  deriving DecidableEq, Repr

def findCitation (reg : List CitationEntry) (cid : String) : Option CitationEntry :=
  reg.find? (fun c => c.id == cid)

def findDoc (docs : List ResearchDoc) (slug : String) : Option ResearchDoc :=
  docs.find? (fun d => d.slug == slug)

def firewallPasses (published : List ResearchDoc) : Bool :=
  published.all (fun d => d.isPublic)

def citationsPass (reg : List CitationEntry) (published : List ResearchDoc) : Bool :=
  published.all fun doc =>
    doc.citedIds.all fun cid =>
      match findCitation reg cid with
      | none => false
      | some c =>
        c.status == .active &&
        match findDoc published c.docSlug with
        | none => false
        | some targetDoc => targetDoc.isPublic && targetDoc.anchors.contains c.headingAnchor

def reviewAttributionHonest (published : List ResearchDoc) : Bool :=
  published.all fun doc =>
    match doc.reviewedBy with
    | none => !doc.claimsCounselVerified
    | some _ => true

end PhComplianceLean
