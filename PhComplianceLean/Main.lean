import PhComplianceLean.Oracle

/-! Bounded legal research oracle: Tier 2 only, not legal or tax advice. -/
open PhComplianceLean PhComplianceLean.Oracle

def q (s : String) : String := "\"" ++ s ++ "\""

def stepObjJson (id lane : String) (a : SourceAnchor) : String :=
  "{" ++ q "id" ++ ": " ++ q id ++
  ", " ++ q "lane" ++ ": " ++ q lane ++
  ", " ++ q "layer" ++ ": " ++ q a.layer.code ++
  ", " ++ q "citationId" ++ ": " ++ q a.citationId ++
  ", " ++ q "ruleStatus" ++ ": " ++ q a.status.code ++ "}"

def profileJson (name : String) (p : FounderProfile) : String :=
  let steps := generateChecklist p
  let rows := steps.map (fun s => stepObjJson s.code s.lane.code s.sourceAnchor)
  "{" ++ q "profile" ++ ": " ++ q name ++
  ", " ++ q "taxRegime" ++ ": " ++ q (classifyTaxRegime p).code ++
  ", " ++ q "isMicroTaxpayer" ++ ": " ++ toString (isMicroTaxpayer p) ++
  ", " ++ q "requiresVat" ++ ": " ++ toString (requiresVat p) ++
  ", " ++ q "requiresNpcDpo" ++ ": " ++ toString (requiresNpcDpoRegistration p) ++
  ", " ++ q "canEmitGreenClearance" ++ ": " ++ toString (canEmitGreenClearance p) ++
  ", " ++ q "overdueBadgeEmitted" ++ ": " ++ toString (emitsOverdueBadgeTask onlineBadgeDisplayStatus) ++
  ", " ++ q "prereqsValid" ++ ": " ++ toString (checklistRespectsPrereqs steps) ++
  ", " ++ q "steps" ++ ": " ++ "[" ++ String.intercalate ", " rows ++ "]" ++ "}"

def evalTokens (label : String) (tokens : List String) : IO UInt32 := do
  match parseFacts tokens with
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

def legacyMain (args : List String) : IO UInt32 := do
  match args with
  | "--eval" :: rest => evalTokens "cli_eval" rest
  | ["--eval-stdin"] =>
    let stdin ← IO.getStdin
    evalStdinLoop stdin 0
  | [] =>
    IO.println "Tier 2: Formal Rule Proof (internal model consistency only). Not legal or tax advice."
    return 0
  | _ =>
    IO.eprintln "Usage: ph_compliance_lean --eval <13 fields> | ph_compliance_lean --eval-stdin"
    return 2
