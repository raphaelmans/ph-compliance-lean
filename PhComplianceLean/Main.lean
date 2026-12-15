import PhComplianceLean

/-!
  PhComplianceLean.Main
  Executable evaluator over synthetic Philippine startup profiles.
  DISCLAIMER: Experimental R&D output only — NOT legal or tax advice.
-/

open PhComplianceLean
open PhComplianceLean.Checks

def syntheticProfiles : List (String × FounderProfile) := [
  ("synthetic_solo_under_3m_8pct", {
    entity := .soleProp, annualGrossSalesPhp := 1200000, netTaxableIncomePhp := 800000,
    totalAssetsExclLandPhp := 500000, elects8Percent := true, employees := 1, spiRecords := 200,
    highRiskCoreProcessing := false, needsPhGatewayKyb := true, hasMixedOrCrossBorderAmbiguity := false
  }),
  ("synthetic_opc_under_3m_tries_8pct", {
    entity := .opc, annualGrossSalesPhp := 2400000, netTaxableIncomePhp := 1400000,
    totalAssetsExclLandPhp := 2000000, elects8Percent := true, employees := 5, spiRecords := 1200,
    highRiskCoreProcessing := false, needsPhGatewayKyb := true, hasMixedOrCrossBorderAmbiguity := false
  }),
  ("synthetic_corp_over_3m_high_risk", {
    entity := .corp, annualGrossSalesPhp := 18000000, netTaxableIncomePhp := 6500000,
    totalAssetsExclLandPhp := 25000000, elects8Percent := false, employees := 35, spiRecords := 5000,
    highRiskCoreProcessing := true, needsPhGatewayKyb := true, hasMixedOrCrossBorderAmbiguity := false
  }),
  ("synthetic_ambiguous_cross_border", {
    entity := .opc, annualGrossSalesPhp := 6000000, netTaxableIncomePhp := 3000000,
    totalAssetsExclLandPhp := 4000000, elects8Percent := false, employees := 3, spiRecords := 300,
    highRiskCoreProcessing := false, needsPhGatewayKyb := false, hasMixedOrCrossBorderAmbiguity := true
  })
]

def q (s : String) : String := "\"" ++ s ++ "\""

def stepListJson (xs : List StepId) : String :=
  "[" ++ String.intercalate ", " (xs.map (fun s => q s.code)) ++ "]"

def profileJson (name : String) (p : FounderProfile) : String :=
  let regime := classifyTaxRegime p
  let steps := generateChecklist p
  "{" ++ q "profile" ++ ": " ++ q name ++
  ", " ++ q "taxRegime" ++ ": " ++ q regime.code ++
  ", " ++ q "requiresVat" ++ ": " ++ toString (requiresVat p) ++
  ", " ++ q "requiresNpcDpo" ++ ": " ++ toString (requiresNpcDpoRegistration p) ++
  ", " ++ q "prereqsValid" ++ ": " ++ toString (checklistRespectsPrereqs steps) ++
  ", " ++ q "steps" ++ ": " ++ stepListJson steps ++ "}"

def main : IO Unit := do
  let items := syntheticProfiles.map (fun (n, p) => profileJson n p)
  IO.println ("{" ++ q "disclaimer" ++ ": " ++ q "Experimental Lean 4 research output only - NOT legal or tax advice." ++
    ", " ++ q "firewallPasses" ++ ": " ++ toString (firewallPasses samplePublishedDocs) ++
    ", " ++ q "citationsPass" ++ ": " ++ toString (citationsPass sampleRegistry samplePublishedDocs) ++
    ", " ++ q "reviewAttributionHonest" ++ ": " ++ toString (reviewAttributionHonest samplePublishedDocs) ++
    ", " ++ q "profiles" ++ ": [" ++ String.intercalate ", " items ++ "]}")
