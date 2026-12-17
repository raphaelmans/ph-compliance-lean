import Main

/-! Audit even private helpers by their resolved names. Check generated theorems too. -/
open Lean Lean.Elab.Command in
set_option maxHeartbeats 0 in
run_cmd do
  let h := (← getEnv).header
  let mut declared : Nat := 0
  let mut checked : Nat := 0
  for i in [:h.moduleNames.size] do
    let mod := h.moduleNames[i]!
    unless [`PhComplianceLean, `PhPlatformPolicies, `UseCases, `OracleCli, `Main].any (·.isPrefixOf mod) do continue
    for ci in h.moduleData[i]!.constants do
      if let .axiomInfo _ := ci then throwError "Local axiom: {ci.name}"
      unless ci.isTheorem do continue
      for ax in ← collectAxioms ci.name do
        unless [`propext, `Classical.choice, `Quot.sound].contains ax do
          throwError "Unexpected dependency: {ci.name} → {ax}"
      checked := checked + 1
      if (privateToUserName ci.name).getPrefix == mod then
        let id := mkIdent ci.name
        elabCommand (← `(command| #print axioms $id:ident))
        declared := declared + 1
  logInfo m!"Printed {declared} module-level theorems; checked {checked} including generated theorems."
