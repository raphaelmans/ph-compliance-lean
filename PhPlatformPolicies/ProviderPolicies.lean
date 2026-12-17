import PhComplianceLean.Common

/-!
  PhPlatformPolicies.ProviderPolicies

  Issue #3 — Mutable Provider Policy Layer (P) & Explicit Approval-Pending / Unknown States.

  Models bounded Layer-`P` private payment, app-store, creator, and marketplace provider
  preparation rules strictly separate from Layer-`L` Philippine statutory law.

  DISCLAIMER: Tier 2 formal consistency model only — NOT official Philippine law,
  NOT legal or tax advice, and NOT reviewed by independent IBP counsel or a PRC CPA.
  Historical public hypotheses only. First-party versions unverified; see the policy registry.
-/
namespace PhPlatformPolicies.ProviderPolicies

open PhComplianceLean

/-- No statutory layer is representable here. -/
inductive PolicyLayer where
  | providerPolicy | unresolved
  deriving DecidableEq, Repr

def PolicyLayer.code : PolicyLayer → String
  | .providerPolicy => "P"
  | .unresolved => "U"

structure PolicyAnchor where
  citationId : String
  layer : PolicyLayer
  effectiveDate : Option String
  status : RuleStatus
  deriving DecidableEq, Repr

/-- Bounded private provider kinds tracked in the Layer-`P` / Layer-`U` preparation model. -/
inductive ProviderKind where
  | paymongo
  | xenditPh
  | paddleMor
  | appleDeveloper
  | tiktokShop
  | tiktokCreatorRewards
  | grabFoodPh
  | foodpandaPh
  deriving DecidableEq, Repr

def ProviderKind.code : ProviderKind → String
  | .paymongo => "paymongo"
  | .xenditPh => "xenditPh"
  | .paddleMor => "paddleMor"
  | .appleDeveloper => "appleDeveloper"
  | .tiktokShop => "tiktokShop"
  | .tiktokCreatorRewards => "tiktokCreatorRewards"
  | .grabFoodPh => "grabFoodPh"
  | .foodpandaPh => "foodpandaPh"

/-- Immutable source-lock metadata for each provider rule.
    Every provider policy is explicitly tagged Layer `P` (`providerPolicy`) or
    Layer `U` (`unresolved`), NEVER Layer `L` (`lawRegulator`). -/
def ProviderKind.sourceAnchor : ProviderKind → PolicyAnchor
  | .paymongo =>
      { citationId := "CIT-PROV-PAYMONGO-RESTRICTED", layer := .providerPolicy, effectiveDate := none, status := .unreviewed }
  | .xenditPh =>
      { citationId := "CIT-PROV-XENDIT-PH-SOLEPROP", layer := .providerPolicy, effectiveDate := none, status := .unreviewed }
  | .paddleMor =>
      { citationId := "CIT-PROV-PADDLE-MOR", layer := .providerPolicy, effectiveDate := none, status := .unreviewed }
  | .appleDeveloper =>
      { citationId := "CIT-PROV-APPLE-DEV-ORG", layer := .providerPolicy, effectiveDate := none, status := .unreviewed }
  | .tiktokShop =>
      { citationId := "CIT-PROV-TIKTOK-SHOP-PH", layer := .providerPolicy, effectiveDate := none, status := .unreviewed }
  | .tiktokCreatorRewards =>
      { citationId := "CIT-PROV-TIKTOK-CREATOR-REWARDS", layer := .unresolved, effectiveDate := none, status := .unreviewed }
  | .grabFoodPh =>
      { citationId := "CIT-PROV-GRABFOOD-PH", layer := .providerPolicy, effectiveDate := none, status := .unreviewed }
  | .foodpandaPh =>
      { citationId := "CIT-PROV-FOODPANDA-PH", layer := .providerPolicy, effectiveDate := none, status := .unreviewed }

/-- Bounded merchant business categories evaluated against Layer-`P` provider policies. -/
inductive ProviderCategory where
  | saasSubscription
  | physicalGoods
  | cookedFood
  deriving DecidableEq, Repr

def ProviderCategory.code : ProviderCategory → String
  | .saasSubscription => "saasSubscription"
  | .physicalGoods => "physicalGoods"
  | .cookedFood => "cookedFood"

/-- Bounded Layer-`P` / Layer-`U` provider preparation outcome.
    Intentionally excludes any "auto-approved" or "statutory clearance" variant. -/
inductive AccountOutcome where
  | prepReadyForReview
  | approvalPending
  | policyBlocked
  | verifiedNotActivated
  | unknown
  deriving DecidableEq, Repr

def AccountOutcome.code : AccountOutcome → String
  | .prepReadyForReview => "prep_ready_for_review"
  | .approvalPending => "approval_pending"
  | .policyBlocked => "policy_blocked"
  | .verifiedNotActivated => "verified_not_activated"
  | .unknown => "unknown"

/-- Categorical provider-evaluation input (Zero-SPI status flags only). -/
structure ProviderEvalInput where
  provider : ProviderKind
  category : ProviderCategory
  entity : EntityType
  hasDti : Bool
  hasBir2303 : Bool
  hasOwnerId : Bool
  hasSeparateLegalEntity : Bool
  accountVerified : Bool
  isActivated : Bool
  deriving DecidableEq, Repr

/-- Whether all baseline listed onboarding documents are present for the given entity type. -/
def hasListedDocs (p : ProviderEvalInput) : Bool :=
  match p.entity with
  | .soleProp => p.hasDti && p.hasBir2303 && p.hasOwnerId
  | .opc | .corp => p.hasSeparateLegalEntity && p.hasBir2303 && p.hasOwnerId

/-- Restricted business category predicate under Layer-`P` underwriting policies. -/
def isRestrictedCategory (prov : ProviderKind) (cat : ProviderCategory) : Bool :=
  match prov, cat with
  | .paymongo, .saasSubscription => true
  | _, _ => false

/-- No provider evaluation outcome in this model represents automatic provider approval. -/
def isAutoApproved : AccountOutcome → Bool
  | .prepReadyForReview => false
  | .approvalPending => false
  | .policyBlocked => false
  | .verifiedNotActivated => false
  | .unknown => false

/-- Layer-`P` provider policy outcomes NEVER establish Layer-`L` Philippine statutory illegality. -/
def isStatutorilyIllegal : AccountOutcome → Bool
  | .prepReadyForReview => false
  | .approvalPending => false
  | .policyBlocked => false
  | .verifiedNotActivated => false
  | .unknown => false

/-- Apple Developer Program Organization enrollment eligibility (Layer `P`):
    A sole proprietorship operating under a DTI trade name without a separate legal entity
    NEVER satisfies Organization eligibility. -/
def appleOrgEligible (p : ProviderEvalInput) : Bool :=
  match p.entity with
  | .soleProp => false
  | .opc | .corp => p.hasSeparateLegalEntity

/-- Policy outcomes have no authority to change a separately supplied registration
    requirement. No statutory obligation is computed here. -/
def preserveRegistration (externalRequirement : Bool) (_ : AccountOutcome) : Bool :=
  externalRequirement

/-- Deterministic Layer-`P` / Layer-`U` provider preparation evaluator. -/
def evaluateProvider (p : ProviderEvalInput) : AccountOutcome :=
  match p.provider with
  | .paymongo =>
      if p.category == .saasSubscription then
        .approvalPending
      else if hasListedDocs p then
        .prepReadyForReview
      else
        .unknown
  | .xenditPh =>
      if p.entity == .soleProp then
        .policyBlocked
      else if hasListedDocs p then
        .prepReadyForReview
      else
        .unknown
  | .paddleMor =>
      if p.category == .saasSubscription then
        if hasListedDocs p then .prepReadyForReview else .approvalPending
      else
        .policyBlocked
  | .appleDeveloper =>
      if !appleOrgEligible p then
        .policyBlocked
      else if p.hasBir2303 && p.hasOwnerId then
        .approvalPending
      else
        .unknown
  | .tiktokShop =>
      if p.category == .saasSubscription then
        .policyBlocked
      else if hasListedDocs p then
        .prepReadyForReview
      else
        .unknown
  | .tiktokCreatorRewards =>
      .unknown
  | .grabFoodPh =>
      if p.category == .saasSubscription then
        .policyBlocked
      else if p.accountVerified && !p.isActivated then
        .verifiedNotActivated
      else if hasListedDocs p && p.accountVerified && p.isActivated then
        .prepReadyForReview
      else if hasListedDocs p then
        .approvalPending
      else
        .unknown
  | .foodpandaPh =>
      if p.category == .saasSubscription then
        .policyBlocked
      else if p.accountVerified && !p.isActivated then
        .verifiedNotActivated
      else if hasListedDocs p && p.accountVerified && p.isActivated then
        .prepReadyForReview
      else if hasListedDocs p then
        .approvalPending
      else
        .unknown

/-- Only narrow conditions supported by retrieval notes can leave the historical model.
    A gate is a review signal, never a current account determination. -/
def hasNarrowSupport (p : ProviderEvalInput) : Bool :=
  match p.provider with
  | .paymongo | .tiktokShop => p.category == .saasSubscription
  | .xenditPh => p.entity == .soleProp && !p.accountVerified && !p.isActivated
  | .paddleMor => p.category != .saasSubscription
  | .appleDeveloper => p.entity == .soleProp && !p.hasSeparateLegalEntity
  | .foodpandaPh => p.category == .cookedFood && p.accountVerified && !p.isActivated
  | _ => false

def assessPolicy (p : ProviderEvalInput) : AccountOutcome :=
  if hasNarrowSupport p then evaluateProvider p else .unknown

theorem unsupported_policy_is_unknown (p : ProviderEvalInput) (h : hasNarrowSupport p = false) :
    assessPolicy p = .unknown := by
  simp [assessPolicy, h]

theorem unverified_rewards_withheld (p : ProviderEvalInput)
    (h : p.provider = .tiktokCreatorRewards) :
    assessPolicy p = .unknown := by
  apply unsupported_policy_is_unknown
  simp [hasNarrowSupport, h]

/-- The application restriction does not decide the status of an existing account. -/
theorem xendit_existing_account_unresolved (p : ProviderEvalInput)
    (h : p.provider = .xenditPh) (existing : p.accountVerified = true ∨ p.isActivated = true) :
    assessPolicy p = .unknown := by
  apply unsupported_policy_is_unknown
  rcases existing with hv | ha
  · simp [hasNarrowSupport, h, hv]
  · simp [hasNarrowSupport, h, ha]

/-! ### Universal Theorems (Tier 2: Formal Internal Model Consistency) -/

/-- Helper invariant: every provider source anchor belongs strictly outside Layer `L`. -/
theorem provider_anchors_never_law_layer (k : ProviderKind) :
    k.sourceAnchor.layer.code ≠ "L" := by
  cases k <;> decide

/-- Required Theorem 1 (PayMongo Restricted Category):
    PayMongo + `saasSubscription` ALWAYS evaluates to `.approvalPending` (never auto-approved
    and never `.prepReadyForReview`), even when all listed documents (`hasDti`, `hasBir2303`,
    `hasOwnerId`) are `true`. -/
theorem restricted_category_never_auto_approved (p : ProviderEvalInput)
    (hprov : p.provider = .paymongo)
    (hcat : p.category = .saasSubscription) :
    evaluateProvider p = .approvalPending ∧
    evaluateProvider p ≠ .prepReadyForReview ∧
    isAutoApproved (evaluateProvider p) = false := by
  have heval : evaluateProvider p = .approvalPending := by
    unfold evaluateProvider
    rw [hprov, hcat]
    rfl
  rw [heval]
  decide

/-- Non-waiver, conditional on an independent input rather than a statutory assertion. -/
theorem provider_policy_never_waives_statutory_registration (p : ProviderEvalInput)
    (externalRequirement : Bool) :
    preserveRegistration externalRequirement (evaluateProvider p) = externalRequirement ∧
    p.provider.sourceAnchor.layer.code ≠ "L" :=
  ⟨rfl, provider_anchors_never_law_layer p.provider⟩

theorem no_approval_or_illegality (o : AccountOutcome) :
    isAutoApproved o = false ∧ isStatutorilyIllegal o = false := by
  cases o <;> decide

/-- Required Theorem 3 (foodpanda PH Verification ≠ Activation):
    (a) Universally, any verified-but-unactivated foodpanda PH food merchant evaluates to
        `.verifiedNotActivated` (never `.prepReadyForReview`).
    (b) Formally, `accountVerified = true` does NOT imply `isActivated = true`. -/
theorem provider_verification_distinct_from_activation :
    (∀ p : ProviderEvalInput,
      p.provider = .foodpandaPh →
      p.category = .cookedFood →
      p.accountVerified = true →
      p.isActivated = false →
      evaluateProvider p = .verifiedNotActivated ∧
      evaluateProvider p ≠ .prepReadyForReview) ∧
    ¬ (∀ p : ProviderEvalInput,
      p.provider = .foodpandaPh →
      p.accountVerified = true →
      p.isActivated = true) := by
  constructor
  · intro p hprov hcat hver hact
    have heval : evaluateProvider p = .verifiedNotActivated := by
      unfold evaluateProvider
      rw [hprov, hcat, hver, hact]
      rfl
    rw [heval]
    decide
  · intro hall
    let witness : ProviderEvalInput := {
      provider := .foodpandaPh
      category := .cookedFood
      entity := .soleProp
      hasDti := true
      hasBir2303 := true
      hasOwnerId := true
      hasSeparateLegalEntity := false
      accountVerified := true
      isActivated := false
    }
    have hcontra : witness.isActivated = true := hall witness rfl rfl
    cases hcontra

/-- Required Theorem 4 (Apple Developer Organization Eligibility):
    A sole proprietorship with trade name only (`hasSeparateLegalEntity = false`) NEVER
    satisfies Apple Developer Organization eligibility (`appleOrgEligible = false`), and
    evaluates to `.policyBlocked` for Apple Developer Organization enrollment. -/
theorem sole_prop_trade_name_never_apple_org_eligible (p : ProviderEvalInput)
    (hent : p.entity = .soleProp)
    (_hleg : p.hasSeparateLegalEntity = false) :
    appleOrgEligible p = false ∧
    (p.provider = .appleDeveloper → evaluateProvider p = .policyBlocked) := by
  have helig : appleOrgEligible p = false := by
    unfold appleOrgEligible
    rw [hent]
  constructor
  · exact helig
  · intro hprov
    unfold evaluateProvider
    rw [hprov, helig]
    rfl

/-- Required Theorem 5 (Layer P Policy Block ≠ Layer L Statutory Illegality):
    A provider `.policyBlocked` outcome (such as TikTok Shop + SaaS or Xendit PH + Sole Prop)
    NEVER implies Philippine statutory illegality and never originates from Layer `L`. -/
theorem policy_block_never_implies_statutory_illegality (p : ProviderEvalInput)
    (hblock : evaluateProvider p = .policyBlocked) :
    isStatutorilyIllegal (evaluateProvider p) = false ∧
    p.provider.sourceAnchor.layer.code ≠ "L" := by
  refine ⟨?_, provider_anchors_never_law_layer p.provider⟩
  rw [hblock]
  rfl

/-- Universal Theorem 6 (Modeled Xendit PH Sole Prop Exclusion):
    Xendit PH returns `.policyBlocked` for every sole proprietorship without implying
    statutory illegality. -/
theorem xendit_ph_sole_prop_policy_blocked (p : ProviderEvalInput)
    (hprov : p.provider = .xenditPh)
    (hent : p.entity = .soleProp) :
    evaluateProvider p = .policyBlocked ∧
    isStatutorilyIllegal (evaluateProvider p) = false := by
  have heval : evaluateProvider p = .policyBlocked := by
    unfold evaluateProvider
    rw [hprov, hent]
    rfl
  rw [heval]
  decide

/-- Universal Theorem 7 (TikTok Shop + SaaS Subscription Policy Block):
    TikTok Shop returns `.policyBlocked` for SaaS subscriptions as a mutable Layer-`P`
    restriction, never statutory illegality. -/
theorem tiktok_shop_saas_policy_blocked_not_illegal (p : ProviderEvalInput)
    (hprov : p.provider = .tiktokShop)
    (hcat : p.category = .saasSubscription) :
    evaluateProvider p = .policyBlocked ∧
    isStatutorilyIllegal (evaluateProvider p) = false := by
  have heval : evaluateProvider p = .policyBlocked := by
    unfold evaluateProvider
    rw [hprov, hcat]
    rfl
  rw [heval]
  decide

/-- Universal Theorem 8 (TikTok Creator Rewards Unverified PH Availability):
    TikTok Creator Rewards always fails closed to `.unknown` under Layer `U`. -/
theorem tiktok_creator_rewards_always_unknown (p : ProviderEvalInput)
    (hprov : p.provider = .tiktokCreatorRewards) :
    evaluateProvider p = .unknown ∧
    p.provider.sourceAnchor.layer = .unresolved := by
  have heval : evaluateProvider p = .unknown := by
    unfold evaluateProvider
    rw [hprov]
  refine ⟨heval, ?_⟩
  rw [hprov]
  rfl

/-! ### Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1: PayMongo + SaaS with all listed docs (`hasDti`, `hasBir2303`, `hasOwnerId`)
    still fails any `prepReadyForReview` / auto-approval check and remains `.approvalPending`. -/
theorem paymongo_saas_all_docs_never_prep_ready_check :
    let sample : ProviderEvalInput := {
      provider := .paymongo
      category := .saasSubscription
      entity := .soleProp
      hasDti := true
      hasBir2303 := true
      hasOwnerId := true
      hasSeparateLegalEntity := false
      accountVerified := false
      isActivated := false
    }
    (evaluateProvider sample == .prepReadyForReview) = false ∧
    evaluateProvider sample = .approvalPending ∧
    isAutoApproved (evaluateProvider sample) = false := by decide

/-- Negative Check 2: Xendit PH Sole Prop and TikTok Shop SaaS with complete docs both fail
    `prepReadyForReview`, return `.policyBlocked`, and never flag statutory illegality. -/
theorem xendit_sole_prop_and_tiktok_saas_fail_closed_check :
    let xenditSample : ProviderEvalInput := {
      provider := .xenditPh
      category := .physicalGoods
      entity := .soleProp
      hasDti := true
      hasBir2303 := true
      hasOwnerId := true
      hasSeparateLegalEntity := false
      accountVerified := false
      isActivated := false
    }
    let tiktokSample : ProviderEvalInput := {
      provider := .tiktokShop
      category := .saasSubscription
      entity := .corp
      hasDti := false
      hasBir2303 := true
      hasOwnerId := true
      hasSeparateLegalEntity := true
      accountVerified := false
      isActivated := false
    }
    (evaluateProvider xenditSample == .prepReadyForReview) = false ∧
    evaluateProvider xenditSample = .policyBlocked ∧
    isStatutorilyIllegal (evaluateProvider xenditSample) = false ∧
    (evaluateProvider tiktokSample == .prepReadyForReview) = false ∧
    evaluateProvider tiktokSample = .policyBlocked ∧
    isStatutorilyIllegal (evaluateProvider tiktokSample) = false := by decide

/-- Negative Check 3: foodpanda PH verified-not-activated, Apple Developer sole-prop trade name,
    TikTok Creator Rewards, and Paddle MoR non-waiver all enforce fail-closed boundaries. -/
theorem foodpanda_apple_tiktok_paddle_fail_closed_check :
    let foodpandaSample : ProviderEvalInput := {
      provider := .foodpandaPh
      category := .cookedFood
      entity := .soleProp
      hasDti := true
      hasBir2303 := true
      hasOwnerId := true
      hasSeparateLegalEntity := false
      accountVerified := true
      isActivated := false
    }
    let appleSample : ProviderEvalInput := {
      provider := .appleDeveloper
      category := .saasSubscription
      entity := .soleProp
      hasDti := true
      hasBir2303 := true
      hasOwnerId := true
      hasSeparateLegalEntity := false
      accountVerified := false
      isActivated := false
    }
    let creatorSample : ProviderEvalInput := {
      provider := .tiktokCreatorRewards
      category := .saasSubscription
      entity := .soleProp
      hasDti := true
      hasBir2303 := true
      hasOwnerId := true
      hasSeparateLegalEntity := false
      accountVerified := true
      isActivated := true
    }
    let paddleSample : ProviderEvalInput := {
      provider := .paddleMor
      category := .saasSubscription
      entity := .opc
      hasDti := false
      hasBir2303 := false
      hasOwnerId := true
      hasSeparateLegalEntity := true
      accountVerified := true
      isActivated := true
    }
    (evaluateProvider foodpandaSample == .prepReadyForReview) = false ∧
    evaluateProvider foodpandaSample = .verifiedNotActivated ∧
    appleOrgEligible appleSample = false ∧
    evaluateProvider appleSample = .policyBlocked ∧
    (evaluateProvider creatorSample == .prepReadyForReview) = false ∧
    evaluateProvider creatorSample = .unknown ∧
    preserveRegistration true (evaluateProvider paddleSample) = true := by decide

end PhPlatformPolicies.ProviderPolicies
