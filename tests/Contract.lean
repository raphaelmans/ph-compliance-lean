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
  for s in scenarioEntries do
    for id in s.citationIds do
      let marker := "`" ++ id ++ "`"
      unless statutory.contains marker do
        throw <| IO.userError s!"scenario statutory registry mismatch: {id}"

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

def checkScenarioResult (j : Json) (s : ScenarioEntry) (n : Nat) : IO Unit := do
  unless (← field j "contractRevision") == UseCases.scenarioContractRevision &&
      (← field j "rulesRevision") == UseCases.rulesRevision &&
      (← field j "scenarioId") == s.scenarioId &&
      (← field j "schemaVersion") == s.schemaVersion &&
      (← field j "kind") == "statutory_scenario" &&
      (← field j "evidenceTier") == "Tier 2" &&
      (← field j "reviewStatus") == "unreviewed" &&
      (← field j "syntheticReviewOnly") == s.syntheticReviewOnly do
    throw <| IO.userError s!"scenario envelope mismatch: {s.scenarioId} #{n}"
  let guards : Json ← field j "guards"
  for g in ["canEmitGreenClearance", "isAutoApproved", "legalDetermination",
      "meritsDecided", "forumSelected", "deadlineComputed", "realFilingAuthorized"] do
    unless (← field guards g) == false do
      throw <| IO.userError s!"scenario guard not false: {g}"
  let steps : Array Json ← field j "steps"
  let stepIds : Array String ← steps.mapM (fun st => field st "id")
  unless stepIds.toList.eraseDups.length == stepIds.size && !stepIds.isEmpty do
    throw <| IO.userError s!"scenario step ids invalid: {s.scenarioId}"
  let nextIds : Array String ← field j "nextStepIds"
  unless nextIds.all stepIds.contains do
    throw <| IO.userError s!"scenario nextStepIds out of graph: {s.scenarioId}"
  let validStatuses := ["ready", "blocked", "needs_review", "completed", "unknown", "not_applicable"]
  let validKinds := ["baseline_review", "conditional_review", "optional_preparation", "unresolved_check"]
  for st in steps do
    let sid : String ← field st "id"
    let status : String ← field st "status"
    let rkind : String ← field st "requirementKind"
    let prereqs : Array String ← field st "prerequisiteIds"
    let primary : String ← field st "citationId"
    let cits : Array String ← field st "citationIds"
    unless validStatuses.contains status && validKinds.contains rkind &&
        cits.contains primary && prereqs.all (fun p => p != sid && stepIds.contains p) do
      throw <| IO.userError s!"scenario step invalid: {s.scenarioId}:{sid}"
  let mfs : Array Json ← field j "missingFacts"
  for mf in mfs do
    let blk : Array String ← field mf "blockingStepIds"
    let aff : Array String ← field mf "affectedStepIds"
    let cits : Array String ← field mf "citationIds"
    unless !cits.isEmpty && blk.all stepIds.contains && aff.all stepIds.contains do
      throw <| IO.userError s!"scenario missingFact invalid: {s.scenarioId}"
  if s.scenarioId == dismissalSenaScenario.scenarioId then
    let findStep := fun (sid : String) =>
      steps.find? (fun st => (st.getObjVal? "id").toOption == some (.str sid))
    -- Optional evidence must never be mandatory
    let some opt := findStep "sena_organize_optional_evidence"
      | throw <| IO.userError "missing optional evidence step"
    unless (← field opt "requirementKind") == "optional_preparation" do
      throw <| IO.userError "optional evidence marked mandatory"
    -- Fixture 2 (submittedAwaitingValidation), 3 (conferenceScheduled), 4 (referralIssued): no duplicate RFA
    if [2, 3, 4].contains n then
      let some rfa := findStep "sena_prepare_or_submit_rfa"
        | throw <| IO.userError "missing rfa step"
      unless !nextIds.contains "sena_prepare_or_submit_rfa" &&
          (← field rfa "status") == "completed" do
        throw <| IO.userError s!"duplicate RFA recommendation at fixture {n}"
    -- Fixture 3 (conferenceScheduled + referralRequested=true): request is NOT issued referral
    if n == 3 then
      let mfIds : Array String ← mfs.mapM (fun mf => field mf "factId")
      unless !nextIds.contains "sena_verify_issued_referral" &&
          mfIds.contains "issuedReferralDocument" do
        throw <| IO.userError "referral request treated as issued referral"
    -- Fixture 5 (notSubmitted + disputedOrUncertain): no blanket denial of assistance
    if n == 5 then
      let mfIds : Array String ← mfs.mapM (fun mf => field mf "factId")
      unless !nextIds.isEmpty && nextIds.contains "sena_prepare_or_submit_rfa" &&
          mfIds.contains "classification" do
        throw <| IO.userError "uncertain classification denied assistance"

def checkScenarios : IO Unit := do
  unless (manifest.getObjVal? "scenarioContractRevision").toOption ==
      some (.str UseCases.scenarioContractRevision) &&
      (manifest.getObjVal? "rulesRevision").toOption == some (.str UseCases.rulesRevision) &&
      scenarioEntries.length == 2 do
    throw <| IO.userError "scenario manifest metadata mismatch"
  for s in scenarioEntries do
    let id := s.scenarioId
    let args := #["--eval-scenario", id]
    let batch := #["--eval-scenario-stdin", id]
    let input ← IO.FS.readFile s!"tests/fixtures/{id}.input.ndjson"
    let expected ← IO.FS.readFile s!"tests/fixtures/{id}.expected.ndjson"
    for _ in [:2] do expectOk batch input expected
    expectOk batch "" ""
    let lines := input.trimAscii.toString.splitOn "\n"
    let results := expected.trimAscii.toString.splitOn "\n"
    unless lines.length == results.length && lines.length ≥ 3 do
      throw <| IO.userError s!"scenario fixture size: {id}"
    for raw in lines, response in results, n in [1:results.length + 1] do
      expectOk (args.push raw) "" (response ++ "\n")
      let .ok j := Json.parse response | throw <| IO.userError "invalid scenario fixture"
      checkScenarioResult j s n
    let first := lines.headD ""
    let tag := "\"schemaVersion\":" ++ toString s.schemaVersion
    for bad in ["", "{}", "null", "[]", first ++ "x",
        first.replace tag "\"schemaVersion\":99", first.replace tag "\"schemaVersion\":01",
        first.replace tag "\"schemaVersion\":-1", first.replace tag (tag ++ ",\"extra\":true"),
        first.replace tag (tag ++ "," ++ tag.replace "schemaVersion" "\\u0073chemaVersion")] do
      expectBad (args.push bad)
      expectBad batch (bad ++ "\n")
    expectBad (args.push first |>.push "unexpected")
    expectBad batch (first ++ "\n\n" ++ first ++ "\n") (results.headD "" ++ "\n")
  expectBad #["--eval-scenario", "unlisted", "{}"]
  expectBad #["--eval-scenario-stdin", "unlisted"]

def main : IO Unit := do
  checkLegacy
  checkRegistry
  unless !contractRevision.isEmpty && (manifest.getObjVal? "contractRevision").toOption == some (.str contractRevision) do
    throw <| IO.userError "manifest revision mismatch"
  unless entries.length == 17 && (entries.map Entry.moduleId).eraseDups.length == 17 &&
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
  checkScenarios
  IO.println "Contract replay, strict input, scenario and fail-stop checks passed."
