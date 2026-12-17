import PhComplianceLean
import PhPlatformPolicies

/-! Compile-time checks on resolved import edges, including the legacy entry point.
    No neutral helper may bridge the two libraries. The existing Model firewall is stricter. -/
open Lean in
run_cmd do
  let header := (← getEnv).header
  for root in [`PhComplianceLean, `PhPlatformPolicies] do
    let some dir := (← IO.FS.realPath (← getFileName)).parent.bind (·.parent) | throwError "Missing source directory"
    let dir := dir / root.toString
    for file in ← dir.walkDir do
      if file.extension == some "lean" then
        let suffix := ((file.withExtension "").components.drop dir.components.length)
        let mod := suffix.foldl Name.str root
        unless header.moduleNames.contains mod do
          throwError "Unaccounted library module: {mod}"
    for i in [:header.moduleNames.size] do
      let name := header.moduleNames[i]!
      unless root.isPrefixOf name do continue
      for dep in header.moduleData[i]!.imports do
        let target := dep.module
        if target == `Init then continue
        if name == `PhComplianceLean.Architecture && target == `Lean.Elab.Command then continue
        if name == `PhComplianceLean.Modules.StartupEmployerTriggers && target != `PhComplianceLean.Common then
          throwError "Forbidden employer dependency: {target}"
        unless root.isPrefixOf target || target == `PhComplianceLean.Common do
          throwError "Forbidden dependency: {name} imports {target}"
