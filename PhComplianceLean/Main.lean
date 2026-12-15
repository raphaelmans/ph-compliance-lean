import PhComplianceLean

/-!
  PhComplianceLean.Main
  Deterministic executable evaluator & Seam A oracle for `@anomaly/tear/pbt` differential testing.

  Modes:
    1. `lake exe ph_compliance_lean` — evaluate built-in synthetic benchmark profiles.
    2. `lake exe ph_compliance_lean --eval <14 fields>` — evaluate one synthetic profile vector.
    3. `lake exe ph_compliance_lean --eval-stdin` — batch-evaluate newline-delimited vectors (NDJSON).

  14-field vector format (space-separated):
    entity(soleProp|opc|corp) salesPhp netIncomePhp assetsPhp elects8(true|false) employees
    spiRecords highRisk(true|false) needsKyb(true|false) ambiguous(true|false)
    locality(resolved|unknown) premises(allowed|unknown) tin(absent|existsStatusOnly|unknown)
    commencement(notYet|firstSaleOccurred|regDocIssued30DayClock|unknown)

  DISCLAIMER: Experimental R&D output only — NOT legal or tax advice.
-/
open PhComplianceLean
open PhComplianceLean.Checks

def syntheticProfiles : List (String × FounderProfile) := [
  ("synthetic_demo_ph_digital_01", {
    entity := .soleProp, annualGrossSalesPhp := 1200000, netTaxableIncomePhp := 800000,
    totalAssetsExclLandPhp := 500000, elects8Percent := true, employees := 0, spiRecords := 0,
    highRiskCoreProcessing := false, needsPhGatewayKyb := true, hasMixedOrCrossBorderAmbiguity := false,
    locality := .unknown, premisesUse := .unknown, existingTin := .existsStatusOnly, commencement := .notYet
  }),
  ("synthetic_exact_3m_boundary", {
    entity := .soleProp, annualGrossSalesPhp := 3000000, netTaxableIncomePhp := 1500000,
    totalAssetsExclLandPhp := 1000000, elects8Percent := true, employees := 2, spiRecords := 100,
    highRiskCoreProcessing := false, needsPhGatewayKyb := true, hasMixedOrCrossBorderAmbiguity := false,
    locality := .resolved, premisesUse := .allowed, existingTin := .absent, commencement := .notYet
  }),
  ("synthetic_opc_under_3m_tries_8pct", {
    entity := .opc, annualGrossSalesPhp := 2400000, netTaxableIncomePhp := 1400000,
    totalAssetsExclLandPhp := 2000000, elects8Percent := true, employees := 5, spiRecords := 1200,
    highRiskCoreProcessing := false, needsPhGatewayKyb := true, hasMixedOrCrossBorderAmbiguity := false,
    locality := .resolved, premisesUse := .allowed, existingTin := .absent, commencement := .regDocIssued30DayClock
  }),
  ("synthetic_corp_over_3m_high_risk", {
    entity := .corp, annualGrossSalesPhp := 18000000, netTaxableIncomePhp := 6500000,
    totalAssetsExclLandPhp := 25000000, elects8Percent := false, employees := 35, spiRecords := 5000,
    highRiskCoreProcessing := true, needsPhGatewayKyb := true, hasMixedOrCrossBorderAmbiguity := false,
    locality := .resolved, premisesUse := .allowed, existingTin := .absent, commencement := .firstSaleOccurred
  }),
  ("synthetic_ambiguous_cross_border", {
    entity := .opc, annualGrossSalesPhp := 6000000, netTaxableIncomePhp := 3000000,
    totalAssetsExclLandPhp := 4000000, elects8Percent := false, employees := 3, spiRecords := 300,
    highRiskCoreProcessing := false, needsPhGatewayKyb := false, hasMixedOrCrossBorderAmbiguity := true,
    locality := .unknown, premisesUse := .unknown, existingTin := .unknown, commencement := .unknown
  })
]

def q (s : String) : String := "\"" ++ s ++ "\""

def stepObjJson (s : StepId) : String :=
  let a := s.sourceAnchor
  "{" ++ q "id" ++ ": " ++ q s.code ++
  ", " ++ q "lane" ++ ": " ++ q s.lane.code ++
  ", " ++ q "layer" ++ ": " ++ q a.layer.code ++
  ", " ++ q "citationId" ++ ": " ++ q a.citationId ++
  ", " ++ q "ruleStatus" ++ ": " ++ q a.status.code ++ "}"

def stepListJson (xs : List StepId) : String :=
  "[" ++ String.intercalate ", " (xs.map stepObjJson) ++ "]"

def profileJson (name : String) (p : FounderProfile) : String :=
  let regime := classifyTaxRegime p
  let steps := generateChecklist p
  "{" ++ q "profile" ++ ": " ++ q name ++
  ", " ++ q "taxRegime" ++ ": " ++ q regime.code ++
  ", " ++ q "isMicroTaxpayer" ++ ": " ++ toString (isMicroTaxpayer p) ++
  ", " ++ q "requiresVat" ++ ": " ++ toString (requiresVat p) ++
  ", " ++ q "requiresNpcDpo" ++ ": " ++ toString (requiresNpcDpoRegistration p) ++
  ", " ++ q "canEmitGreenClearance" ++ ": " ++ toString (canEmitGreenClearance p) ++
  ", " ++ q "overdueBadgeEmitted" ++ ": " ++ toString (emitsOverdueBadgeTask onlineBadgeDisplayStatus) ++
  ", " ++ q "prereqsValid" ++ ": " ++ toString (checklistRespectsPrereqs steps) ++
  ", " ++ q "steps" ++ ": " ++ stepListJson steps ++ "}"

def parseBool (s : String) : Option Bool :=
  if s == "true" then some true else if s == "false" then some false else none

def parseEntity (s : String) : Option EntityType :=
  match s with | "soleProp" => some .soleProp | "opc" => some .opc | "corp" => some .corp | _ => none

def parseLocality (s : String) : Option LocalityStatus :=
  match s with | "resolved" => some .resolved | "unknown" => some .unknown | _ => none

def parsePremises (s : String) : Option PremisesUseStatus :=
  match s with | "allowed" => some .allowed | "unknown" => some .unknown | _ => none

def parseTin (s : String) : Option TinStatus :=
  match s with | "absent" => some .absent | "existsStatusOnly" => some .existsStatusOnly | "unknown" => some .unknown | _ => none

def parseCommencement (s : String) : Option CommencementTrigger :=
  match s with
  | "notYet" => some .notYet
  | "firstSaleOccurred" => some .firstSaleOccurred
  | "regDocIssued30DayClock" => some .regDocIssued30DayClock
  | "unknown" => some .unknown
  | _ => none

def optToExcept {α : Type} (o : Option α) (err : String) : Except String α :=
  match o with | some v => .ok v | none => .error err

def parseVector (tokens : List String) : Except String FounderProfile :=
  match tokens with
  | [eS, salesS, netS, assetsS, e8S, empS, spiS, hrS, kybS, ambS, locS, premS, tinS, commS] => do
    let entity ← optToExcept (parseEntity eS) ("invalid entity: " ++ eS)
    let sales ← optToExcept salesS.toNat? ("invalid sales: " ++ salesS)
    let netInc ← optToExcept netS.toNat? ("invalid netIncome: " ++ netS)
    let assets ← optToExcept assetsS.toNat? ("invalid assets: " ++ assetsS)
    let elects8 ← optToExcept (parseBool e8S) ("invalid elects8: " ++ e8S)
    let emp ← optToExcept empS.toNat? ("invalid employees: " ++ empS)
    let spi ← optToExcept spiS.toNat? ("invalid spiRecords: " ++ spiS)
    let highRisk ← optToExcept (parseBool hrS) ("invalid highRisk: " ++ hrS)
    let needsKyb ← optToExcept (parseBool kybS) ("invalid needsKyb: " ++ kybS)
    let amb ← optToExcept (parseBool ambS) ("invalid ambiguous: " ++ ambS)
    let loc ← optToExcept (parseLocality locS) ("invalid locality: " ++ locS)
    let prem ← optToExcept (parsePremises premS) ("invalid premises: " ++ premS)
    let tin ← optToExcept (parseTin tinS) ("invalid tin: " ++ tinS)
    let comm ← optToExcept (parseCommencement commS) ("invalid commencement: " ++ commS)
    return {
      entity := entity, annualGrossSalesPhp := sales, netTaxableIncomePhp := netInc,
      totalAssetsExclLandPhp := assets, elects8Percent := elects8, employees := emp,
      spiRecords := spi, highRiskCoreProcessing := highRisk, needsPhGatewayKyb := needsKyb,
      hasMixedOrCrossBorderAmbiguity := amb, locality := loc, premisesUse := prem,
      existingTin := tin, commencement := comm
    }
  | _ => Except.error ("expected 14 fields, got " ++ toString tokens.length)

def evalTokens (label : String) (tokens : List String) : IO UInt32 := do
  match parseVector tokens with
  | .ok p =>
    IO.println (profileJson label p)
    return 0
  | .error msg =>
    IO.eprintln ("oracle error: " ++ msg)
    return 1

partial def evalStdinLoop (stdin : IO.FS.Stream) (idx : Nat) : IO UInt32 := do
  let line ← stdin.getLine
  if line.isEmpty then return 0
  let trimmed := line.trimAscii.toString
  if trimmed.isEmpty then
    evalStdinLoop stdin idx
  else
    let tokens := (trimmed.splitOn " ").filter (fun s => !s.isEmpty)
    let code ← evalTokens ("vec_" ++ toString idx) tokens
    if code != 0 then return code
    evalStdinLoop stdin (idx + 1)

def main (args : List String) : IO UInt32 := do
  match args with
  | "--eval" :: rest => evalTokens "cli_eval" rest
  | ["--eval-stdin"] =>
    let stdin ← IO.getStdin
    evalStdinLoop stdin 0
  | [] =>
    let items := syntheticProfiles.map (fun (n, p) => profileJson n p)
    IO.println ("{" ++ q "disclaimer" ++ ": " ++ q "Experimental Lean 4 research output only - NOT legal or tax advice." ++
      ", " ++ q "evidenceTier" ++ ": " ++ q "Tier 2 - Formal Rule Proof (internal model consistency only)" ++
      ", " ++ q "firewallPasses" ++ ": " ++ toString (firewallPasses samplePublishedDocs) ++
      ", " ++ q "citationsPass" ++ ": " ++ toString (citationsPass sampleRegistry samplePublishedDocs) ++
      ", " ++ q "reviewAttributionHonest" ++ ": " ++ toString (reviewAttributionHonest samplePublishedDocs) ++
      ", " ++ q "profiles" ++ ": [" ++ String.intercalate ", " items ++ "]}")
    return 0
  | _ =>
    IO.eprintln "Usage: ph_compliance_lean | ph_compliance_lean --eval <14 fields> | ph_compliance_lean --eval-stdin"
    return 2
