import OracleCli.Architecture
import Lean.Data.Json

/-! Stable module discovery. A listed module need not have an executable wire schema. -/
namespace OracleCli
open Lean PhComplianceLean PhPlatformPolicies.ProviderPolicies
open PhComplianceLean.Modules.StartupEmployerTriggers
open PhComplianceLean.Modules.SenaConciliation
open PhComplianceLean.Modules.NlrcComplaintCatalog
open UseCases

def platforms : List ProviderKind := [.paymongo, .xenditPh, .paddleMor, .appleDeveloper,
  .tiktokShop, .tiktokCreatorRewards, .grabFoodPh, .foodpandaPh]
def categories : List ProviderCategory := [.saasSubscription, .physicalGoods, .cookedFood]

def stepIds : List StepId := [.dtiBn, .secOpc, .secCorp, .lguLocalityUnresolved, .lguBarangay,
  .lguMayorsPermit, .birCorPrimary, .birRecordUpdate, .birTinStatusUnresolved, .birAtpInvoicing,
  .birVatRegistration, .npcBaselineDpa, .npcDpoRegistration, .legacyBirArf500, .onlineBadgeOverdueTask]

def employerRules : List EmployerRule := [.sss, .philHealth, .pagIbig, .compensationWithholding,
  .telecommutingFairTreatment, .withholdingLiability, .telecommutingScope, .doleNotice,
  .doleEstablishmentCoverage, .disputedControl, .foreignEmployerOfRecord, .implementingCirculars,
  .noReportedEmployees]

structure Entry where
  moduleId : String
  indexRef : Option Nat
  leanModule : String
  schemaVersion : Option Nat
  citationIds : List String

def core : Entry := ⟨"ph.registration.core", some 1, "PhComplianceLean.Registration", some 2,
  ((stepIds.map StepId.sourceAnchor ++ [Registration.microAnchor, Registration.corporateAnchor,
    Registration.electionAnchor]).map SourceAnchor.citationId).eraseDups⟩

def labor : Entry := ⟨"ph.index7.labor", some 7, "PhComplianceLean.Modules.StartupEmployerTriggers",
  some 1, employerRules.map (·.sourceAnchor.citationId)⟩

def policy : Entry := ⟨"platform.policies.v1", none, "PhPlatformPolicies.ProviderPolicies",
  some 1, platforms.map (·.sourceAnchor.citationId)⟩

def library (id name : String) (ids : List String) : Entry :=
  ⟨"ph.index1." ++ id, some 1, "PhComplianceLean.Modules." ++ name, none, ids⟩

def senaLibrary : Entry := ⟨"ph.index7.senaConciliation", some 7,
  "PhComplianceLean.Modules.SenaConciliation", none,
  (allSenaRules.map (·.sourceAnchor.citationId)).eraseDups.mergeSort⟩

def nlrcLibrary : Entry := ⟨"ph.index7.nlrcComplaintCatalog", some 7,
  "PhComplianceLean.Modules.NlrcComplaintCatalog", none,
  (allNlrcRules.map (·.sourceAnchor.citationId)).eraseDups.mergeSort⟩

def entries : List Entry := [core,
  library "aiGovernancePrivacy" "AiGovernancePrivacy"
    ["CIT-AI-VERTICAL-SECTOR-U", "CIT-NPC-2022-04", "CIT-NPC-2024-04", "CIT-RA-10173"],
  library "bspPaymentBoundaries" "BspPaymentBoundaries"
    ["CIT-BSP-1049", "CIT-BSP-1166", "CIT-BSP-1198", "CIT-RA-11127"],
  library "clickwrapAssent" "ClickwrapAssent"
    ["CIT-RA-8792", "CIT-RA-8792-SEC7C-NOTARIAL-U"],
  library "dataBreachCrossBorder" "DataBreachCrossBorder"
    ["CIT-NPC-ADV-18-01", "CIT-RA-10173", "CIT-RA-10173-IRR"],
  library "dataPrivacyRoles" "DataPrivacyRoles"
    ["CIT-NPC-2020-03", "CIT-RA-10173", "CIT-RA-10173-IRR-20-44"],
  library "digitalServicesVat" "DigitalServicesVat"
    ["CIT-RA-12023", "CIT-RMC-47-2025", "CIT-RR-3-2025"],
  library "electronicInvoicing" "ElectronicInvoicing"
    ["CIT-RMC-98-2026", "CIT-RR-26-2025"],
  library "evidenceReuse" "EvidenceReuse"
    ["CIT-DTI-BNRS-FAQ", "CIT-PD-856-IRR", "CIT-RA-7160"],
  library "internetTransactions" "InternetTransactions"
    ["CIT-RA-11967", "CIT-RA-7394-ART50"],
  library "marketplaceWithholding" "MarketplaceWithholding"
    ["CIT-RMC-8-2024", "CIT-RR-16-2023"],
  library "opcForeignIncome" "OpcForeignIncome"
    ["CIT-IRS-FORM-5472", "CIT-NIRC-23A", "CIT-RA-11232-OPC-LIMITS"],
  library "posAccreditation" "PosAccreditation"
    ["CIT-BIR-CHARTER-2026-ITEM25", "CIT-BIR-EIS-ADVISORY-2026-09-14", "CIT-BIR-RMC-110-2026",
     "CIT-RMO-24-2023", "CIT-RR-6-2022"],
  library "softwareIpLiability" "SoftwareIpLiability"
    ["CIT-IPOPHL-MC-2023-001", "CIT-RA-10372-8-9", "CIT-RA-386-6-1306-2034", "CIT-RA-8293-DAU",
     "CIT-RA-8293-MARKS", "CIT-RA-8293-SOFTWARE", "CIT-RA-8491-FLAG", "CIT-SOFTWARE-IP-REVIEW-U",
     "CIT-TRAIN-79-264B"],
  labor, senaLibrary, nlrcLibrary, policy]

structure ScenarioEntry where
  scenarioId : String
  indexRef : Nat
  leanModule : String
  schemaVersion : Nat
  syntheticReviewOnly : Bool
  citationIds : List String

def businessRegistrationScenario : ScenarioEntry :=
  ⟨BusinessRegistration.scenarioId, 1, BusinessRegistration.leanModule,
   BusinessRegistration.schemaVersion, false, BusinessRegistration.scenarioCitationIds⟩

def dismissalSenaScenario : ScenarioEntry :=
  ⟨DismissalSenaPrep.scenarioId, 7, DismissalSenaPrep.leanModule,
   DismissalSenaPrep.schemaVersion, true, DismissalSenaPrep.scenarioCitationIds⟩

def nlrcLaborComplaintScenario : ScenarioEntry :=
  ⟨NlrcLaborComplaint.scenarioId, 7, NlrcLaborComplaint.leanModule,
   NlrcLaborComplaint.schemaVersion, true, NlrcLaborComplaint.scenarioCitationIds⟩

def scenarioEntries : List ScenarioEntry :=
  [businessRegistrationScenario, dismissalSenaScenario, nlrcLaborComplaintScenario]

structure ComplaintCatalogEntry where
  catalogId : String
  indexRef : Nat
  coverageStatus : String
  scenarioId : Option String
  leanModule : String
  coverageRationale : String
  citationIds : List String
  syntheticReviewOnly : Bool

private def nlrcRuleCits (rs : List NlrcRule) : List String :=
  (rs.map (·.sourceAnchor.citationId)).eraseDups.mergeSort

def complaintCatalogEntries : List ComplaintCatalogEntry :=
  [{ catalogId := "nlrc.catalog.illegal_dismissal_suspension"
     indexRef := 7
     coverageStatus := "executable"
     scenarioId := some NlrcLaborComplaint.scenarioId
     leanModule := NlrcLaborComplaint.leanModule
     coverageRationale := "Bounded synthetic/review-only private-general dismissal, constructive dismissal, and suspension preparation flow with SEnA pre-docketing and verified-complaint boundaries."
     citationIds := nlrcRuleCits [.laJurisdiction, .terminationCauses, .senaStatutory, .doleSenaIrr, .nlrcRules2025, .workerControlU, .meritsOutOfScopeU]
     syntheticReviewOnly := true },
   { catalogId := "nlrc.catalog.wages_benefits_money_claims"
     indexRef := 7
     coverageStatus := "executable"
     scenarioId := some NlrcLaborComplaint.scenarioId
     leanModule := NlrcLaborComplaint.leanModule
     coverageRationale := "Bounded synthetic/review-only wages, 13th-month pay, and statutory money-claim intake screening DOLE Art. 128/129 vs. NLRC Art. 224 boundaries without computing amounts or deadlines."
     citationIds := nlrcRuleCits [.laJurisdiction, .doleVisitorial, .doleSmallClaims, .wagesContracting, .thirteenthMonth, .doleNlrcBoundary, .prescriptionBoundary]
     syntheticReviewOnly := true },
   { catalogId := "nlrc.catalog.final_pay_coe_deductions"
     indexRef := 7
     coverageStatus := "executable"
     scenarioId := some NlrcLaborComplaint.scenarioId
     leanModule := NlrcLaborComplaint.leanModule
     coverageRationale := "Bounded synthetic/review-only final pay, Certificate of Employment (COE), and illegal-deduction intake with pending primary PDF verification markers."
     citationIds := nlrcRuleCits [.laJurisdiction, .wagesContracting, .doleContractingFinalPay, .senaStatutory, .doleSenaIrr]
     syntheticReviewOnly := true },
   { catalogId := "nlrc.catalog.settlement_quitclaim_enforcement"
     indexRef := 7
     coverageStatus := "executable"
     scenarioId := some NlrcLaborComplaint.scenarioId
     leanModule := NlrcLaborComplaint.leanModule
     coverageRationale := "Bounded synthetic/review-only compromise agreement, quitclaim review, and post-decision appeal/execution checklist without deciding validity or deadlines."
     citationIds := nlrcRuleCits [.compromiseBar, .quitclaimBoundary, .appealExecution, .senaStatutory, .nlrcRules2025]
     syntheticReviewOnly := true },
   { catalogId := "nlrc.catalog.mixed_claims_and_forum_boundaries"
     indexRef := 7
     coverageStatus := "executable"
     scenarioId := some NlrcLaborComplaint.scenarioId
     leanModule := NlrcLaborComplaint.leanModule
     coverageRationale := "Bounded synthetic/review-only multi-claim intake preserving wrong-forum, corporate-officer, public-sector CSC, and non-EER civil carve-out warnings without selecting a forum."
     citationIds := nlrcRuleCits [.laJurisdiction, .doleVisitorial, .doleSmallClaims, .doleNlrcBoundary, .corpOfficerBoundary, .senaExclusionU, .meritsOutOfScopeU]
     syntheticReviewOnly := true },
   { catalogId := "nlrc.catalog.ulp_union_cba_strike"
     indexRef := 7
     coverageStatus := "review_queue"
     scenarioId := none
     leanModule := "PhComplianceLean.Modules.NlrcComplaintCatalog"
     coverageRationale := "Deferred to review queue: Title VII-A Book V CBA/Voluntary Arbitration, BLR inter/intra-union conflicts, ULP, and strike/lockout jurisdiction require dedicated statutory modeling and Tier 1 IBP counsel review."
     citationIds := nlrcRuleCits [.blrUnion, .ulpBoundary, .cbaVaBoundary, .strikeLockoutBoundary, .senaExclusionU]
     syntheticReviewOnly := true },
   { catalogId := "nlrc.catalog.ofw_seafarer_migrant"
     indexRef := 7
     coverageStatus := "review_queue"
     scenarioId := none
     leanModule := "PhComplianceLean.Modules.NlrcComplaintCatalog"
     coverageRationale := "Deferred to review queue: R.A. 8042/10022/11641 DMW-vs-NLRC jurisdictional split and post-Nov 11, 2026 SC En Banc Matula (G.R. No. 278986) hold on R.A. 12021 seafarer disputes require separate primary verification and Tier 1 counsel review."
     citationIds := nlrcRuleCits [.ofwSplit, .seafarerHold, .senaExclusionU]
     syntheticReviewOnly := true },
   { catalogId := "nlrc.catalog.kasambahay_domestic"
     indexRef := 7
     coverageStatus := "review_queue"
     scenarioId := none
     leanModule := "PhComplianceLean.Modules.NlrcComplaintCatalog"
     coverageRationale := "Deferred to review queue: R.A. 10361 Sec. 37 domestic-worker routing to DOLE Regional Office remains held pending primary IRR Rule XI PDF retrieval and harmonization review."
     citationIds := nlrcRuleCits [.kasambahayBoundary, .senaExclusionU]
     syntheticReviewOnly := true }]

def ComplaintCatalogEntry.fields (c : ComplaintCatalogEntry) : List (String × Json) :=
  [("catalogId", toJson c.catalogId), ("indexRef", toJson c.indexRef),
   ("coverageStatus", toJson c.coverageStatus), ("scenarioId", toJson c.scenarioId),
   ("leanModule", toJson c.leanModule), ("coverageRationale", toJson c.coverageRationale),
   ("citationIds", toJson c.citationIds), ("syntheticReviewOnly", toJson c.syntheticReviewOnly),
   ("reviewStatus", toJson "unreviewed"), ("evidenceTier", toJson "Tier 2")]

def ScenarioEntry.fields (s : ScenarioEntry) : List (String × Json) :=
  [("scenarioId", toJson s.scenarioId), ("indexRef", toJson s.indexRef),
   ("kind", toJson "statutory_scenario"), ("leanModule", toJson s.leanModule),
   ("schemaVersion", toJson s.schemaVersion), ("oracleSupported", toJson true),
   ("syntheticReviewOnly", toJson s.syntheticReviewOnly), ("citationIds", toJson s.citationIds),
   ("reviewStatus", toJson "unreviewed"), ("evidenceTier", toJson "Tier 2")]

def Entry.fields (e : Entry) : List (String × Json) :=
  [("moduleId", toJson e.moduleId), ("indexRef", toJson e.indexRef),
   ("kind", toJson (if e.indexRef.isSome then "statutory" else "platform_policy")),
   ("leanModule", toJson e.leanModule), ("schemaVersion", toJson e.schemaVersion),
   ("oracleSupported", toJson e.schemaVersion.isSome), ("citationIds", toJson e.citationIds),
   ("reviewStatus", toJson "unreviewed"), ("evidenceTier", toJson "Tier 2")]

def platformMetadata (k : ProviderKind) : Json :=
  let a := k.sourceAnchor
  Json.mkObj [("id", toJson k.code), ("citationId", toJson a.citationId),
    ("layer", toJson a.layer.code), ("ruleStatus", toJson a.status.code),
    ("effectiveDate", toJson a.effectiveDate)]

/-- Source-controlled wire revision; never derives from local Git state or wall time. -/
def contractRevision : String := "public-oracles-v1.2"

def manifest : Json := Json.mkObj [("manifestVersion", toJson 1),
  ("contractRevision", toJson contractRevision),
  ("scenarioContractRevision", toJson scenarioContractRevision),
  ("rulesRevision", toJson rulesRevision),
  ("modules", toJson (entries.map fun e => Json.mkObj (e.fields ++
    if e.moduleId == policy.moduleId then
      [("platforms", toJson (platforms.map platformMetadata)),
       ("categories", toJson (categories.map ProviderCategory.code))]
    else []))),
  ("scenarios", toJson (scenarioEntries.map fun s => Json.mkObj s.fields)),
  ("complaintCatalog", toJson (complaintCatalogEntries.map fun c => Json.mkObj c.fields))]

end OracleCli
