import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.ShockRadar

  Issue #4: Transitive Regulatory Shock Blast-Radius & Suspended-Rule Suppression.

  DISCLAIMER: Tier 2 formal rule proof (internal model consistency only) — NOT official
  Philippine law, NOT legal or tax advice, and NOT reviewed by independent Philippine IBP
  counsel or a PRC CPA. Authoritative primary source mappings for each `citationId` live
  in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.ShockRadar

open PhComplianceLean

/-- A tracked regulatory or provider source node in the shock-radar dependency graph.
    Note: `issuanceDate` and `effectiveDate` remain strictly separate (`none` when unstated;
    issuance dates are never substituted for statutory effectivity). -/
structure SourceNode where
  id : String
  layer : EvidenceLayer
  issuanceDate : Option String
  effectiveDate : Option String
  status : RuleStatus
  deriving DecidableEq, Repr

/-- A compliance rule and the upstream citation/rule IDs it depends on. -/
structure RuleDependency where
  ruleId : String
  dependsOn : List String
  layer : EvidenceLayer
  deriving DecidableEq, Repr

/-- A published documentation slug and the citation/rule IDs it references. -/
structure DocDependency where
  docSlug : String
  cites : List String
  deriving DecidableEq, Repr

/-- True whenever a source's lifecycle status indicates a shock or unverified state
    (`suspended`, `superseded`, or `unreviewed`) that invalidates green assurance. -/
def isChangedStatus : RuleStatus → Bool
  | .active => false
  | .suspended => true
  | .superseded => true
  | .unreviewed => true

/-- Extract all source IDs currently in a changed/non-active status. -/
def changedSourceIds (sources : List SourceNode) : List String :=
  (sources.filter (fun s => isChangedStatus s.status)).map (fun s => s.id)

/-- Direct blast-radius over compliance rules: returns every `ruleId` whose `dependsOn`
    intersects `changedIds`. -/
def impactedRules (changedIds : List String) (rules : List RuleDependency) : List String :=
  (rules.filter (fun r => r.dependsOn.any (fun sid => changedIds.contains sid))).map (fun r => r.ruleId)

/-- Direct blast-radius over documentation guides: returns every `docSlug` whose `cites`
    intersects `changedIds`. -/
def impactedDocs (changedIds : List String) (docs : List DocDependency) : List String :=
  (docs.filter (fun d => d.cites.any (fun sid => changedIds.contains sid))).map (fun d => d.docSlug)

/-- One hop of transitive shock propagation: preserves existing changed IDs and appends
    all newly impacted downstream rules. -/
def expandShockStep (changedIds : List String) (rules : List RuleDependency) : List String :=
  changedIds ++ impactedRules changedIds rules

/-- Bounded transitive blast-radius closure across `steps` dependency hops. -/
def transitiveImpactedIds : Nat → List String → List RuleDependency → List String
  | 0, changedIds, _ => changedIds
  | n + 1, changedIds, rules =>
      transitiveImpactedIds n (expandShockStep changedIds rules) rules

/-- Fail-closed health predicate for a single dependency ID:
    returns `true` iff `sid` exists in `sources` AND no matching node in `sources`
    has a changed/non-active status (`suspended | superseded | unreviewed`). -/
def isSourceHealthy (sources : List SourceNode) (sid : String) : Bool :=
  sources.any (fun s => s.id == sid) &&
  sources.all (fun s => !(s.id == sid) || !isChangedStatus s.status)

/-- Green readiness badge gate: returns `false` if ANY dependency in `depIds` has status
    `suspended | superseded | unreviewed` or is missing from `sources`. -/
def canShowGreenBadge (sources : List SourceNode) (depIds : List String) : Bool :=
  depIds.all (fun sid => isSourceHealthy sources sid)

/-- Overdue alert gate: suppresses overdue alerts whenever a source rule is `suspended`,
    `superseded`, or `unreviewed`. -/
def emitsOverdueAlert (s : SourceNode) : Bool :=
  match s.status with
  | .active => true
  | .suspended | .superseded | .unreviewed => false

/-- Pointwise provider-policy shock update: mutates ONLY nodes in layer `P` (`.providerPolicy`)
    matching `providerId`, leaving every statutory (`.lawRegulator`) and other-layer node intact. -/
def applyProviderShockNode (providerId : String) (newStatus : RuleStatus) (s : SourceNode) : SourceNode :=
  if s.layer == .providerPolicy && s.id == providerId then
    { s with status := newStatus }
  else
    s

/-- Apply a mutable provider-policy shock across the source graph without touching
    statutory (`.lawRegulator`) nodes. -/
def applyProviderShock (sources : List SourceNode) (providerId : String) (newStatus : RuleStatus) : List SourceNode :=
  sources.map (applyProviderShockNode providerId newStatus)

/-! ## Universal Invariant Theorems -/

/-- Theorem 1 (Blast-Radius Completeness): If `sid ∈ changedIds`, `sid ∈ r.dependsOn`,
    and `r ∈ rules`, then `r.ruleId` is guaranteed to appear in `impactedRules changedIds rules`. -/
theorem blast_radius_complete
    (changedIds : List String) (rules : List RuleDependency)
    (r : RuleDependency) (sid : String)
    (hSidChanged : sid ∈ changedIds)
    (hSidDep : sid ∈ r.dependsOn)
    (hRuleIn : r ∈ rules) :
    r.ruleId ∈ impactedRules changedIds rules := by
  unfold impactedRules
  refine List.mem_map.mpr ?_
  refine ⟨r, ?_, rfl⟩
  refine List.mem_filter.mpr ⟨hRuleIn, ?_⟩
  refine List.any_eq_true.mpr ⟨sid, hSidDep, ?_⟩
  exact List.elem_eq_true_of_mem hSidChanged

/-- Corollary 1a (Documentation Blast-Radius Completeness): Any doc citing a changed source
    is guaranteed to appear in `impactedDocs changedIds docs`. -/
theorem doc_blast_radius_complete
    (changedIds : List String) (docs : List DocDependency)
    (d : DocDependency) (sid : String)
    (hSidChanged : sid ∈ changedIds)
    (hSidCite : sid ∈ d.cites)
    (hDocIn : d ∈ docs) :
    d.docSlug ∈ impactedDocs changedIds docs := by
  unfold impactedDocs
  refine List.mem_map.mpr ?_
  refine ⟨d, ?_, rfl⟩
  refine List.mem_filter.mpr ⟨hDocIn, ?_⟩
  refine List.any_eq_true.mpr ⟨sid, hSidCite, ?_⟩
  exact List.elem_eq_true_of_mem hSidChanged

/-- Corollary 1b (Transitive Monotonicity): Every already-changed ID remains present
    after any number of transitive propagation hops. -/
theorem transitive_blast_radius_monotone
    (steps : Nat) (changedIds : List String) (rules : List RuleDependency) (sid : String)
    (hIn : sid ∈ changedIds) :
    sid ∈ transitiveImpactedIds steps changedIds rules := by
  induction steps generalizing changedIds with
  | zero => exact hIn
  | succ n ih =>
    unfold transitiveImpactedIds
    apply ih
    unfold expandShockStep
    exact List.mem_append_left _ hIn

/-- Corollary 1c (Two-Hop Transitive Blast-Radius): A shock on `sid` affecting `r1`
    propagates transitively to any downstream rule `r2` depending on `r1.ruleId`. -/
theorem transitive_blast_radius_two_hop
    (changedIds : List String) (rules : List RuleDependency)
    (r1 r2 : RuleDependency) (sid : String)
    (hSidChanged : sid ∈ changedIds)
    (hSidDep1 : sid ∈ r1.dependsOn)
    (hR1In : r1 ∈ rules)
    (hR1Dep2 : r1.ruleId ∈ r2.dependsOn)
    (hR2In : r2 ∈ rules) :
    r2.ruleId ∈ transitiveImpactedIds 2 changedIds rules := by
  have h1 : r1.ruleId ∈ expandShockStep changedIds rules := by
    unfold expandShockStep
    exact List.mem_append_right _ (blast_radius_complete changedIds rules r1 sid hSidChanged hSidDep1 hR1In)
  have h2 : r2.ruleId ∈ expandShockStep (expandShockStep changedIds rules) rules := by
    unfold expandShockStep
    exact List.mem_append_right _
      (blast_radius_complete (expandShockStep changedIds rules) rules r2 r1.ruleId h1 hR1Dep2 hR2In)
  simpa [transitiveImpactedIds] using h2

/-- Theorem 2 (Suspended-Rule Overdue Suppression): Any source node with status `.suspended`
    (e.g., RMC 113-2026 online badge suspension) NEVER emits an overdue alert. -/
theorem suspended_rule_never_emits_overdue_task
    (s : SourceNode) (hSuspended : s.status = .suspended) :
    emitsOverdueAlert s = false := by
  unfold emitsOverdueAlert
  rw [hSuspended]

/-- Corollary 2a (Superseded-Rule Overdue Suppression): Any source node with status `.superseded`
    (e.g., abolished BIR ARF 500 under R.A. 11976 §34) NEVER emits an overdue alert. -/
theorem superseded_rule_never_emits_overdue_task
    (s : SourceNode) (hSuperseded : s.status = .superseded) :
    emitsOverdueAlert s = false := by
  unfold emitsOverdueAlert
  rw [hSuperseded]

/-- Corollary 2b (General Changed-Status Overdue Suppression): Any node with `isChangedStatus = true`
    NEVER emits an overdue alert. -/
theorem changed_status_never_emits_overdue_task
    (s : SourceNode) (hChanged : isChangedStatus s.status = true) :
    emitsOverdueAlert s = false := by
  cases hst : s.status <;> simp [isChangedStatus, emitsOverdueAlert, hst] at hChanged ⊢

/-- Theorem 3 (Stale-Rule Green-Badge Block): If ANY dependency in `depIds` corresponds to a
    source node in `sources` whose status is changed (`suspended | superseded | unreviewed`),
    then `canShowGreenBadge sources depIds = false`. -/
theorem stale_rule_blocks_green_badge
    (sources : List SourceNode) (depIds : List String) (s : SourceNode)
    (hIn : s ∈ sources) (hDep : s.id ∈ depIds)
    (hChanged : isChangedStatus s.status = true) :
    canShowGreenBadge sources depIds = false := by
  cases hBadge : canShowGreenBadge sources depIds with
  | false => rfl
  | true =>
    unfold canShowGreenBadge at hBadge
    have hHealthy : isSourceHealthy sources s.id = true :=
      List.all_eq_true.mp hBadge s.id hDep
    unfold isSourceHealthy at hHealthy
    have hAll : sources.all (fun x => !(x.id == s.id) || !isChangedStatus x.status) = true :=
      (Bool.and_eq_true _ _).mp hHealthy |>.2
    have hAtS : (!(s.id == s.id) || !isChangedStatus s.status) = true :=
      List.all_eq_true.mp hAll s hIn
    simp [hChanged] at hAtS

/-- Corollary 3a (Missing-Dependency Green-Badge Block): If ANY dependency in `depIds`
    is absent from `sources`, then `canShowGreenBadge sources depIds = false`. -/
theorem missing_dependency_blocks_green_badge
    (sources : List SourceNode) (depIds : List String) (sid : String)
    (hDep : sid ∈ depIds) (hMissing : ∀ s ∈ sources, s.id ≠ sid) :
    canShowGreenBadge sources depIds = false := by
  cases hBadge : canShowGreenBadge sources depIds with
  | false => rfl
  | true =>
    unfold canShowGreenBadge at hBadge
    have hHealthy : isSourceHealthy sources sid = true :=
      List.all_eq_true.mp hBadge sid hDep
    unfold isSourceHealthy at hHealthy
    have hAny : sources.any (fun s => s.id == sid) = true :=
      (Bool.and_eq_true _ _).mp hHealthy |>.1
    rcases List.any_eq_true.mp hAny with ⟨s, hsIn, hsEq⟩
    exact absurd (beq_iff_eq.mp hsEq) (hMissing s hsIn)

/-- Theorem 4 (Layer Isolation): Applying a provider-policy shock (`layer = .providerPolicy`)
    NEVER mutates, deletes, reorders, or injects any statutory (`layer = .lawRegulator`) node. -/
theorem provider_policy_change_never_mutates_statutory_layer
    (sources : List SourceNode) (providerId : String) (newStatus : RuleStatus) :
    (applyProviderShock sources providerId newStatus).filter (fun s => s.layer == .lawRegulator) =
    sources.filter (fun s => s.layer == .lawRegulator) := by
  induction sources with
  | nil => rfl
  | cons s rest ih =>
    unfold applyProviderShock at ih ⊢
    cases hLayer : s.layer <;>
      simp [applyProviderShockNode, hLayer, ih]
    split <;> simp [hLayer, ih]

/-- Corollary 4a (Pointwise Statutory Immutability): Every statutory node in `sources`
    remains verbatim in `applyProviderShock sources providerId newStatus`. -/
theorem statutory_node_unchanged_under_provider_shock
    (sources : List SourceNode) (providerId : String) (newStatus : RuleStatus) (s : SourceNode)
    (hIn : s ∈ sources) (hLaw : s.layer = .lawRegulator) :
    s ∈ applyProviderShock sources providerId newStatus := by
  unfold applyProviderShock
  refine List.mem_map.mpr ⟨s, hIn, ?_⟩
  unfold applyProviderShockNode
  simp [hLaw]

/-! ## Fail-Closed Negative & Concrete Synthetic Checks (`by decide`) -/

/-- Synthetic regulatory & provider source graph (no URLs, no PII). -/
def sampleShockSources : List SourceNode := [
  { id := "CIT-RA-11976", layer := .lawRegulator,
    issuanceDate := some "2024-01-05", effectiveDate := some "2024-01-22", status := .active },
  { id := "CIT-RMC-91-2024", layer := .lawRegulator,
    issuanceDate := some "2024-08-19", effectiveDate := none, status := .active },
  { id := "CIT-RMC-113-2026", layer := .lawRegulator,
    issuanceDate := some "2026-10-26", effectiveDate := none, status := .suspended },
  { id := "CIT-BIR-ARF-500-LEGACY", layer := .lawRegulator,
    issuanceDate := none, effectiveDate := some "2024-01-22", status := .superseded },
  { id := "CIT-BSP-1198", layer := .providerPolicy,
    issuanceDate := none, effectiveDate := none, status := .active }
]

/-- Synthetic downstream rule graph for transitive blast-radius checks. -/
def sampleShockRules : List RuleDependency := [
  { ruleId := "RULE-ONLINE-BADGE", dependsOn := ["CIT-RMC-113-2026"], layer := .lawRegulator },
  { ruleId := "RULE-STOREFRONT-READY", dependsOn := ["RULE-ONLINE-BADGE", "CIT-RMC-91-2024"], layer := .lawRegulator },
  { ruleId := "RULE-EOPT-INVOICING", dependsOn := ["CIT-RA-11976"], layer := .lawRegulator }
]

/-- Synthetic documentation dependency graph. -/
def sampleShockDocs : List DocDependency := [
  { docSlug := "entity-tax-location-jurisdiction", cites := ["CIT-RA-11976", "CIT-RMC-113-2026"] },
  { docSlug := "data-privacy-npc-compliance", cites := ["CIT-RA-10173"] }
]

/-- Negative check 1: A suspended citation (`CIT-RMC-113-2026`) blocks the green badge
    AND suppresses overdue alerts. -/
theorem neg_suspended_rmc_113_blocks_green_and_overdue :
    canShowGreenBadge sampleShockSources ["CIT-RA-11976", "CIT-RMC-113-2026"] = false ∧
    emitsOverdueAlert ({
      id := "CIT-RMC-113-2026", layer := .lawRegulator,
      issuanceDate := some "2026-10-26", effectiveDate := none, status := .suspended
    }) = false := by
  decide

/-- Negative check 2: A superseded citation (`CIT-BIR-ARF-500-LEGACY`) blocks the green badge
    AND suppresses overdue alerts. -/
theorem neg_superseded_arf_500_blocks_green_and_overdue :
    canShowGreenBadge sampleShockSources ["CIT-BIR-ARF-500-LEGACY"] = false ∧
    emitsOverdueAlert ({
      id := "CIT-BIR-ARF-500-LEGACY", layer := .lawRegulator,
      issuanceDate := none, effectiveDate := some "2024-01-22", status := .superseded
    }) = false := by
  decide

/-- Negative check 3: A missing/untracked citation ID fails closed and blocks the green badge. -/
theorem neg_missing_citation_blocks_green_badge :
    canShowGreenBadge sampleShockSources ["CIT-RA-11976", "CIT-UNTRACKED-RULE"] = false := by
  decide

/-- Negative check 4: A provider shock attempting to target a statutory citation ID
    (`CIT-RA-11976`) leaves the statutory node active and unmodified, while targeting
    a `.providerPolicy` node (`CIT-BSP-1198`) updates only that provider node. -/
theorem neg_provider_shock_cannot_mutate_statutory_id :
    (applyProviderShock sampleShockSources "CIT-RA-11976" .suspended == sampleShockSources) = true ∧
    canShowGreenBadge (applyProviderShock sampleShockSources "CIT-BSP-1198" .suspended) ["CIT-BSP-1198"] = false ∧
    canShowGreenBadge (applyProviderShock sampleShockSources "CIT-BSP-1198" .suspended) ["CIT-RA-11976"] = true := by
  decide

/-- Concrete check 5: Transitive shock propagation carries `CIT-RMC-113-2026` across two hops
    (`RULE-ONLINE-BADGE` → `RULE-STOREFRONT-READY`) and flags dependent documentation. -/
theorem check_transitive_shock_blast_radius :
    ("RULE-STOREFRONT-READY" ∈ transitiveImpactedIds 2 (changedSourceIds sampleShockSources) sampleShockRules) ∧
    ("entity-tax-location-jurisdiction" ∈ impactedDocs (changedSourceIds sampleShockSources) sampleShockDocs) ∧
    ("RULE-EOPT-INVOICING" ∉ transitiveImpactedIds 2 (changedSourceIds sampleShockSources) sampleShockRules) := by
  decide

end PhComplianceLean.Modules.ShockRadar
