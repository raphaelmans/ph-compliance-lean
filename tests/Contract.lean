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

def main : IO Unit := do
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
    for raw in lines, response in results do
      expectOk (args.push raw) "" (response ++ "\n")
      let .ok j := Json.parse response | throw <| IO.userError "invalid fixture"
      checkResult j (id == policy.moduleId)
    let first := lines.headD ""
    let ver := toString (e.schemaVersion.getD 0)
    let tag := "\"schemaVersion\":" ++ ver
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
