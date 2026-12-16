import Lean.Elab.Command
import PhComplianceLean.Model

/-! Check resolved imports, not source spelling. Each permitted local dependency is
itself checked, so an indirect import cannot tunnel through a helper module. -/
open Lean in
run_cmd do
  let header := (← getEnv).header
  let boundaries : List (Name × List Name) := [
    (`PhComplianceLean.Common, []),
    (`PhComplianceLean.Model, [`PhComplianceLean.Common])]
  for (name, allowed) in boundaries do
    let some i := header.moduleNames.idxOf? name | throwError "Missing boundary {name}"
    for dep in header.moduleData[i]!.imports do
      unless dep.module == `Init || allowed.contains dep.module do
        throwError "Forbidden dependency: {name} imports {dep.module}"
