import OracleCli.Manifest

/-! Closed, flat schemas. Integer tokens only; reject duplicate decoded keys before insertion. -/
namespace OracleCli
open Lean PhComplianceLean PhPlatformPolicies.ProviderPolicies
open PhComplianceLean.Modules.StartupEmployerTriggers
open PhComplianceLean.Modules.SenaConciliation
open PhComplianceLean.Modules.NlrcComplaintCatalog

namespace Input
open Std.Internal.Parsec Std.Internal.Parsec.String

partial def unsignedNatRest (acc : Nat) : Parser Nat := do
  match ← peek? with
  | some c =>
    if '0' ≤ c && c ≤ '9' then
      skip
      unsignedNatRest (acc * 10 + (c.toNat - '0'.toNat))
    else if c == '.' || c == 'e' || c == 'E' then
      fail "non-integer number"
    else
      return acc
  | none => return acc

/-- Strict unsigned decimal integer: `"0"` (not followed by a digit, `.` or exponent)
    or `[1-9][0-9]*` (not followed by `.` or exponent). Rejects `00`, `01`, `-0`, `-1`, `.0`, `e0`. -/
def unsignedNat : Parser Nat := do
  let c ← peek!
  if c == '0' then
    skip
    match ← peek? with
    | some next =>
      if ('0' ≤ next && next ≤ '9') || next == '.' || next == 'e' || next == 'E' then
        fail "invalid unsigned integer"
      else
        return 0
    | none => return 0
  else if '1' ≤ c && c ≤ '9' then
    skip
    unsignedNatRest (c.toNat - '0'.toNat)
  else
    fail "expected unsigned integer"

def scalar : Parser Json := do
  match ← peek! with
  | '"' => skip; return .str (← Json.Parser.str)
  | 't' => skipString "true"; return .bool true
  | 'f' => skipString "false"; return .bool false
  | _ => return toJson (← unsignedNat)

def fields : Nat → List (String × Json) → Parser Json
  | 0, _ => fail "too many fields"
  | fuel + 1, acc => do
    ws; skipString "\""
    let key ← Json.Parser.str
    if acc.any (·.1 == key) then fail "duplicate key"
    ws; skipString ":"; ws
    let acc := (key, ← scalar) :: acc
    ws
    match ← any with
    | '}' => ws; eof; return Json.mkObj acc
    | ',' => fields fuel acc
    | _ => fail "invalid separator"

def parse (s : String) : Except String Json :=
  Parser.run (do ws; skipString "{"; fields 32 []) s

end Input

abbrev Decode := Except String

def check (j : Json) (e : Entry) (factCount : Nat) : Decode Unit := do
  unless (← j.getObj?).size == factCount + 1 do throw "invalid schema"
  unless some (← (← j.getObjVal? "schemaVersion").getNat?) == e.schemaVersion do
    throw "unsupported version"

def natField (j : Json) (key : String) : Decode Nat := do (← j.getObjVal? key).getNat?
def boolField (j : Json) (key : String) : Decode Bool := do (← j.getObjVal? key).getBool?
def enumField {α : Type} (j : Json) (key : String) (read : String → Option α) : Decode α := do
  let some a := read (← (← j.getObjVal? key).getStr?) | throw "invalid enum"
  return a

def decodeRegistrationFacts (j : Json) : Decode Registration.Facts := do
  let sales ← j.getObjVal? "annualGrossSalesPhp"
  let annualGrossSalesPhp ← match sales with
    | .str "unknown" => pure Registration.Sales.unknown
    | _ => pure (Registration.Sales.known (← sales.getNat?))
  return {
    entity := ← enumField j "entity" Oracle.parseEntity
    annualGrossSalesPhp
    netTaxableIncomePhp := ← natField j "netTaxableIncomePhp"
    totalAssetsExclLandPhp := ← natField j "totalAssetsExclLandPhp"
    elects8Percent := ← boolField j "elects8Percent"
    employees := ← natField j "employees"
    spiRecords := ← natField j "spiRecords"
    highRiskCoreProcessing := ← boolField j "highRiskCoreProcessing"
    hasMixedOrCrossBorderAmbiguity := ← boolField j "hasMixedOrCrossBorderAmbiguity"
    locality := ← enumField j "locality" fun s =>
      if s == "notApplicable" then some .notApplicable else Oracle.parseLocality s
    premisesUse := ← enumField j "premisesUse" fun s =>
      if s == "notApplicable" then some .notApplicable else Oracle.parsePremises s
    existingTin := ← enumField j "existingTin" Oracle.parseTin
    commencement := ← enumField j "commencement" Oracle.parseCommencement }

def decodeCore (j : Json) : Decode Registration.Facts := do
  check j core 13
  decodeRegistrationFacts j

def decodeLabor (j : Json) : Decode (WorkforceProfile × EmployerContext) := do
  check j labor 6
  return ({ phEmployees := ← natField j "phEmployees"
            usesRemoteWork := ← boolField j "usesRemoteWork"
            hasIndependentContractors := ← boolField j "hasIndependentContractors"
            contractorControlDisputed := ← boolField j "contractorControlDisputed" },
          { foreignEmployerOfRecord := ← boolField j "foreignEmployerOfRecord"
            unverifiedImplementingCirculars := ← boolField j "unverifiedImplementingCirculars" })

def decodePolicy (j : Json) : Decode ProviderEvalInput := do
  check j policy 9
  return {
    provider := ← enumField j "provider" fun s => platforms.find? (·.code == s)
    category := ← enumField j "category" fun s => categories.find? (·.code == s)
    entity := ← enumField j "entity" Oracle.parseEntity
    hasDti := ← boolField j "hasDti"
    hasBir2303 := ← boolField j "hasBir2303"
    hasOwnerId := ← boolField j "hasOwnerId"
    hasSeparateLegalEntity := ← boolField j "hasSeparateLegalEntity"
    accountVerified := ← boolField j "accountVerified"
    isActivated := ← boolField j "isActivated" }

def checkScenario (j : Json) (s : ScenarioEntry) (factCount : Nat) : Decode Unit := do
  unless (← j.getObj?).size == factCount + 1 do throw "invalid schema"
  unless (← (← j.getObjVal? "schemaVersion").getNat?) == s.schemaVersion do
    throw "unsupported version"

def parseSenaStage : String → Option SenaStage
  | "notSubmitted" => some .notSubmitted
  | "submittedAwaitingValidation" => some .submittedAwaitingValidation
  | "conferenceScheduled" => some .conferenceScheduled
  | "referralIssued" => some .referralIssued
  | "unknown" => some .unknown
  | _ => none

def parseWorkerClassification : String → Option WorkerClassificationInput
  | "reportedEmployee" => some .reportedEmployee
  | "disputedOrUncertain" => some .disputedOrUncertain
  | "unknown" => some .unknown
  | _ => none

def decodeBusinessRegistrationScenario (j : Json) : Decode Registration.Facts := do
  checkScenario j businessRegistrationScenario 13
  decodeRegistrationFacts j

def decodeDismissalSenaScenario (j : Json) : Decode SenaFacts := do
  checkScenario j dismissalSenaScenario 7
  return {
    stage := ← enumField j "stage" parseSenaStage
    referralRequested := ← boolField j "referralRequested"
    classification := ← enumField j "classification" parseWorkerClassification
    hasDismissalConcern := ← boolField j "hasDismissalConcern"
    hasPayOrFinalPayConcern := ← boolField j "hasPayOrFinalPayConcern"
    hasExclusionOrCbaFlag := ← boolField j "hasExclusionOrCbaFlag"
    hasOptionalEvidenceNotes := ← boolField j "hasOptionalEvidenceNotes" }

def parseNlrcClassification : String → Option NlrcClassification
  | "reportedEmployee" => some .reportedEmployee
  | "disputedOrUncertain" => some .disputedOrUncertain
  | "contractorOrAgency" => some .contractorOrAgency
  | "unknown" => some .unknown
  | _ => none

def parseEerContinuity : String → Option EerContinuity
  | "active" => some .active
  | "severed" => some .severed
  | "unknown" => some .unknown
  | _ => none

def parseMoneyClaimBand : String → Option MoneyClaimBand
  | "none" => some .none
  | "upTo5000" => some .upTo5000
  | "above5000" => some .above5000
  | "unknown" => some .unknown
  | _ => none

def parseSpecialRegime : String → Option SpecialRegime
  | "privateGeneral" => some .privateGeneral
  | "cbaOrUnionOrStrike" => some .cbaOrUnionOrStrike
  | "ofwOrSeafarer" => some .ofwOrSeafarer
  | "kasambahay" => some .kasambahay
  | "publicSectorCsc" => some .publicSectorCsc
  | "corporateOfficer" => some .corporateOfficer
  | "nonEerCivil" => some .nonEerCivil
  | "unknown" => some .unknown
  | _ => none

def parseComplaintStage : String → Option ComplaintStage
  | "notSubmitted" => some .notSubmitted
  | "senaSubmittedAwaitingValidation" => some .senaSubmittedAwaitingValidation
  | "senaConferenceScheduled" => some .senaConferenceScheduled
  | "senaReferralIssued" => some .senaReferralIssued
  | "nlrcDocketedOrPending" => some .nlrcDocketedOrPending
  | "postDecisionOrExecution" => some .postDecisionOrExecution
  | "unknown" => some .unknown
  | _ => none

def parseProceduralDisposition : String → Option ProceduralDisposition
  | "openOrPending" => some .openOrPending
  | "settled" => some .settled
  | "nonSettled" => some .nonSettled
  | "withdrawnOrDismissed" => some .withdrawnOrDismissed
  | "unknown" => some .unknown
  | _ => none

def parseReferralPosture : String → Option ReferralPosture
  | "none" => some .none
  | "requestedByParty" => some .requestedByParty
  | "issuedByOfficer" => some .issuedByOfficer
  | "unknown" => some .unknown
  | _ => none

def decodeNlrcLaborComplaintScenario (j : Json) : Decode NlrcComplaintFacts := do
  checkScenario j nlrcLaborComplaintScenario 18
  return {
    claimDismissalOrSuspension := ← boolField j "claimDismissalOrSuspension"
    claimWagesOrBenefits := ← boolField j "claimWagesOrBenefits"
    claimFinalPayOrCoe := ← boolField j "claimFinalPayOrCoe"
    claimIllegalDeduction := ← boolField j "claimIllegalDeduction"
    claimSettlementBreachOrQuitclaim := ← boolField j "claimSettlementBreachOrQuitclaim"
    claimMissingContributions := ← boolField j "claimMissingContributions"
    remedyReinstatement := ← boolField j "remedyReinstatement"
    remedyMoneyOrBackwages := ← boolField j "remedyMoneyOrBackwages"
    remedyEnforcementOrRecords := ← boolField j "remedyEnforcementOrRecords"
    classification := ← enumField j "classification" parseNlrcClassification
    employmentRelationshipActive := ← enumField j "employmentRelationshipActive" parseEerContinuity
    moneyClaimBand := ← enumField j "moneyClaimBand" parseMoneyClaimBand
    specialRegime := ← enumField j "specialRegime" parseSpecialRegime
    stage := ← enumField j "stage" parseComplaintStage
    disposition := ← enumField j "disposition" parseProceduralDisposition
    referral := ← enumField j "referral" parseReferralPosture
    hasOptionalEvidenceNotes := ← boolField j "hasOptionalEvidenceNotes"
    hasUrgentOshOrExclusionFlag := ← boolField j "hasUrgentOshOrExclusionFlag" }

end OracleCli
