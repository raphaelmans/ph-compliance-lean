import Lean.Elab.Command
import PhComplianceLean.Main
import PhComplianceLean.Registration
import PhComplianceLean.Model
import PhComplianceLean.Oracle
import PhComplianceLean.Proofs
import PhComplianceLean.Checks
import PhComplianceLean.Modules.StartupEmployerTriggers
import PhComplianceLean.Modules.SenaConciliation
import PhComplianceLean.Modules.NlrcComplaintCatalog
import PhComplianceLean.Modules.SoftwareIpLiability
import PhComplianceLean.Modules.BspPaymentBoundaries
import PhComplianceLean.Modules.ClickwrapAssent
import PhComplianceLean.Modules.InternetTransactions
import PhComplianceLean.Modules.DataPrivacyRoles
import PhComplianceLean.Modules.AiGovernancePrivacy
import PhComplianceLean.Modules.DataBreachCrossBorder
import PhComplianceLean.Modules.OpcForeignIncome
import PhComplianceLean.Modules.MarketplaceWithholding
import PhComplianceLean.Modules.DigitalServicesVat
import PhComplianceLean.Modules.PosAccreditation
import PhComplianceLean.Modules.ElectronicInvoicing
import PhComplianceLean.Modules.EvidenceReuse

/-! Check resolved imports, not source spelling, across the entire statutory tree under
`lake build PhComplianceLean` alone. Each permitted local dependency is itself checked, so an
indirect or provider-policy import cannot tunnel through a helper module. -/
open Lean in
run_cmd do
  let header := (← getEnv).header
  let boundaries : List (Name × List Name) := [
    (`PhComplianceLean.Common, []),
    (`PhComplianceLean.Model, [`PhComplianceLean.Common]),
    (`PhComplianceLean.Modules.StartupEmployerTriggers, [`PhComplianceLean.Common]),
    (`PhComplianceLean.Modules.SenaConciliation, [`PhComplianceLean.Common]),
    (`PhComplianceLean.Modules.NlrcComplaintCatalog, [`PhComplianceLean.Common])]
  for (name, allowed) in boundaries do
    let some i := header.moduleNames.idxOf? name | throwError "Missing boundary {name}"
    for dep in header.moduleData[i]!.imports do
      unless dep.module == `Init || allowed.contains dep.module do
        throwError "Forbidden dependency: {name} imports {dep.module}"
  let some dir := (← IO.FS.realPath (← getFileName)).parent | throwError "Missing source directory"
  for file in ← dir.walkDir do
    if file.extension == some "lean" then
      let suffix := (file.withExtension "").components.drop dir.components.length
      let mod := suffix.foldl Name.str `PhComplianceLean
      unless mod == `PhComplianceLean.Architecture || header.moduleNames.contains mod do
        throwError "Unaccounted statutory module: {mod}"
  let statRoot : Name := `PhComplianceLean
  let policyRoot : Name := `PhPlatformPolicies
  let useCasesRoot : Name := `UseCases
  for i in [:header.moduleNames.size] do
    let name := header.moduleNames[i]!
    unless statRoot.isPrefixOf name do continue
    for dep in header.moduleData[i]!.imports do
      let target := dep.module
      if policyRoot.isPrefixOf target then
        throwError "Forbidden provider dependency: {name} imports {target}"
      if useCasesRoot.isPrefixOf target then
        throwError "Forbidden use-case dependency: {name} imports {target}"
      unless target == `Init ||
          (name == `PhComplianceLean.Architecture && target == `Lean.Elab.Command) ||
          statRoot.isPrefixOf target do
        throwError "Forbidden dependency: {name} imports {target}"
  for dep in header.imports do
    let target := dep.module
    if policyRoot.isPrefixOf target then
      throwError "Forbidden provider dependency: PhComplianceLean.Architecture imports {target}"
    if useCasesRoot.isPrefixOf target then
      throwError "Forbidden use-case dependency: PhComplianceLean.Architecture imports {target}"
    unless target == `Init || target == `Lean.Elab.Command || statRoot.isPrefixOf target do
      throwError "Forbidden dependency: PhComplianceLean.Architecture imports {target}"
