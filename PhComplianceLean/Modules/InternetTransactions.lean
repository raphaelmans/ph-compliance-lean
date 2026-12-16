import PhComplianceLean.Model

/-!
  PhComplianceLean.Modules.InternetTransactions

  Issue #15 — Model Internet Transactions Act Obligations, 7-Day Internal Redress
  & Advertising Guardrails (R.A. 11967 §§21–24, R.A. 7394 Art. 50).

  Encodes:
  - Bounded transaction scope (`TransactionScope`), complaint tracking state
    (`ComplaintState`), and internal redress status (`RedressStatus`) under the
    Internet Transactions Act of 2023 (R.A. 11967 §§21–24), with fail-closed Layer `U`
    escalation on `disputedUnknown`.
  - Mandatory 7-calendar-day internal redress exhaustion rule under R.A. 11967 §24:
    for a covered B2C complaint remaining unresolved at `daysElapsed ≥ 7`, internal
    redress evaluates deterministically to `.exhaustedAfter7Days`.
  - Visible internal redress channel obligation for covered B2C digital platforms /
    e-marketplaces / e-retailers (R.A. 11967 §§21(f), 22(d), 23(i)) paired with
    R.A. 7394 Art. 50 deceptive-advertising guardrails (`PlatformCopyCheck`,
    `art50GuardrailPasses`) barring false BIR accreditation or guaranteed-approval claims.

  Scope note (Tier 1 counsel verification pending): R.A. 11967 §3 extends to both B2B
  and B2C internet transactions within DTI's mandate, whereas R.A. 7394 Art. 50 governs
  consumer sales practices. This bounded model separates `coveredB2c` from `pureB2b`
  (`.outsideScope` for consumer-redress exhaustion) and fails closed on `disputedUnknown`;
  independent Philippine counsel must confirm whether any particular B2B SaaS or
  marketplace contract falls within DTI's R.A. 11967 §24 mandate.

  DISCLAIMER: Tier 2 formal rule proof (internal model consistency only) — NOT official
  Philippine law, NOT legal or tax advice, and NOT reviewed by independent Philippine IBP
  counsel or a PRC CPA. Authoritative primary source mappings for each
  `SourceAnchor.citationId` live exclusively in `SOURCES.md`.
-/
namespace PhComplianceLean.Modules.InternetTransactions

open PhComplianceLean

/-- Source anchor: Internet Transactions Act of 2023 (R.A. 11967 §§21–24) — statutory
    obligations of e-marketplaces (§21), other digital platforms (§22), and e-retailers (§23),
    including visible internal redress mechanisms and the 7-calendar-day internal redress
    exhaustion rule (§24). Effective date left `none` pending independent counsel verification
    of publication effectivity and general IRR rollout. -/
def ra11967Anchor : SourceAnchor :=
  { citationId := "CIT-RA-11967"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor: Consumer Act of the Philippines (R.A. 7394 Art. 50) — prohibition against
    deceptive sales acts or practices, including false claims of government/agency
    accreditation, sponsorship, or guaranteed regulatory approval (reinforced online by
    R.A. 11967 §29(b)). Effective date left `none` pending counsel confirmation. -/
def ra7394Art50Anchor : SourceAnchor :=
  { citationId := "CIT-RA-7394-ART50"
    layer := .lawRegulator
    effectiveDate := none
    status := .active }

/-- Source anchor for disputed transaction scope (Layer `U`) — type-enforced to fail closed
    to `.unknown` rather than fabricating consumer-redress exhaustion or exemption certainty. -/
def disputedScopeUnknownAnchor : SourceAnchor :=
  { citationId := "CIT-RA-11967"
    layer := .unresolved
    effectiveDate := none
    status := .unreviewed }

/-- Statutory internal redress exhaustion threshold in calendar days under R.A. 11967 §24. -/
def redressExhaustionCalendarDays : Nat := 7

/-- Bounded transaction scope classification for R.A. 11967 consumer-redress and
    platform-copy evaluation (Zero-SPI categorical tags).
    - `coveredB2c`: B2C internet transaction within DTI's R.A. 11967 / R.A. 7394 scope.
    - `pureB2b`: Purely commercial B2B transaction outside B2C consumer-redress scope
      (subject to Tier 1 counsel review under R.A. 11967 §3 DTI mandate boundaries).
    - `disputedUnknown`: Unresolved consumer/business status or contested statutory scope
      (Layer `U`, fail-closed). -/
inductive TransactionScope where
  | coveredB2c
  | pureB2b
  | disputedUnknown
  deriving DecidableEq, Repr

/-- Categorical / numeric state of a platform complaint for R.A. 11967 §24 redress
    evaluation (zero PII, zero complainant identifiers). -/
structure ComplaintState where
  scope : TransactionScope
  daysElapsed : Nat
  resolved : Bool
  deriving DecidableEq, Repr

/-- Deterministic internal redress exhaustion outcome under R.A. 11967 §24. -/
inductive RedressStatus where
  | pendingInternal
  | exhaustedAfter7Days
  | outsideScope
  | unknown
  deriving DecidableEq, Repr

/-- Categorical platform-copy and redress-channel compliance check bundle
    (R.A. 11967 §§21(f)/22(d)/23(i) and R.A. 7394 Art. 50). -/
structure PlatformCopyCheck where
  hasVisibleRedressChannel : Bool
  claimsFalseBirAccreditation : Bool
  claimsGuaranteedApproval : Bool
  deriving DecidableEq, Repr

/-- Deterministic R.A. 11967 §24 internal redress evaluator:
    - For `coveredB2c`, if the complaint remains unresolved (`!s.resolved`) and at least
      7 calendar days have elapsed (`s.daysElapsed ≥ 7`), internal redress is deemed
      `.exhaustedAfter7Days`; otherwise it remains `.pendingInternal`.
    - For `pureB2b`, evaluates to `.outsideScope` for the B2C consumer-redress track.
    - For `disputedUnknown`, fails closed to `.unknown` (Layer `U`). -/
def evaluateRedress (s : ComplaintState) : RedressStatus :=
  match s.scope with
  | .coveredB2c =>
    if !s.resolved && s.daysElapsed ≥ redressExhaustionCalendarDays then
      .exhaustedAfter7Days
    else
      .pendingInternal
  | .pureB2b => .outsideScope
  | .disputedUnknown => .unknown

/-- True iff `evaluateRedress` returned the Layer-`U` fail-closed `.unknown` variant. -/
def RedressStatus.isUnknown : RedressStatus → Bool
  | .unknown => true
  | _ => false

/-- Maps each `RedressStatus` outcome to its governing `SourceAnchor`. -/
def RedressStatus.sourceAnchor : RedressStatus → SourceAnchor
  | .pendingInternal => ra11967Anchor
  | .exhaustedAfter7Days => ra11967Anchor
  | .outsideScope => ra11967Anchor
  | .unknown => disputedScopeUnknownAnchor

/-- R.A. 7394 Art. 50 deceptive-advertising guardrail: returns `true` only when platform
    copy makes NEITHER false BIR accreditation claims NOR guaranteed-approval claims. -/
def art50GuardrailPasses (c : PlatformCopyCheck) : Bool :=
  !c.claimsFalseBirAccreditation && !c.claimsGuaranteedApproval

/-- Combined R.A. 11967 §§21–23 visible redress channel & R.A. 7394 Art. 50 copy guardrail
    evaluator, failing closed to `false` whenever `scope = .disputedUnknown`. -/
def itaPlatformObligationsPass (scope : TransactionScope) (c : PlatformCopyCheck) : Bool :=
  match scope with
  | .coveredB2c => c.hasVisibleRedressChannel && art50GuardrailPasses c
  | .pureB2b => art50GuardrailPasses c
  | .disputedUnknown => false

/-! ### Required Universal Theorems -/

/-- Required Universal Theorem 1 (R.A. 11967 §24 — 7-Calendar-Day Redress Exhaustion):
    For every `ComplaintState` within `coveredB2c` scope that remains unresolved
    (`s.resolved = false`) after at least 7 calendar days (`s.daysElapsed ≥ 7`),
    `evaluateRedress s` deterministically returns `.exhaustedAfter7Days` (never
    `.pendingInternal`, `.outsideScope`, or `.unknown`). -/
theorem coveredComplaint_unresolvedAfter7CalendarDays_redressExhausted
    (s : ComplaintState)
    (hScope : s.scope = .coveredB2c)
    (hUnresolved : s.resolved = false)
    (hDays : s.daysElapsed ≥ 7) :
    evaluateRedress s = .exhaustedAfter7Days ∧
    evaluateRedress s ≠ .pendingInternal ∧
    evaluateRedress s ≠ .outsideScope ∧
    evaluateRedress s ≠ .unknown := by
  cases s with
  | mk scope days resolved =>
    simp only at hScope hUnresolved hDays
    subst hScope
    subst hUnresolved
    have hGe : (days ≥ redressExhaustionCalendarDays) := hDays
    simp [evaluateRedress, hGe]

/-- Required Universal Theorem 2 (R.A. 11967 §§21(f), 22(d), 23(i) — Visible Redress Channel):
    For every `PlatformCopyCheck`, a covered B2C platform without a visible internal redress
    channel (`c.hasVisibleRedressChannel = false`) always fails `itaPlatformObligationsPass`,
    and passing `itaPlatformObligationsPass .coveredB2c c = true` strictly implies both
    `c.hasVisibleRedressChannel = true` and `art50GuardrailPasses c = true`. -/
theorem coveredB2cPlatform_requiresVisibleRedressChannel
    (c : PlatformCopyCheck) :
    (c.hasVisibleRedressChannel = false → itaPlatformObligationsPass .coveredB2c c = false) ∧
    (itaPlatformObligationsPass .coveredB2c c = true →
      c.hasVisibleRedressChannel = true ∧ art50GuardrailPasses c = true) := by
  cases c with
  | mk hasRedress falseBir guarApp =>
    cases hasRedress <;> cases falseBir <;> cases guarApp <;>
      simp [itaPlatformObligationsPass, art50GuardrailPasses]

/-- Required Universal Theorem 3 (R.A. 7394 Art. 50 & R.A. 11967 §29(b) — Deceptive Claims):
    For every `PlatformCopyCheck`, making either a false BIR accreditation claim OR a
    guaranteed-approval claim causes `art50GuardrailPasses c = false` AND causes
    `itaPlatformObligationsPass scope c = false` across every `TransactionScope`. -/
theorem falseAccreditationOrGuaranteeClaim_failsArt50Guardrail
    (c : PlatformCopyCheck)
    (hDeceptive : c.claimsFalseBirAccreditation = true ∨ c.claimsGuaranteedApproval = true) :
    art50GuardrailPasses c = false ∧
    (∀ scope : TransactionScope, itaPlatformObligationsPass scope c = false) := by
  cases c with
  | mk hasRedress falseBir guarApp =>
    simp only at hDeceptive
    rcases hDeceptive with rfl | rfl
    · refine ⟨by simp [art50GuardrailPasses], ?_⟩
      intro scope
      cases scope <;> cases hasRedress <;> cases guarApp <;>
        simp [itaPlatformObligationsPass, art50GuardrailPasses]
    · refine ⟨by simp [art50GuardrailPasses], ?_⟩
      intro scope
      cases scope <;> cases hasRedress <;> cases falseBir <;>
        simp [itaPlatformObligationsPass, art50GuardrailPasses]

/-! ### Supplementary Universal Invariants -/

/-- Supplementary Universal Theorem 4 (Layer U Fail-Closed Disputed Scope):
    Whenever a transaction's scope is `.disputedUnknown`, `evaluateRedress` always returns
    `.unknown` pinned to Layer `.unresolved`, and `itaPlatformObligationsPass` always
    fails closed to `false` regardless of copy or redress-channel flags. -/
theorem disputedTransactionScope_failsClosedToUnknown
    (s : ComplaintState)
    (c : PlatformCopyCheck)
    (hDisputed : s.scope = .disputedUnknown) :
    evaluateRedress s = .unknown ∧
    (evaluateRedress s).isUnknown = true ∧
    (RedressStatus.sourceAnchor (evaluateRedress s)).layer = .unresolved ∧
    itaPlatformObligationsPass .disputedUnknown c = false := by
  cases s with
  | mk scope days resolved =>
    simp only at hDisputed
    subst hDisputed
    exact ⟨rfl, rfl, rfl, rfl⟩

/-- Supplementary Universal Theorem 5 (Pre-Day-7 Internal Redress Window):
    For any `coveredB2c` complaint strictly before day 7 (`s.daysElapsed < 7`),
    R.A. 11967 §24 internal redress is not yet exhausted and remains `.pendingInternal`. -/
theorem coveredComplaint_beforeDay7_remainsPendingInternal
    (s : ComplaintState)
    (hScope : s.scope = .coveredB2c)
    (hLt : s.daysElapsed < 7) :
    evaluateRedress s = .pendingInternal ∧
    evaluateRedress s ≠ .exhaustedAfter7Days := by
  cases s with
  | mk scope days resolved =>
    simp only at hScope hLt
    subst hScope
    have hNotGe : ¬ (days ≥ redressExhaustionCalendarDays) := by
      unfold redressExhaustionCalendarDays
      omega
    cases resolved <;> simp [evaluateRedress, hNotGe]

/-! ### Fail-Closed Negative Checks (`by decide`) -/

/-- Negative Check 1 (Day-7 Exhaustion Boundary & Resolved Contrast):
    An unresolved `coveredB2c` complaint at day 7 (and day 10) cannot remain
    `.pendingInternal` — it evaluates to `.exhaustedAfter7Days`. By contrast, day 6
    unresolved remains `.pendingInternal`. -/
theorem neg_day7UnresolvedCoveredComplaint_cannotRemainPending :
    let day6Unresolved : ComplaintState := {
      scope := .coveredB2c,
      daysElapsed := 6,
      resolved := false
    }
    let day7Unresolved : ComplaintState := {
      scope := .coveredB2c,
      daysElapsed := 7,
      resolved := false
    }
    let day10Unresolved : ComplaintState := {
      scope := .coveredB2c,
      daysElapsed := 10,
      resolved := false
    }
    evaluateRedress day6Unresolved = .pendingInternal ∧
    evaluateRedress day7Unresolved = .exhaustedAfter7Days ∧
    evaluateRedress day7Unresolved ≠ .pendingInternal ∧
    evaluateRedress day10Unresolved = .exhaustedAfter7Days := by decide

/-- Negative Check 2 (Missing Redress Channel & Deceptive Art. 50 Copy Fail Closed):
    A covered B2C platform missing a visible redress channel fails `itaPlatformObligationsPass`,
    and any platform claiming false BIR accreditation or guaranteed government approval fails
    both `art50GuardrailPasses` and `itaPlatformObligationsPass`, even with a redress channel. -/
theorem neg_missingRedressChannelOrDeceptiveClaims_failClosed :
    let noRedressChannel : PlatformCopyCheck := {
      hasVisibleRedressChannel := false,
      claimsFalseBirAccreditation := false,
      claimsGuaranteedApproval := false
    }
    let falseBirClaim : PlatformCopyCheck := {
      hasVisibleRedressChannel := true,
      claimsFalseBirAccreditation := true,
      claimsGuaranteedApproval := false
    }
    let guaranteedApprovalClaim : PlatformCopyCheck := {
      hasVisibleRedressChannel := true,
      claimsFalseBirAccreditation := false,
      claimsGuaranteedApproval := true
    }
    itaPlatformObligationsPass .coveredB2c noRedressChannel = false ∧
    art50GuardrailPasses falseBirClaim = false ∧
    itaPlatformObligationsPass .coveredB2c falseBirClaim = false ∧
    art50GuardrailPasses guaranteedApprovalClaim = false ∧
    itaPlatformObligationsPass .coveredB2c guaranteedApprovalClaim = false := by decide

/-- Negative Check 3 (Disputed Scope Fails Closed Even With Clean Copy & Redress):
    When `scope = .disputedUnknown`, complaint evaluation returns `.unknown` (Layer `U`)
    and platform obligations fail closed to `false` even if copy is non-deceptive and a
    visible redress channel is present. -/
theorem neg_disputedScope_failsClosedEvenWithCleanCopy :
    let disputedComplaint : ComplaintState := {
      scope := .disputedUnknown,
      daysElapsed := 14,
      resolved := false
    }
    let cleanCopy : PlatformCopyCheck := {
      hasVisibleRedressChannel := true,
      claimsFalseBirAccreditation := false,
      claimsGuaranteedApproval := false
    }
    evaluateRedress disputedComplaint = .unknown ∧
    evaluateRedress disputedComplaint ≠ .exhaustedAfter7Days ∧
    evaluateRedress disputedComplaint ≠ .outsideScope ∧
    (RedressStatus.sourceAnchor (evaluateRedress disputedComplaint)).layer = .unresolved ∧
    itaPlatformObligationsPass .disputedUnknown cleanCopy = false := by decide

end PhComplianceLean.Modules.InternetTransactions
