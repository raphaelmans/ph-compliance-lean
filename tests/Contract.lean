import OracleCli.Output

/-! Offline CLI regressions. Run from the package root after `lake build`. -/
open Lean OracleCli

def invoke (args : Array String) (stdin := "") : IO IO.Process.Output := do
  let child ← IO.Process.spawn {
    cmd := ".lake/build/bin/ph_compliance_lean", args,
    stdin := .piped, stdout := .piped, stderr := .piped}
  let (stream, child) ← child.takeStdin
  stream.putStr stdin
  stream.flush
  let stdout ← child.stdout.readToEnd
  let stderr ← child.stderr.readToEnd
  return ⟨← child.wait, stdout, stderr⟩

def expectOk (args : Array String) (input expected : String) : IO Unit := do
  let out ← invoke args input
  unless out.exitCode == 0 && out.stdout == expected && out.stderr.isEmpty do
    throw <| IO.userError s!"replay mismatch: {args}"

def expectBad (args : Array String) (input expectedPrefix := "") : IO Unit := do
  let out ← invoke args input
  unless out.exitCode != 0 && out.stdout == expectedPrefix && (Json.parse out.stderr).isOk do
    throw <| IO.userError s!"negative check failed: {args}"

def checkApprovalGuard (j : Json) : IO Unit := do
  unless (j.getObjVal? "isAutoApproved").toOption == some (.bool false) &&
      (j.getObjVal? "autoApproved").toOption.isNone do
    throw <| IO.userError "approval guard missing, true or aliased"

def checkResult (j : Json) (isPolicy : Bool) : IO Unit := do
  unless (j.getObjVal? "contractRevision").toOption == some (.str contractRevision) do
    throw <| IO.userError "result revision mismatch"
  checkApprovalGuard j
  if isPolicy then
    let .ok native := j.getObjVal? "native" | throw <| IO.userError "missing policy native result"
    checkApprovalGuard native
  let .ok edges := j.getObjVal? "prerequisites" >>= Json.getArr? | throw <| IO.userError "missing edges"
  for edge in edges do
    unless (edge.getObjVal? "legalOrder").toOption == some (.bool false) do
      throw <| IO.userError "unsupported legal order"

def field [FromJson α] (j : Json) (key : String) : IO α :=
  IO.ofExcept (j.getObjValAs? α key)

def checkLegacy : IO Unit := do
  let resolved := "soleProp 1000000 500000 1000000 true 5 10 false false resolved allowed absent notYet"
  let unknown := resolved.replace "resolved" "unknown"
  for (line, green) in [(resolved, true), (unknown, false)] do
    let out ← invoke (#["--eval"] ++ (line.splitOn " ").toArray)
    let j ← IO.ofExcept (Json.parse out.stdout)
    unless out.exitCode == 0 && (← field j "canEmitGreenClearance") == green &&
        (← field j "taxRegime") == "opt8Percent" do
      throw <| IO.userError s!"legacy evaluation failed: {line}"
    let steps : Array Json ← field j "steps"
    unless steps.any (fun step => (step.getObjVal? "id").toOption ==
        some (.str "lgu_locality_unresolved")) == !green do
      throw <| IO.userError "legacy locality step mismatch"
  let batch ← invoke #["--eval-stdin"] (resolved ++ "\n\n" ++ unknown ++ "\n")
  let lines := batch.stdout.trimAscii.toString.splitOn "\n"
  unless batch.exitCode == 0 && lines.length == 2 do throw <| IO.userError "legacy batch size"
  for line in lines, i in [:2] do
    let j ← IO.ofExcept (Json.parse line)
    unless (← field j "profile") == s!"vec_{i}" && (← field j "canEmitGreenClearance") == (i == 0) do
      throw <| IO.userError "legacy batch order"
  if (← invoke #["--eval-stdin"] (resolved ++ "\nmalformed\n")).exitCode == 0 then
    throw <| IO.userError "legacy malformed line accepted"
  let demo ← invoke #[]
  unless demo.exitCode == 0 && demo.stdout.contains "Tier 2" do throw <| IO.userError "legacy demo"
  let bad ← invoke #["--unknown-flag"]
  unless bad.exitCode == 2 && !bad.stderr.isEmpty do throw <| IO.userError "legacy flag"

def checkRegistry : IO Unit := do
  let statutory ← IO.FS.readFile "SOURCES.md"
  let providers ← IO.FS.readFile "PhPlatformPolicies/SOURCES.md"
  for e in entries do
    if e.schemaVersion.isNone then
      let source ← IO.FS.readFile (e.leanModule.replace "." "/" ++ ".lean")
      let literals := ((source.splitOn "\"CIT-").drop 1).map fun tail =>
        "CIT-" ++ (tail.splitOn "\"").headD ""
      unless !literals.isEmpty && e.citationIds == literals.eraseDups.mergeSort do
        throw <| IO.userError s!"source citations mismatch: {e.moduleId}"
    let kind : String ← field (Json.mkObj e.fields) "kind"
    for id in e.citationIds do
      let marker := "`" ++ id ++ "`"
      if e.moduleId == policy.moduleId then
        unless kind == "platform_policy" && providers.contains marker && !statutory.contains marker do
          throw <| IO.userError s!"policy registry mismatch: {id}"
      else unless kind == "statutory" && statutory.contains marker do
        throw <| IO.userError s!"statutory registry mismatch: {id}"

def checkFindings (j : Json) (id : String) (n : Nat) : IO Unit := do
  let findings : Array Json ← field j "findings"
  for f in findings do
    let primary : String ← field f "citationId"
    let ids : Array String ← field f "citationIds"
    unless ids.contains primary do throw <| IO.userError s!"missing primary citation: {primary}"
  let citations := fun (name : String) => do
    let some f := findings.find? (fun f => (f.getObjVal? "id").toOption == some (.str name))
      | throw <| IO.userError s!"missing finding: {name}"
    (field f "citationIds" : IO (Array String))
  if id == core.moduleId && [1, 3, 4].contains n then
    let ids ← citations "taxRegime"
    let other := if n == 3 then "CIT-RA-11534" else "CIT-RR-8-2024"
    unless ids.contains "CIT-RA-11976" && ids.contains other do
      throw <| IO.userError s!"incomplete tax citations: fixture {n}"
  if id == labor.moduleId && n == 1 then
    let ids ← citations "classificationReview"
    unless ids.contains "CIT-NO-REPORTED-EMPLOYEES-UNRESOLVED" &&
        !ids.contains "CIT-WORKER-CONTROL-UNRESOLVED" do
      throw <| IO.userError "incorrect no-employees citation"

def checkRegistrationEdges (j : Json) : IO Unit := do
  let steps : Array String ← field (← field j "native") "steps"
  let edges : Array Json ← field j "prerequisites"
  for edge in edges do
    let step : String ← field edge "step"
    let deps : Array String ← field edge "anyOf"
    unless (← field edge "scope") == "bounded_statutory_model" &&
        step != "lgu_barangay" && step != "bir_tin_status_unresolved" &&
        !deps.contains "bir_tin_status_unresolved" && deps.all steps.contains do
      throw <| IO.userError s!"unsupported prerequisite: {edge.compress}"

def checkStrict (id first tag : String) : IO Unit := do
  let args := #["--eval-module", id]
  let batch := #["--eval-module-stdin", id]
  expectOk batch "" ""
  let rejectBoth := fun (bad : String) => do
    expectBad (args.push bad)
    expectBad batch (bad ++ "\n")
  let invalid := ["00", "01", "-1", "+1", "null"]
  for value in invalid do
    rejectBoth (first.replace tag ("\"schemaVersion\":" ++ value))
  rejectBoth (first.replace tag (tag ++ "," ++ tag.replace "schemaVersion" "\\u0073chemaVersion"))
  let extras := (List.range (15 - (first.splitOn ",").length)).map fun i => s!",\"extra{i}\":0"
  rejectBoth (first.replace tag (tag ++ String.join extras))
  if id == core.moduleId || id == labor.moduleId then
    let fact := if id == core.moduleId then "\"annualGrossSalesPhp\":" else "\"phEmployees\":"
    let old := if id == core.moduleId then "\"unknown\"" else "0"
    for value in invalid do rejectBoth (first.replace (fact ++ old) (fact ++ value))
  if id != labor.moduleId then rejectBoth (first.replace "\"soleProp\"" "null")
  if id == core.moduleId then
    rejectBoth (first.replace "\"notApplicable\"" "\"invalid\"")
    rejectBoth (first.replace "\"premisesUse\":\"unknown\"" "\"premisesUse\":\"invalid\"")

def main : IO Unit := do
  checkLegacy
  checkRegistry
  unless !contractRevision.isEmpty && (manifest.getObjVal? "contractRevision").toOption == some (.str contractRevision) do
    throw <| IO.userError "manifest revision mismatch"
  unless entries.length == 16 && (entries.map Entry.moduleId).eraseDups.length == 16 &&
      (entries.filter (·.schemaVersion.isSome)).length == 3 do throw <| IO.userError "manifest inventory"
  for _ in [:2] do expectOk #["--manifest"] "" (manifest.compress ++ "\n")
  for e in entries do
    let id := e.moduleId
    let args := #["--eval-module", id]
    let batch := #["--eval-module-stdin", id]
    unless e.schemaVersion.isSome do
      expectBad (args.push "{}")
      expectBad batch
      continue
    let input ← IO.FS.readFile s!"tests/fixtures/{id}.input.ndjson"
    let expected ← IO.FS.readFile s!"tests/fixtures/{id}.expected.ndjson"
    for _ in [:2] do expectOk batch input expected
    let lines := input.trimAscii.toString.splitOn "\n"
    let results := expected.trimAscii.toString.splitOn "\n"
    unless lines.length == results.length && lines.length ≥ 3 && lines.length ≤ 5 do
      throw <| IO.userError "fixture size"
    for raw in lines, response in results, n in [1:results.length + 1] do
      expectOk (args.push raw) "" (response ++ "\n")
      let .ok j := Json.parse response | throw <| IO.userError "invalid fixture"
      checkResult j (id == policy.moduleId)
      checkFindings j id n
      if id == core.moduleId then checkRegistrationEdges j
    let first := lines.headD ""
    let ver := toString (e.schemaVersion.getD 0)
    let tag := "\"schemaVersion\":" ++ ver
    checkStrict id first tag
    for bad in ["", "{}", "null", "[]", first ++ "x", first ++ first,
        first.replace tag "\"schemaVersion\":99", first.replace tag (tag ++ ".0"),
        first.replace tag (tag ++ "e0"), first.replace tag "\"schemaVersion\":-0",
        first.replace tag (tag ++ "," ++ tag), first.replace tag (tag ++ ",\"extra\":true"),
        first.replace tag "\"anotherKey\":1", first.replace "false" "\"false\""] do
      expectBad (args.push bad)
    expectBad (args.push first |>.push "unexpected")
    expectBad batch (first ++ "\n\n" ++ first ++ "\n") (results.headD "" ++ "\n")
  -- Every platform has an executable branch; historical and supported outputs differ.
  let template := (← IO.FS.readFile "tests/fixtures/platform.policies.v1.input.ndjson").splitOn "\n" |>.headD ""
  for (provider, expected) in [("paymongo", "approval_pending"), ("xenditPh", "policy_blocked"),
      ("paddleMor", "unknown"), ("appleDeveloper", "policy_blocked"), ("tiktokShop", "policy_blocked"),
      ("tiktokCreatorRewards", "unknown"), ("grabFoodPh", "unknown"), ("foodpandaPh", "unknown"),
      ("xenditPh", "unknown")] do
    let raw := template.replace "paymongo" provider
    let raw := if provider == "xenditPh" && expected == "unknown" then
        raw.replace "\"accountVerified\":false" "\"accountVerified\":true" else raw
    let out ← invoke #["--eval-module", policy.moduleId, raw]
    let .ok j := Json.parse out.stdout | throw <| IO.userError "invalid policy result"
    checkResult j true
    let value := j.getObjVal? "native" >>= (·.getObjVal? "outcome") >>= Json.getStr?
    unless value.toOption == some expected do throw <| IO.userError s!"policy outcome: {provider}"
  expectBad #["--eval-module-stdin", "unlisted"]
  IO.println "Contract replay, strict input and fail-stop checks passed."
