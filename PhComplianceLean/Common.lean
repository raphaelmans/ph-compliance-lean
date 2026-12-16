/-!
  Shared evidence and entity vocabulary

  DISCLAIMER: Experimental operational research model only — NOT official Philippine law,
  NOT legal or tax advice, and NOT reviewed by independent Philippine counsel or a CPA.
  Formal proofs establish internal consistency with this model only.
  Authoritative `.gov.ph` source mappings for each `SourceAnchor.citationId` live in `SOURCES.md`.
-/
namespace PhComplianceLean

/-- Evidence layer taxonomy for statutory rules, illustrations and unknowns. -/
inductive EvidenceLayer where
  | lawRegulator      -- L: statute / regulator rule (pending professional interpretation)
  | localExample      -- E: named local LGU illustration (never exported nationwide)
  | unresolved        -- U: missing fact or open judgment
  deriving DecidableEq, Repr

def EvidenceLayer.code : EvidenceLayer → String
  | .lawRegulator => "L"
  | .localExample => "E"
  | .unresolved => "U"

/-- Lifecycle status of an encoded statutory rule. -/
inductive RuleStatus where
  | active
  | suspended
  | superseded
  | unreviewed
  deriving DecidableEq, Repr

def RuleStatus.code : RuleStatus → String
  | .active => "active"
  | .suspended => "suspended"
  | .superseded => "superseded"
  | .unreviewed => "unreviewed"

/-- Source-lock metadata pinning each rule to a citation ID, layer, optional effective date, and status. -/
structure SourceAnchor where
  citationId : String
  layer : EvidenceLayer
  effectiveDate : Option String
  status : RuleStatus
  deriving DecidableEq, Repr

/-- Philippine business entity types in the bounded digital-business vertical slice. -/
inductive EntityType where
  | soleProp
  | opc
  | corp
  deriving DecidableEq, Repr

end PhComplianceLean
