import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.AiGovernancePrivacy

  Issue #13: Model AI Automated Decision-Making, Profiling & LLM SPI Redaction Guardrails
  (R.A. 10173 §§11–13, 16, 20–21; NPC Circular No. 2022-04; NPC Advisory No. 2024-04;
  and sector-regulator escalation for healthcare, financial/credit, and legal-advice AI).

  DISCLAIMER: Tier 2 formal rule proof (internal model consistency only) — NOT official
  Philippine law, NOT legal or privacy advice, and NOT reviewed by independent Philippine
  IBP counsel or a certified DPO. Authoritative primary source mappings for each
  `SourceAnchor.citationId` live exclusively in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.AiGovernancePrivacy

open PhComplianceLean

/-- Source anchor: Data Privacy Act of 2012 (R.A. 10173 §§11–13, 16, 20–21) — lawful basis
    requirements for sensitive personal information (§13), data subject rights (§16),
    security measures (§20), and accountability for third-party / cross-border transfers (§21). -/
def ra10173SpiAndTransferAnchor : SourceAnchor :=
  { citationId := "CIT-RA-10173"
    layer := .lawRegulator
    effectiveDate := some "2012-09-08"
    status := .active }

/-- Source anchor: NPC Circular No. 2022-04 — mandatory registration of DPO/DPS and NPC
    notification obligations for automated decision-making or profiling operations that
    significantly affect data subjects. Effective date left `none` and status `.unreviewed`
    pending primary signed PDF and independent IBP counsel verification. -/
def npcCircular202204AdmAnchor : SourceAnchor :=
  { citationId := "CIT-NPC-2022-04"
    layer := .lawRegulator
    effectiveDate := none
    status := .unreviewed }

/-- Source anchor: NPC Advisory No. 2024-04 — AI systems processing personal data, including
    transparency, human-in-the-loop / human-review safeguards, and data-minimization controls
    for automated decision-making and generative AI / LLM pipelines. Status `.unreviewed`
    pending primary signed PDF and independent IBP counsel verification. -/
def npcAdvisory202404AiAnchor : SourceAnchor :=
  { citationId := "CIT-NPC-2024-04"
    layer := .lawRegulator
    effectiveDate := none
    status := .unreviewed }

/-- Source anchor: Layer `U` (`.unresolved`, `.unreviewed`) escalation hook for regulated
    vertical AI applications (healthcare/medical under DOH/FDA/PRC, financial/credit/lending
    under BSP/SEC/CIC, and legal-advice/UPL boundaries under the Supreme Court / CPRA).
    Type-enforced to fail closed to `.unknownEscalateSectorRegulator`. -/
def regulatedVerticalAiEscalationAnchor : SourceAnchor :=
  { citationId := "CIT-AI-VERTICAL-SECTOR-U"
    layer := .unresolved
    effectiveDate := none
    status := .unreviewed }

/-- Bounded AI deployment vertical classification (zero PII). -/
inductive AiVertical where
  | generalProductivity
  | healthcareMedical
  | financialCreditLending
  | legalAdviceUpl
  deriving DecidableEq, Repr

/-- True iff the AI vertical touches a separately regulated Philippine sector requiring
    sector-specific statutory and regulatory escalation beyond baseline DPA/NPC rules. -/
def AiVertical.isRegulated : AiVertical → Bool
  | .generalProductivity => false
  | .healthcareMedical => true
  | .financialCreditLending => true
  | .legalAdviceUpl => true

/-- Source-anchor mapping for each AI vertical. -/
def AiVertical.sourceAnchor : AiVertical → SourceAnchor
  | .generalProductivity => npcAdvisory202404AiAnchor
  | .healthcareMedical => regulatedVerticalAiEscalationAnchor
  | .financialCreditLending => regulatedVerticalAiEscalationAnchor
  | .legalAdviceUpl => regulatedVerticalAiEscalationAnchor

/-- Categorical disposition for vertical AI deployment review.
    Regulated verticals MUST return `.unknownEscalateSectorRegulator` so the model never
    fabricates green clearance across DOH/FDA/PRC, BSP/SEC, or Supreme Court / CPRA UPL bounds. -/
inductive VerticalAiDisposition where
  | baselineDpaAndNpcGuardrailsOnly
  | unknownEscalateSectorRegulator
  deriving DecidableEq, Repr

/-- True iff vertical AI evaluation returned the fail-closed Layer `U` escalation variant. -/
def VerticalAiDisposition.isUnknown : VerticalAiDisposition → Bool
  | .baselineDpaAndNpcGuardrailsOnly => false
  | .unknownEscalateSectorRegulator => true

/-- Categorical LLM prompt / API invocation guardrail flags (zero SPI; boolean indicators only). -/
structure LlmCallRequest where
  containsRawSpiOrPrivileged : Bool
  hasSec13Basis : Bool
  hasCrossBorderSafeguards : Bool
  hasRedactionOrNoTraining : Bool
  isExternalThirdPartyApi : Bool
  deriving DecidableEq, Repr

/-- Categorical configuration for automated decision-making (ADM) and profiling workflows. -/
structure AutomatedDecisionConfig where
  usesProfilingOrAutomatedDecision : Bool
  significantlyAffectsDataSubject : Bool
  deriving DecidableEq, Repr

/-- Required NPC Circular 2022-04 & NPC Advisory 2024-04 governance obligations for ADM. -/
structure AdmObligation where
  requiresNpcNotification : Bool
  requiresHumanReviewRight : Bool
  deriving DecidableEq, Repr

/-- Deterministic evaluator for automated decision-making / profiling obligations
    (NPC Circular No. 2022-04 & NPC Advisory No. 2024-04).
    When profiling or automated decision-making significantly affects a data subject,
    BOTH NPC notification and the data subject's right to human review / intervention
    are unconditionally triggered. -/
def evaluateAdm (cfg : AutomatedDecisionConfig) : AdmObligation :=
  let triggersSignificantAdm :=
    cfg.usesProfilingOrAutomatedDecision && cfg.significantlyAffectsDataSubject
  { requiresNpcNotification := triggersSignificantAdm
    requiresHumanReviewRight := triggersSignificantAdm }

/-- Deterministic fail-closed LLM call guardrail evaluator
    (R.A. 10173 §§13, 20–21 & NPC Advisory No. 2024-04):
    - If `isExternalThirdPartyApi = true` AND `containsRawSpiOrPrivileged = true`, returns
      `false` unless ALL THREE of `hasSec13Basis`, `hasCrossBorderSafeguards`, and
      `hasRedactionOrNoTraining` are `true`.
    - If `isExternalThirdPartyApi = false` AND `containsRawSpiOrPrivileged = true`, still
      requires an R.A. 10173 §13 lawful basis (`hasSec13Basis = true`).
    - If `containsRawSpiOrPrivileged = false`, passes the SPI redaction gate (subject to
      general R.A. 10173 §12 / §20 baseline obligations outside this predicate). -/
def llmCallAllowed (req : LlmCallRequest) : Bool :=
  if req.isExternalThirdPartyApi && req.containsRawSpiOrPrivileged then
    req.hasSec13Basis && req.hasCrossBorderSafeguards && req.hasRedactionOrNoTraining
  else if req.containsRawSpiOrPrivileged then
    req.hasSec13Basis
  else
    true

/-- Deterministic fail-closed vertical AI sector evaluator.
    Regulated verticals (`healthcareMedical`, `financialCreditLending`, `legalAdviceUpl`)
    ALWAYS return `.unknownEscalateSectorRegulator`; only `generalProductivity` stays within
    the baseline DPA / NPC guardrails envelope. -/
def evaluateVerticalAi : AiVertical → VerticalAiDisposition
  | .generalProductivity => .baselineDpaAndNpcGuardrailsOnly
  | .healthcareMedical => .unknownEscalateSectorRegulator
  | .financialCreditLending => .unknownEscalateSectorRegulator
  | .legalAdviceUpl => .unknownEscalateSectorRegulator

/-- Combined AI green-clearance gate: fails closed (`false`) whenever the vertical escalates
    to an external sector regulator OR the LLM invocation fails SPI/redaction guardrails. -/
def canEmitAiGreenClearance (v : AiVertical) (req : LlmCallRequest) : Bool :=
  match evaluateVerticalAi v with
  | .unknownEscalateSectorRegulator => false
  | .baselineDpaAndNpcGuardrailsOnly => llmCallAllowed req

/-! ### Required Universal Theorems -/

/-- Required Universal Theorem 1 (NPC Circular No. 2022-04 & NPC Advisory No. 2024-04):
    For every `AutomatedDecisionConfig`, whenever `usesProfilingOrAutomatedDecision = true`
    AND `significantlyAffectsDataSubject = true`, `evaluateAdm` triggers BOTH
    `requiresNpcNotification = true` AND `requiresHumanReviewRight = true`. -/
theorem significantAutomatedDecision_triggersNpcNotificationAndHumanReview
    (cfg : AutomatedDecisionConfig)
    (hUses : cfg.usesProfilingOrAutomatedDecision = true)
    (hSig : cfg.significantlyAffectsDataSubject = true) :
    (evaluateAdm cfg).requiresNpcNotification = true ∧
    (evaluateAdm cfg).requiresHumanReviewRight = true := by
  simp [evaluateAdm, hUses, hSig]

/-- Required Universal Theorem 2 (R.A. 10173 §§13, 20–21 & NPC Advisory No. 2024-04):
    For every external third-party LLM API call containing raw SPI or privileged data,
    `llmCallAllowed` returns `false` whenever ANY of `hasSec13Basis`,
    `hasCrossBorderSafeguards`, or `hasRedactionOrNoTraining` is `false`. -/
theorem externalLlmApi_blocksRawSpiWithoutSec13AndSafeguards
    (req : LlmCallRequest)
    (hExt : req.isExternalThirdPartyApi = true)
    (hSpi : req.containsRawSpiOrPrivileged = true)
    (hMissing : req.hasSec13Basis = false ∨
                req.hasCrossBorderSafeguards = false ∨
                req.hasRedactionOrNoTraining = false) :
    llmCallAllowed req = false := by
  unfold llmCallAllowed
  simp only [hExt, hSpi, Bool.and_self, ↓reduceIte]
  rcases hMissing with h13 | hCb | hRed
  · simp [h13]
  · simp [hCb]
  · simp [hRed]

/-- Required Universal Theorem 3 (Layer `U` Regulated Vertical AI Fail-Closed Escalation):
    Every regulated AI vertical (`healthcareMedical`, `financialCreditLending`, or
    `legalAdviceUpl`) unconditionally evaluates to `.unknownEscalateSectorRegulator`
    (never `.baselineDpaAndNpcGuardrailsOnly`), sets `.isUnknown = true`, and blocks
    green clearance for all LLM requests. -/
theorem regulatedVerticalAi_escalatesToSectorRegulatorUnknown
    (v : AiVertical)
    (req : LlmCallRequest)
    (hReg : v = .healthcareMedical ∨ v = .financialCreditLending ∨ v = .legalAdviceUpl) :
    evaluateVerticalAi v = .unknownEscalateSectorRegulator ∧
    evaluateVerticalAi v ≠ .baselineDpaAndNpcGuardrailsOnly ∧
    (evaluateVerticalAi v).isUnknown = true ∧
    canEmitAiGreenClearance v req = false := by
  rcases hReg with rfl | rfl | rfl <;>
    exact ⟨rfl, by decide, rfl, rfl⟩

/-! ### Supplementary Universal Invariants -/

/-- Supplementary Universal Theorem 4 (Exact Necessary & Sufficient Safeguard Characterization):
    An external third-party LLM API call carrying raw SPI or privileged data is allowed
    iff ALL THREE of `hasSec13Basis`, `hasCrossBorderSafeguards`, and
    `hasRedactionOrNoTraining` are `true`. -/
theorem externalLlmApi_rawSpi_allowed_iff_allThreeSafeguards
    (req : LlmCallRequest)
    (hExt : req.isExternalThirdPartyApi = true)
    (hSpi : req.containsRawSpiOrPrivileged = true) :
    llmCallAllowed req = true ↔
      (req.hasSec13Basis = true ∧
       req.hasCrossBorderSafeguards = true ∧
       req.hasRedactionOrNoTraining = true) := by
  unfold llmCallAllowed
  simp [hExt, hSpi, Bool.and_eq_true, and_assoc]

/-- Supplementary Universal Theorem 5 (R.A. 10173 §13 Universal SPI Basis Gate):
    Even for internal / non-external LLM deployments, any prompt carrying raw SPI or
    privileged data is blocked whenever `hasSec13Basis = false`. -/
theorem rawSpi_withoutSec13Basis_alwaysBlocked
    (req : LlmCallRequest)
    (hSpi : req.containsRawSpiOrPrivileged = true)
    (hNo13 : req.hasSec13Basis = false) :
    llmCallAllowed req = false := by
  unfold llmCallAllowed
  cases req.isExternalThirdPartyApi <;>
    simp [hSpi, hNo13]

/-- Supplementary Universal Theorem 6 (Regulated Vertical Predicate Equivalence):
    `v.isRegulated = true` iff `evaluateVerticalAi v = .unknownEscalateSectorRegulator`,
    and every regulated vertical carries a Layer `U` (`.unresolved`) source anchor. -/
theorem regulatedVertical_iff_escalatesUnknown_and_layerU
    (v : AiVertical) :
    (v.isRegulated = true ↔ evaluateVerticalAi v = .unknownEscalateSectorRegulator) ∧
    (v.isRegulated = true → v.sourceAnchor.layer = .unresolved) := by
  cases v <;> decide

/-! ### Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1 (External LLM API + Raw SPI Missing Any Single Safeguard Fails Closed):
    Omitting `hasSec13Basis`, omitting `hasCrossBorderSafeguards`, or omitting
    `hasRedactionOrNoTraining` each causes `llmCallAllowed` to evaluate to `false`,
    even when the remaining two safeguards are `true`. -/
theorem neg_external_llm_raw_spi_missing_any_safeguard_fails :
    let missingSec13 : LlmCallRequest := {
      containsRawSpiOrPrivileged := true
      hasSec13Basis := false
      hasCrossBorderSafeguards := true
      hasRedactionOrNoTraining := true
      isExternalThirdPartyApi := true
    }
    let missingCrossBorder : LlmCallRequest := {
      containsRawSpiOrPrivileged := true
      hasSec13Basis := true
      hasCrossBorderSafeguards := false
      hasRedactionOrNoTraining := true
      isExternalThirdPartyApi := true
    }
    let missingRedaction : LlmCallRequest := {
      containsRawSpiOrPrivileged := true
      hasSec13Basis := true
      hasCrossBorderSafeguards := true
      hasRedactionOrNoTraining := false
      isExternalThirdPartyApi := true
    }
    llmCallAllowed missingSec13 = false ∧
    llmCallAllowed missingCrossBorder = false ∧
    llmCallAllowed missingRedaction = false := by
  decide

/-- Negative Check 2 (Regulated Verticals Always Escalate to Unknown & Block Green Clearance):
    Healthcare/medical, financial/credit/lending, and legal-advice/UPL AI verticals all
    evaluate to `.unknownEscalateSectorRegulator` and fail `canEmitAiGreenClearance` even
    for a clean non-SPI LLM request with all safeguard flags enabled. -/
theorem neg_regulated_verticals_block_green_clearance_even_when_clean :
    let cleanReq : LlmCallRequest := {
      containsRawSpiOrPrivileged := false
      hasSec13Basis := true
      hasCrossBorderSafeguards := true
      hasRedactionOrNoTraining := true
      isExternalThirdPartyApi := true
    }
    evaluateVerticalAi .healthcareMedical = .unknownEscalateSectorRegulator ∧
    evaluateVerticalAi .financialCreditLending = .unknownEscalateSectorRegulator ∧
    evaluateVerticalAi .legalAdviceUpl = .unknownEscalateSectorRegulator ∧
    canEmitAiGreenClearance .healthcareMedical cleanReq = false ∧
    canEmitAiGreenClearance .financialCreditLending cleanReq = false ∧
    canEmitAiGreenClearance .legalAdviceUpl cleanReq = false := by
  decide

/-- Negative Check 3 (Significant ADM Obligations & Internal Unjustified SPI Fail Closed):
    Significant automated decision-making cannot suppress either NPC notification or the
    human-review right, and an internal LLM call with raw SPI but no R.A. 10173 §13 basis
    still evaluates to `false`. -/
theorem neg_significant_adm_obligations_and_internal_raw_spi_fail_closed :
    let sigAdm : AutomatedDecisionConfig := {
      usesProfilingOrAutomatedDecision := true
      significantlyAffectsDataSubject := true
    }
    let internalRawSpiNoBasis : LlmCallRequest := {
      containsRawSpiOrPrivileged := true
      hasSec13Basis := false
      hasCrossBorderSafeguards := true
      hasRedactionOrNoTraining := true
      isExternalThirdPartyApi := false
    }
    (evaluateAdm sigAdm).requiresNpcNotification = true ∧
    (evaluateAdm sigAdm).requiresHumanReviewRight = true ∧
    llmCallAllowed internalRawSpiNoBasis = false := by
  decide

end PhComplianceLean.Modules.AiGovernancePrivacy
