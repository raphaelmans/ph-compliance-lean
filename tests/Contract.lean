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
  -- Both +1 extra field (schema size check) and 33-field fuel overflow (fields 32 [])
  rejectBoth (first.replace tag (tag ++ ",\"extra0\":0"))
  let extras33 := (List.range (33 - (first.splitOn ",").length)).map fun i => s!",\"extra{i}\":0"
  rejectBoth (first.replace tag (tag ++ String.join extras33))
  if id == core.moduleId || id == labor.moduleId then
    let fact := if id == core.moduleId then "\"annualGrossSalesPhp\":" else "\"phEmployees\":"
    let old := if id == core.moduleId then "\"unknown\"" else "0"
    for value in invalid do rejectBoth (first.replace (fact ++ old) (fact ++ value))
  if id != labor.moduleId then rejectBoth (first.replace "\"soleProp\"" "null")
  if id == core.moduleId then
    rejectBoth (first.replace "\"notApplicable\"" "\"invalid\"")
    rejectBoth (first.replace "\"premisesUse\":\"unknown\"" "\"premisesUse\":\"invalid\"")

def checkNlrcScenarioInvariants (j : Json) (n : Nat) : IO Unit := do
  unless (← field j "syntheticReviewOnly") == true do
    throw <| IO.userError s!"nlrc syntheticReviewOnly not true at fixture {n}"
  let guards : Json ← field j "guards"
  for g in ["canEmitGreenClearance", "isAutoApproved", "legalDetermination",
      "meritsDecided", "forumSelected", "deadlineComputed", "amountComputed",
      "realFilingAuthorized"] do
    unless (← field guards g) == false do
      throw <| IO.userError s!"nlrc guard not false: {g} at fixture {n}"
  let steps : Array Json ← field j "steps"
  let nextIds : Array String ← field j "nextStepIds"
  let mfs : Array Json ← field j "missingFacts"
  let mfIds : Array String ← mfs.mapM (fun mf => field mf "factId")
  let findStep := fun (sid : String) =>
    steps.find? (fun st => (st.getObjVal? "id").toOption == some (.str sid))
  -- Optional evidence is always optional_preparation, never mandatory
  let some opt := findStep "nlrc_organize_optional_evidence"
    | throw <| IO.userError s!"missing nlrc optional evidence step at fixture {n}"
  unless (← field opt "requirementKind") == "optional_preparation" do
    throw <| IO.userError s!"nlrc optional evidence marked mandatory at fixture {n}"
  -- Submitted/scheduled/referred/docketed/post-decision fixtures never recommend duplicate RFA
  if [3, 4, 5, 6, 7].contains n then
    let some rfa := findStep "nlrc_prepare_or_submit_sena_rfa"
      | throw <| IO.userError s!"missing nlrc rfa step at fixture {n}"
    unless !nextIds.contains "nlrc_prepare_or_submit_sena_rfa" &&
        (← field rfa "status") == "completed" do
      throw <| IO.userError s!"duplicate nlrc RFA recommendation at fixture {n}"
  -- Referral-requested / non-settled without officer-issued referral never unlocks referral/complaint prep
  if [5, 10].contains n then
    let some refStep := findStep "nlrc_verify_issued_sena_referral"
      | throw <| IO.userError s!"missing nlrc referral step at fixture {n}"
    let some prepStep := findStep "nlrc_prepare_verified_complaint_and_position_paper"
      | throw <| IO.userError s!"missing nlrc prep step at fixture {n}"
    let refStatus : String ← field refStep "status"
    let prepStatus : String ← field prepStep "status"
    unless !nextIds.contains "nlrc_verify_issued_sena_referral" &&
        !nextIds.contains "nlrc_prepare_verified_complaint_and_position_paper" &&
        refStatus != "ready" && refStatus != "needs_review" &&
        prepStatus != "ready" && prepStatus != "needs_review" &&
        mfIds.contains "issuedReferralDocument" do
      throw <| IO.userError s!"referral request unlocked referral/complaint prep at fixture {n}"
  -- Uncertain/contractor/unknown classification preserves non-empty nextStepIds and surfaces classification
  if [8, 9, 10].contains n then
    let some rfa := findStep "nlrc_prepare_or_submit_sena_rfa"
      | throw <| IO.userError s!"missing nlrc rfa step at fixture {n}"
    unless !nextIds.isEmpty && mfIds.contains "classification" &&
        (← field rfa "status") != "not_applicable" do
      throw <| IO.userError s!"uncertain classification denied assistance at fixture {n}"
  -- Special-regime carve-out / exclusion never recommends default SEnA RFA
  if [9, 10].contains n then
    let some rfa := findStep "nlrc_prepare_or_submit_sena_rfa"
      | throw <| IO.userError s!"missing nlrc rfa step at fixture {n}"
    unless !nextIds.contains "nlrc_prepare_or_submit_sena_rfa" &&
        (← field rfa "status") != "ready" &&
        mfIds.contains "specialRegimeOrExclusion" do
      throw <| IO.userError s!"special regime/exclusion recommended default RFA at fixture {n}"
  -- Row 11: mixed claim (dismissal + unpaid wages + missing statutory contributions)
  let some contrib := findStep "nlrc_route_statutory_contributions_out_of_scope"
    | throw <| IO.userError s!"missing statutory contributions step at fixture {n}"
  if n == 11 then
    let some scope := findStep "nlrc_scope_concerns_and_claims"
      | throw <| IO.userError "missing nlrc scope step at fixture 11"
    let scopeCits : Array String ← field scope "citationIds"
    let contribCits : Array String ← field contrib "citationIds"
    let contribPrereqs : Array String ← field contrib "prerequisiteIds"
    let some rfa := findStep "nlrc_prepare_or_submit_sena_rfa"
      | throw <| IO.userError "missing nlrc rfa step at fixture 11"
    let stage : Json ← field j "currentStage"
    let inp : Json ← field j "input"
    let some contribMf := mfs.find? (fun mf =>
        (mf.getObjVal? "factId").toOption == some (.str "statutoryContributionsAgencyScope"))
      | throw <| IO.userError "missing statutoryContributionsAgencyScope missingFact at fixture 11"
    let contribBlk : Array String ← field contribMf "blockingStepIds"
    let contribAff : Array String ← field contribMf "affectedStepIds"
    unless (← field scope "status") == "ready" &&
        scopeCits.contains "CIT-LC-ART297-301" &&
        scopeCits.contains "CIT-LC-ART106-118" &&
        scopeCits.contains "CIT-PD-851-MO28" &&
        scopeCits.contains "CIT-SENA-EXCLUSION-UNRESOLVED" &&
        (← field contrib "groupId") == "route_warnings" &&
        (← field contrib "status") == "unknown" &&
        (← field contrib "requirementKind") == "unresolved_check" &&
        (← field contrib "layer") == "U" &&
        contribPrereqs == #["nlrc_scope_concerns_and_claims"] &&
        contribCits.contains "CIT-LC-ART224" &&
        contribCits.contains "CIT-SENA-EXCLUSION-UNRESOLVED" &&
        contribBlk.isEmpty &&
        contribAff.contains "nlrc_route_statutory_contributions_out_of_scope" &&
        (← field rfa "status") == "ready" &&
        nextIds.contains "nlrc_prepare_or_submit_sena_rfa" &&
        (← field stage "id") == "not_submitted" &&
        (← field inp "stage") == "notSubmitted" &&
        (← field inp "remedyReinstatement") == true &&
        (← field inp "remedyMoneyOrBackwages") == true do
      throw <| IO.userError "fixture 11 mixed-claim + contributions separation failed"
  else
    unless (← field contrib "status") == "not_applicable" &&
        !mfIds.contains "statutoryContributionsAgencyScope" do
      throw <| IO.userError s!"unexpected contributions warning at fixture {n}"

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
      "meritsDecided", "forumSelected", "deadlineComputed", "amountComputed",
      "realFilingAuthorized"] do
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
  if s.scenarioId == nlrcLaborComplaintScenario.scenarioId then
    checkNlrcScenarioInvariants j n

def checkComplaintCatalog : IO Unit := do
  let statutory ← IO.FS.readFile "SOURCES.md"
  let catalog : Array Json ← field manifest "complaintCatalog"
  unless catalog.size == 8 do
    throw <| IO.userError s!"complaintCatalog size mismatch: {catalog.size}"
  let mut catalogIds : List String := []
  let mut execCount : Nat := 0
  let mut queueIds : List String := []
  for c in catalog do
    let cid : String ← field c "catalogId"
    let status : String ← field c "coverageStatus"
    let rationale : String ← field c "coverageRationale"
    let cits : Array String ← field c "citationIds"
    unless (← field c "syntheticReviewOnly") == true &&
        (← field c "reviewStatus") == "unreviewed" &&
        (← field c "evidenceTier") == "Tier 2" &&
        !rationale.isEmpty && !cits.isEmpty do
      throw <| IO.userError s!"complaintCatalog metadata invalid: {cid}"
    for cit in cits do
      let marker := "`" ++ cit ++ "`"
      unless statutory.contains marker do
        throw <| IO.userError s!"complaintCatalog citation missing in SOURCES.md: {cid}:{cit}"
    catalogIds := catalogIds ++ [cid]
    if status == "executable" then
      unless (c.getObjVal? "scenarioId").toOption ==
          some (.str nlrcLaborComplaintScenario.scenarioId) do
        throw <| IO.userError s!"executable catalog entry scenarioId mismatch: {cid}"
      execCount := execCount + 1
    else if status == "review_queue" then
      unless (c.getObjVal? "scenarioId").toOption == some .null do
        throw <| IO.userError s!"review_queue catalog entry must have null scenarioId: {cid}"
      queueIds := queueIds ++ [cid]
    else
      throw <| IO.userError s!"unknown complaintCatalog coverageStatus: {status}"
  let expectedQueue := [
    "nlrc.catalog.ulp_union_cba_strike",
    "nlrc.catalog.ofw_seafarer_migrant",
    "nlrc.catalog.kasambahay_domestic"]
  unless catalogIds.eraseDups.length == 8 && execCount == 5 && queueIds == expectedQueue do
    throw <| IO.userError "complaintCatalog split mismatch"
  for qid in expectedQueue do
    for (args, stdin) in [(#["--eval-scenario", qid, "{}"], ""),
        (#["--eval-scenario-stdin", qid], "{}\n")] do
      let out ← invoke args stdin
      unless out.exitCode == 1 && out.stdout.isEmpty do
        throw <| IO.userError s!"review_queue entry did not fail closed: {qid}"
      let errJson ← IO.ofExcept (Json.parse out.stderr)
      unless (← field errJson "error") == "unsupported_scenario" &&
          (← field errJson "line") == (0 : Nat) do
        throw <| IO.userError s!"review_queue error payload mismatch: {qid} {out.stderr}"

def checkMoneyClaimBoundaryNegative : IO Unit := do
  -- Negative test: PHP 5,000 moneyClaimBand alone NEVER decides a forum, and upTo5000 with
  -- remedyReinstatement=true or employmentRelationshipActive="active" never collapses to DOLE Art. 129.
  let bands := ["none", "upTo5000", "above5000", "unknown"]
  let continuities := ["active", "severed", "unknown"]
  let reinstatements := [false, true]
  let mut rows : List (String × String × Bool × String) := []
  for band in bands do
    for cont in continuities do
      for reinst in reinstatements do
        let raw := s!"\{\"schemaVersion\":1,\"claimDismissalOrSuspension\":false,\"claimWagesOrBenefits\":true,\"claimFinalPayOrCoe\":false,\"claimIllegalDeduction\":false,\"claimSettlementBreachOrQuitclaim\":false,\"claimMissingContributions\":false,\"remedyReinstatement\":{reinst},\"remedyMoneyOrBackwages\":true,\"remedyEnforcementOrRecords\":false,\"classification\":\"reportedEmployee\",\"employmentRelationshipActive\":\"{cont}\",\"moneyClaimBand\":\"{band}\",\"specialRegime\":\"privateGeneral\",\"stage\":\"notSubmitted\",\"disposition\":\"openOrPending\",\"referral\":\"none\",\"hasOptionalEvidenceNotes\":false,\"hasUrgentOshOrExclusionFlag\":false}"
        rows := rows ++ [(band, cont, reinst, raw)]
  let stdinPayload := String.intercalate "\n" (rows.map (·.2.2.2)) ++ "\n"
  let out ← invoke #["--eval-scenario-stdin", nlrcLaborComplaintScenario.scenarioId] stdinPayload
  unless out.exitCode == 0 && out.stderr.isEmpty do
    throw <| IO.userError s!"moneyClaimBand batch failed: {out.stderr}"
  let respLines := out.stdout.trimAscii.toString.splitOn "\n"
  unless respLines.length == rows.length do
    throw <| IO.userError "moneyClaimBand batch size mismatch"
  let mut upTo5000SeveredNext : Option (Array String) := none
  let mut above5000SeveredNext : Option (Array String) := none
  for (band, cont, reinst, _) in rows, line in respLines do
    let j ← IO.ofExcept (Json.parse line)
    let guards : Json ← field j "guards"
    for g in ["canEmitGreenClearance", "isAutoApproved", "legalDetermination",
        "meritsDecided", "forumSelected", "deadlineComputed", "amountComputed",
        "realFilingAuthorized"] do
      unless (← field guards g) == false do
        throw <| IO.userError s!"moneyClaimBand guard not false: {g} ({band},{cont},{reinst})"
    let steps : Array Json ← field j "steps"
    let nextIds : Array String ← field j "nextStepIds"
    let mfs : Array Json ← field j "missingFacts"
    let some forumStep := steps.find? (fun st =>
        (st.getObjVal? "id").toOption == some (.str "nlrc_check_forum_and_exclusions"))
      | throw <| IO.userError "missing forum step in moneyClaimBand check"
    let some rfaStep := steps.find? (fun st =>
        (st.getObjVal? "id").toOption == some (.str "nlrc_prepare_or_submit_sena_rfa"))
      | throw <| IO.userError "missing rfa step in moneyClaimBand check"
    unless (← field forumStep "status") == "needs_review" &&
        (← field rfaStep "status") == "ready" do
      throw <| IO.userError s!"moneyClaimBand collapsed forum/rfa state ({band},{cont},{reinst})"
    let boundaryMf := mfs.find? (fun mf =>
      (mf.getObjVal? "factId").toOption == some (.str "moneyClaimBandOrContinuity"))
    if band == "upTo5000" && reinst then
      -- Reinstatement request must not collapse upTo5000 into DOLE Art. 129
      unless boundaryMf.isNone && nextIds.contains "nlrc_prepare_or_submit_sena_rfa" do
        throw <| IO.userError s!"upTo5000 with reinstatement collapsed to DOLE Art. 129 ({cont})"
    if band == "upTo5000" && !reinst && cont == "active" then
      -- Active EER must preserve Art. 128 + Art. 129 + SC boundary together (never collapse to Art. 129 alone)
      let some bmf := boundaryMf | throw <| IO.userError "upTo5000 active missing boundary review signal"
      let bcits : Array String ← field bmf "citationIds"
      unless bcits.contains "CIT-LC-ART128" && bcits.contains "CIT-LC-ART129" &&
          bcits.contains "CIT-SC-DOLE-NLRC-BOUNDARY" do
        throw <| IO.userError "upTo5000 active lost Art. 128/129/boundary review citations"
    if !reinst && cont == "severed" && band == "upTo5000" then
      upTo5000SeveredNext := some nextIds
    if !reinst && cont == "severed" && band == "above5000" then
      above5000SeveredNext := some nextIds
  unless upTo5000SeveredNext.isSome && upTo5000SeveredNext == above5000SeveredNext do
    throw <| IO.userError "PHP 5,000 band alone altered nextStepIds/forum routing"

def checkScenarios : IO Unit := do
  unless (manifest.getObjVal? "scenarioContractRevision").toOption ==
      some (.str UseCases.scenarioContractRevision) &&
      (manifest.getObjVal? "rulesRevision").toOption == some (.str UseCases.rulesRevision) &&
      scenarioEntries.length == 3 do
    throw <| IO.userError "scenario manifest metadata mismatch"
  checkComplaintCatalog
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
    if id == nlrcLaborComplaintScenario.scenarioId then
      unless lines.length == 11 do
        throw <| IO.userError s!"nlrc scenario fixture count mismatch: {lines.length}"
    for raw in lines, response in results, n in [1:results.length + 1] do
      expectOk (args.push raw) "" (response ++ "\n")
      let .ok j := Json.parse response | throw <| IO.userError "invalid scenario fixture"
      checkScenarioResult j s n
    let first := lines.headD ""
    let tag := "\"schemaVersion\":" ++ toString s.schemaVersion
    let extras33 := (List.range (33 - (first.splitOn ",").length)).map fun i => s!",\"extra{i}\":0"
    for bad in ["", "{}", "null", "[]", first ++ "x",
        first.replace tag "\"schemaVersion\":99", first.replace tag "\"schemaVersion\":01",
        first.replace tag "\"schemaVersion\":-1", first.replace tag (tag ++ ",\"extra\":true"),
        first.replace tag (tag ++ String.join extras33),
        first.replace tag (tag ++ "," ++ tag.replace "schemaVersion" "\\u0073chemaVersion")] do
      expectBad (args.push bad)
      expectBad batch (bad ++ "\n")
    if id == nlrcLaborComplaintScenario.scenarioId then
      for (orig, mutated) in [
          ("\"specialRegime\":\"privateGeneral\"", "\"specialRegime\":\"invalid\""),
          ("\"stage\":\"notSubmitted\"", "\"stage\":\"invalid\""),
          ("\"disposition\":\"openOrPending\"", "\"disposition\":\"invalid\""),
          ("\"referral\":\"none\"", "\"referral\":\"invalid\""),
          ("\"classification\":\"reportedEmployee\"", "\"classification\":\"invalid\""),
          ("\"moneyClaimBand\":\"above5000\"", "\"moneyClaimBand\":\"invalid\""),
          ("\"employmentRelationshipActive\":\"severed\"", "\"employmentRelationshipActive\":\"invalid\"")] do
        let bad := first.replace orig mutated
        unless bad != first do
          throw <| IO.userError s!"nlrc invalid enum mutation did not apply: {orig}"
        expectBad (args.push bad)
        expectBad batch (bad ++ "\n")
    expectBad (args.push first |>.push "unexpected")
    expectBad batch (first ++ "\n\n" ++ first ++ "\n") (results.headD "" ++ "\n")
  checkMoneyClaimBoundaryNegative
  expectBad #["--eval-scenario", "unlisted", "{}"]
  expectBad #["--eval-scenario-stdin", "unlisted"]

def main : IO Unit := do
  checkLegacy
  checkRegistry
  unless !contractRevision.isEmpty && (manifest.getObjVal? "contractRevision").toOption == some (.str contractRevision) do
    throw <| IO.userError "manifest revision mismatch"
  unless entries.length == 18 && (entries.map Entry.moduleId).eraseDups.length == 18 &&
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
