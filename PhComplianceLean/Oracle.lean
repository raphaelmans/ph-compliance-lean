import PhComplianceLean.Model

/-! Neutral legal input codec. -/
namespace PhComplianceLean.Oracle

def parseBool (s : String) : Option Bool :=
  if s == "true" then some true else if s == "false" then some false else none

def parseEntity (s : String) : Option EntityType :=
  match s with | "soleProp" => some .soleProp | "opc" => some .opc | "corp" => some .corp | _ => none

def parseLocality (s : String) : Option LocalityStatus :=
  match s with | "resolved" => some .resolved | "unknown" => some .unknown | _ => none

def parsePremises (s : String) : Option PremisesUseStatus :=
  match s with | "allowed" => some .allowed | "unknown" => some .unknown | _ => none

def parseTin (s : String) : Option TinStatus :=
  match s with | "absent" => some .absent | "existsStatusOnly" => some .existsStatusOnly | "unknown" => some .unknown | _ => none

def parseCommencement (s : String) : Option CommencementTrigger :=
  match s with
  | "notYet" => some .notYet
  | "firstSaleOccurred" => some .firstSaleOccurred
  | "regDocIssued30DayClock" => some .regDocIssued30DayClock
  | "unknown" => some .unknown
  | _ => none

def optToExcept {α : Type} (o : Option α) (err : String) : Except String α :=
  match o with | some v => .ok v | none => .error err

def parseFacts (tokens : List String) : Except String FounderProfile :=
  match tokens with
  | [eS, salesS, netS, assetsS, e8S, empS, spiS, hrS, ambS, locS, premS, tinS, commS] => do
    let entity ← optToExcept (parseEntity eS) ("invalid entity: " ++ eS)
    let sales ← optToExcept salesS.toNat? ("invalid sales: " ++ salesS)
    let netInc ← optToExcept netS.toNat? ("invalid netIncome: " ++ netS)
    let assets ← optToExcept assetsS.toNat? ("invalid assets: " ++ assetsS)
    let elects8 ← optToExcept (parseBool e8S) ("invalid elects8: " ++ e8S)
    let emp ← optToExcept empS.toNat? ("invalid employees: " ++ empS)
    let spi ← optToExcept spiS.toNat? ("invalid spiRecords: " ++ spiS)
    let highRisk ← optToExcept (parseBool hrS) ("invalid highRisk: " ++ hrS)
    let amb ← optToExcept (parseBool ambS) ("invalid ambiguous: " ++ ambS)
    let loc ← optToExcept (parseLocality locS) ("invalid locality: " ++ locS)
    let prem ← optToExcept (parsePremises premS) ("invalid premises: " ++ premS)
    let tin ← optToExcept (parseTin tinS) ("invalid tin: " ++ tinS)
    let comm ← optToExcept (parseCommencement commS) ("invalid commencement: " ++ commS)
    return {
      entity := entity, annualGrossSalesPhp := sales, netTaxableIncomePhp := netInc,
      totalAssetsExclLandPhp := assets, elects8Percent := elects8, employees := emp,
      spiRecords := spi, highRiskCoreProcessing := highRisk,
      hasMixedOrCrossBorderAmbiguity := amb, locality := loc, premisesUse := prem,
      existingTin := tin, commencement := comm
    }
  | _ => Except.error ("expected 13 fields, got " ++ toString tokens.length)

end PhComplianceLean.Oracle
