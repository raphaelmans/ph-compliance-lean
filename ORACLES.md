# Public oracle contract

**Tier 2: Formal Rule Proof (internal model consistency only).** The wire examples test serialization, not external legal facts. Tier 1 independent IBP counsel / PRC CPA review is pending. No approval, clearance, legal determination, deadline, production authorization or compliance guarantee follows. [Statutory registry](SOURCES.md) · [Nonstatutory registry](PhPlatformPolicies/SOURCES.md).

## Commands

Run from the package root with the pinned Lean toolchain. No additional runtime or network access is required after toolchain installation.

```sh
lake build
lake exe ph_compliance_lean --manifest
lake exe ph_compliance_lean --eval-module ph.index7.labor '{"schemaVersion":1,"phEmployees":1,"usesRemoteWork":true,"hasIndependentContractors":false,"contractorControlDisputed":false,"foreignEmployerOfRecord":false,"unverifiedImplementingCirculars":false}'
lake exe ph_compliance_lean --eval-module-stdin ph.registration.core < tests/fixtures/ph.registration.core.input.ndjson
lake env lean --run tests/Contract.lean
lake env lean tests/Axioms.lean
```

`--eval-module <moduleId> '<JSON>'` emits one compact JSON object. `--eval-module-stdin <moduleId>` consumes one JSON object per line (no blank lines), emits one per success in input order and stops on the first error. Empty stream: zero results. Module errors exit 1 with `{"error":"invalid_input","line":1}` on stderr, using a 1-based record number. Invalid arguments and unsupported modules use `invalid_arguments` or `unsupported_module` and line 0. No invalid input is echoed. Legacy `--eval` / `--eval-stdin` retain their [13-token grammar](PhComplianceLean/Oracle.lean), output and errors; their old clearance flag measures input completeness only. It is not permission and is not used by the new interface.

`--manifest` returns `{manifestVersion:1,modules:[...]}`. Each entry has `moduleId`, `kind` (`statutory` or `platform_policy`), `indexRef` (number, null for policy), `leanModule`, `schemaVersion` (positive integer, null for library-only entries), `oracleSupported` (boolean), `citationIds` (string array), `reviewStatus:"unreviewed"` and `evidenceTier:"Tier 2"`. The policy entry also lists `platforms` (id, citationId, layer, ruleStatus, effectiveDate) and `categories` (IDs). Index 7 exposes only the existing #18 model, not the research inventory. Unsupported entries are discoverable, never executable.

## Closed input schemas

Every record is a flat JSON object with **all and only** the fields below, including `schemaVersion`. Field order is immaterial. Names and enum strings are case-sensitive. `Nat` means unsigned decimal JSON integer, no leading zeros except `0`, no sign, decimal point or exponent. Use exact integers, not floating-point conversions. `Bool` is JSON `true` or `false`. Missing, duplicate (including escaped duplicates), ill-typed, extra or null members, unknown enum values and other versions fail. No free text or document identifiers. Synthetic vectors only.

| Module | Fields |
|---|---|
| `ph.registration.core` | `schemaVersion:2`; `entity`: `soleProp` / `opc` / `corp`; `annualGrossSalesPhp`: Nat or `"unknown"`; `netTaxableIncomePhp`, `totalAssetsExclLandPhp`, `employees`, `spiRecords`: Nat; `elects8Percent`, `highRiskCoreProcessing`, `hasMixedOrCrossBorderAmbiguity`: Bool; `locality`: `resolved` / `unknown` / `notApplicable`; `premisesUse`: `allowed` / `unknown` / `notApplicable`; `existingTin`: `absent` / `existsStatusOnly` / `unknown`; `commencement`: `notYet` / `firstSaleOccurred` / `regDocIssued30DayClock` / `unknown` |
| `ph.index7.labor` | `schemaVersion:1`; `phEmployees`: Nat; `usesRemoteWork`, `hasIndependentContractors`, `contractorControlDisputed`, `foreignEmployerOfRecord`, `unverifiedImplementingCirculars`: Bool. The first four facts are `WorkforceProfile`; the last two are `EmployerContext`. |
| `platform.policies.v1` | `schemaVersion:1`; `provider`: a manifest platform `id`; `category`: `saasSubscription` / `physicalGoods` / `cookedFood`; `entity`: as above; `hasDti`, `hasBir2303`, `hasOwnerId`, `hasSeparateLegalEntity`, `accountVerified`, `isActivated`: Bool. Application preparation only, not an account lookup. |

## Results

Each response repeats its entry fields (except discovery-only platforms/categories), echoes the validated `input`, and adds `native`, `findings`, `prerequisites` and three always-false guards: `autoApproved`, `canEmitGreenClearance`, `legalDetermination`. Findings are `{id,status,layer,lane,citationId,ruleStatus,effectiveDate}`. Status is `required` (modeled baseline only), `review_required`, `unknown` or `not_triggered` (no signal, not exemption). Layers are L/U for statutory and P/U for policy. U may reflect missing facts even if the underlying source's `ruleStatus` is `active`. Source status is `active`, `unreviewed`, `suspended` or `superseded`; dates are strings or null, never retrieval dates. Lane is a step's `naming`, `lgu_premises`, `bir_tax` or `privacy`, otherwise null.

- **Registration**: `native` contains `screenOnly:true`, `microThreshold` and `vatProxy` (Bool or null), `taxRegime` ([model codes](PhComplianceLean/Model.lean)), `unknownReason` (null, `sales_unknown` or `ambiguous`), `localityReview` and `premisesReview` (`supplied`, `unknown`, `applicabilityReview`), `npcDpoReview`, `overdueBadgeEmitted`, `prereqsValid` (Bool), `steps` (step IDs). Missing sales and ambiguity independently suppress the three tax screens and VAT step, not unrelated reviews. A known zero is distinct. A reported N/A still requires scope review. Annual-sales proxies do not determine VAT, election eligibility or an assessed rate. Only this module emits prerequisites: `{step,anyOf,citationIds,scope:"model_preparation_only",legalOrder:false}`. Each nonempty group requires **one** listed alternative in the model, not all; includes alternatives outside the selected branch. Citations cover endpoints only. A TIN review track does not establish completed registration. Neither array order nor a model dependency is a claim of legally mandatory sequence.
- **Labor**: `readinessOnly:true`; `tasks` preserves all six [EmployerObligations](PhComplianceLean/Modules/StartupEmployerTriggers.lean) booleans. `classification` is `reportedEmployee` or `unknown`, never `clearContractor`. `employerAttribution`, `establishmentCoverage`, `circulars`, `withholdingLiability`, `telecommutingScope`, `doleNotice` each contain `status` (`notRaised` / `unknown`) and `reasonCitationId` (null / source ID). A readiness trigger is not liability, coverage, notice due or a finding of employment.
- **Policy**: `outcome` is evidence-limited; `historicalModelOnly` separately preserves the historical evaluator. Codes: `prep_ready_for_review`, `approval_pending`, `policy_blocked`, `verified_not_activated`, `unknown`. `narrowSupport` marks the limited branch supported by the [retrieval notes](PhPlatformPolicies/SOURCES.md). Otherwise `outcome` is `unknown` (U), regardless of historical output. Neither code represents a live platform decision. `autoApproved` and `statutoryIllegalityInferred` are false. No statutory rule is evaluated.

[Paired input and expected output files](tests/fixtures/) are line-aligned and deterministic (5 registration, 4 labor, 5 policy). `tests/Contract.lean` exercises the compiled executable. `tests/Axioms.lean` prints the named theorems including private helpers and checks generated theorem dependencies too. `OracleCli/Architecture.lean` checks the two source trees against resolved imports during the default build; rerun `lake env lean OracleCli/Architecture.lean` to check newly added unimported files. The statutory model keeps its stricter import guard. No tests constitute Tier 1 review.
