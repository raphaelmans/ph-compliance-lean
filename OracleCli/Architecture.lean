import PhComplianceLean
import PhPlatformPolicies
import UseCases

/-! Compile-time checks on resolved import edges across statutory kernel, isolated policy
    library, and composed UseCases (`OracleCli → UseCases → PhComplianceLean`).
    No neutral helper may bridge statutory and policy libraries, and the kernel never
    depends on UseCases or OracleCli. -/
open Lean in
run_cmd do
  let header := (← getEnv).header
  for root in [`PhComplianceLean, `PhPlatformPolicies, `UseCases] do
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
        if name == `PhComplianceLean.Modules.SenaConciliation && target != `PhComplianceLean.Common then
          throwError "Forbidden sena dependency: {target}"
        if name == `PhComplianceLean.Modules.NlrcComplaintCatalog && target != `PhComplianceLean.Common then
          throwError "Forbidden nlrc dependency: {target}"
        if root == `UseCases then
          unless (`UseCases).isPrefixOf target || (`PhComplianceLean).isPrefixOf target do
            throwError "Forbidden use-case dependency: {name} imports {target}"
        else
          unless root.isPrefixOf target || target == `PhComplianceLean.Common do
            throwError "Forbidden dependency: {name} imports {target}"
