# Index 7 · NLRC & Labor Complaint Catalog Specification (V2 Synthetic / Review-Only)

> **IMPORTANT — TIER 2 SYNTHETIC / REVIEW-ONLY SPECIFICATION · NOT LEGAL ADVICE · NOT PUBLIC LEGAL GUIDANCE**
> - **Status:** `unreviewed` (`reviewed_by: null`). **No independent Philippine labor attorney (IBP) or CPA (PRC/BOA) has reviewed or endorsed this catalog, Lean module, or scenario contract.**
> - **Tier 2 Only:** Lean 4 theorems in [`PhComplianceLean/Modules/NlrcComplaintCatalog.lean`](../../PhComplianceLean/Modules/NlrcComplaintCatalog.lean) and [`UseCases/NlrcLaborComplaint.lean`](../../UseCases/NlrcLaborComplaint.lean) prove **internal mathematical consistency** with the encoded categorical model only — never external legal truth, current agency effectivity, claim merits, forum competence, statutory deadlines, or monetary entitlements.
> - **Sample-Only / Zero PII:** All fixture vectors and examples use synthetic categorical inputs with zero personal data and zero real filing authorization.
> - **Primary Authority:** Official `.gov.ph` enactments, Supreme Court promulgations, and agency issuances in [`SOURCES.md`](../../SOURCES.md) are the sole legal authority. See [`DISCLAIMER.md`](../../DISCLAIMER.md) and [`practitioner-review-packet.md`](./practitioner-review-packet.md).

[Empirical audit & coverage proxy](#1-empirical-frequency-audit--coverage-proxy) · [2025–2026 regime holds](#2-20252026-regulatory-regime-shifts-tracked-as-holds) · [8-concept anti-conflation model](#3-8-concept-anti-conflation-model-inv-1inv-8) · [Coverage matrix](#4-coverage-matrix-8-manifest-catalog-entries) · [6-stage lifecycle](#5-6-stage-procedural-lifecycle) · [Official forms inventory](#6-official-forms-inventory-retrieval-status) · [3-tier evidence taxonomy](#7-3-tier-evidence-taxonomy) · [Mixed-claim matrix](#8-mixed-claim-interaction-matrix--5000-negative-test-rule) · [Contract & guards](#9-contract-step-graph--guard-summary) · [Practitioner review packet](./practitioner-review-packet.md)

---

## 1. Empirical Frequency Audit & Coverage Proxy

### What automated retrieval could and could not verify

An empirical frequency ranking of Philippine NLRC / labor complaints was **not** constructed and is **explicitly refused** because primary disaggregated docket statistics could not be retrieved:

| Target Portal / Source | Observed Automated Retrieval Result | Impact on Catalog Scope |
| :--- | :--- | :--- |
| `https://nlrc.dole.gov.ph/` (NLRC Official Portal & 2025 Rules / Forms) | **HTTP 403 (WAF-gated)** — not bypassed | Primary 2025 NLRC Rules PDF, official NLRC form revisions, and disaggregated case-type tables remain unretrieved; tracked as explicit holds. |
| `https://www.dole.gov.ph/` (DOLE Issuances: D.O. 249-25, D.O. 174-17, L.A. 06-20) | **HTTP 403 (WAF-gated)** — not bypassed | Primary PDF pinpoints and publication effectivity dates remain pending manual verification. |
| `https://ncmb.gov.ph/` (NCMB conciliation / strike / VA rules) | **HTTP 403 (WAF-gated)** — not bypassed | Collective bargaining, Voluntary Arbitration, and strike/lockout procedures remain in `review_queue`. |
| `https://www.officialgazette.gov.ph/` (R.A. 10396, R.A. 12021, M.O. 28) | **HTTP 403 (WAF-gated)** — not bypassed | Mirror reading copies (e.g., LawPhil) are flagged as non-government mirrors pending official text verification. |
| `https://elibrary.judiciary.gov.ph/` (SC E-Library full texts) | **Timed out / TLS error** during automated retrieval | Supreme Court boundaries cited from mirrors remain flagged `unreviewed` pending primary Judiciary text check. |
| Search-indexed FY 2025 NLRC public disclosures | **Aggregate caseload counts only** (no disaggregated cause-of-action distribution table) | **Zero frequency rankings or "% of NLRC cases" claims are made anywhere in this catalog.** |
| `https://arms.dole.gov.ph/` (DOLE Assistance for Requesting Management System — ARMS / SEnA online intake) | **HTTP 200 (live verified)** | Confirms live public SEnA Request for Assistance (RFA) online intake surface without implying endorsement or form-field stability. |

### Three-Pillar Statutory & Procedural Coverage Proxy

Because disaggregated empirical docket shares are unavailable, catalog coverage is scoped strictly by a **3-pillar Statutory & Procedural Coverage Proxy**:

1. **Statutory Jurisdictional Spine (Labor Code Art. 224 [217] + Adjacent Splits):** Maps the primary Labor Arbiter original-jurisdiction clauses (termination disputes, claims accompanied by reinstatement, wages/benefits/money claims exceeding ₱5,000, damages arising from EER) alongside statutory boundaries that frequently divert or carve out claims — DOLE visitorial/enforcement power (Art. 128), DOLE simple money claims ≤ ₱5,000 without reinstatement (Art. 129), compromise bars (Art. 233 [227]), mandatory SEnA pre-docketing (R.A. 10396 / Art. 234 [228]), BLR union jurisdiction (Art. 232 [226]), ULP (Arts. 259–260), CBA/Voluntary Arbitration (Arts. 274–275), strikes/lockouts (Arts. 278–279), OFW/DMW split (R.A. 8042 / 10022 / 11641 / 12021), domestic workers (R.A. 10361 §37), and intra-corporate officer controversies (R.A. 8799 §5.2).
2. **Verified Live Pre-Docketing Intake Surface (`https://arms.dole.gov.ph/`, HTTP 200):** Grounds the first procedural slice in the mandatory SEnA Request for Assistance (RFA) preparation, validation, conference, and officer-issued referral sequence before NLRC docketing.
3. **Wrong-Forum Misrouting Risk:** Prioritizes explicit boundary warnings where layperson intake most commonly conflates forums or procedural posture — e.g., active-EER small money claims (DOLE Art. 128/129 vs. NLRC Art. 224), contractor/agency disputes (four-fold test & DOLE D.O. 174-17), corporate officers (*Matling* / *Cosare* → RTC), public-sector employees (CSC), CBA/union/strike disputes (NCMB/BLR/VA), OFWs/seafarers (NLRC/DMW + *Matula* hold), and kasambahay (DOLE Regional Office).

---

## 2. 2025–2026 Regulatory Regime Shifts Tracked as Holds

Three major 2025–2026 regulatory and jurisprudential developments directly affect Philippine labor dispute procedure and are **explicitly held as `unreviewed` / Layer-`U` boundaries** pending primary PDF retrieval and independent IBP counsel verification:

| Regime Shift | Citation ID in `SOURCES.md` | Layer / Status | Hold Scope & Reason |
| :--- | :--- | :---: | :--- |
| **2025 Revised Rules of Procedure of the NLRC** — NLRC En Banc Resolution No. 09-25 (signed December 1, 2025; reported effective January 13, 2026, superseding the 2011 NLRC Rules of Procedure) | `CIT-NLRC-RULES-2025` | `U` / `unreviewed` | Direct automated fetch from `nlrc.dole.gov.ph` returned HTTP 403 WAF. No rule/section pinpoints, filing deadlines, appeal-bond procedures, or verification-form templates are encoded until primary PDF verification and counsel sign-off. |
| **DOLE Department Order No. 249, Series of 2025** (signed February 7, 2025) — Revised IRR of Labor Code Art. 234 [228] (SEnA), superseding D.O. 151-16 | `CIT-DOLE-DO-249-25` | `L` / `unreviewed` | Direct automated PDF fetch from `dole.gov.ph` returned HTTP 403 WAF. Encoded only for coarse RFA → validation → conference → referral stage structure; verbatim Rule II §2 exclusions, conciliation clocks, and publication effectivity date remain unencoded holds. |
| **SC En Banc *Matula et al. v. Executive Secretary et al.* (November 11, 2026, G.R. No. 278986)** — invalidating R.A. 12021 (Magna Carta of Filipino Seafarers) §§59–60 (seafarer execution bond & attorney's fee cap) | `CIT-RA-12021-MATULA-HOLD` | `U` / `unreviewed` | Primary SC En Banc decision PDF and post-ruling NLRC/DMW implementing circulars pending retrieval and IBP counsel review. Entire OFW/seafarer track (`nlrc.catalog.ofw_seafarer_migrant`) is held in `review_queue` (`scenarioId: null`). |

---

## 3. 8-Concept Anti-Conflation Model (`INV-1`–`INV-8`)

To prevent legal, procedural, and UI conflation, `PhComplianceLean/Modules/NlrcComplaintCatalog.lean` and `UseCases/NlrcLaborComplaint.lean` enforce eight separate domain concepts with machine-checked Tier 2 invariants:

| Invariant | Domain Concept | Lean Types / Fields (`NlrcComplaintCatalog.lean`) | Scenario Step / MissingFact (`UseCases/NlrcLaborComplaint.lean`) | Machine-Checked Theorem(s) (Tier 2) |
| :---: | :--- | :--- | :--- | :--- |
| **`INV-1`** | **Allegation / Concern** *(never a merits ruling)* | 6 intake booleans in `NlrcComplaintFacts`; `NlrcComplaintAssessment.meritsDecided := false` | `nlrc_scope_concerns_and_claims` (`baseline_review`, cites `CIT-SENA-MERITS-OUT-OF-SCOPE`); `guards.meritsDecided = false`, `guards.legalDetermination = false` | `nlrc_never_decides_merits_forum_deadline_amount`, `nlrcLaborComplaint_guards_always_false` |
| **`INV-2`** | **Claim** *(multi-claim preserved; statutory contributions carved out; never collapsed)* | `claimDismissalOrSuspension`, `claimWagesOrBenefits`, `claimFinalPayOrCoe`, `claimIllegalDeduction`, `claimSettlementBreachOrQuitclaim`, `claimMissingContributions`; `claimCount`, `isMixedClaim`, `hasStatutoryContributionsOutOfScope` | `claimCitationIds` unions all active claim anchors; `claimMissingContributions` activates `nlrc_route_statutory_contributions_out_of_scope` (`statutoryContributionsAgencyScope`) while keeping all other reported claims visible; missing claims emit `claimScope` | `nlrc_mixed_claim_monotonic_warnings`, `nlrcLaborComplaint_missing_contributions_routed_out_of_scope` |
| **`INV-3`** | **Remedy** *(categorical relief sought; strictly separated from confirmed procedural stage and never computed money)* | `remedyReinstatement`, `remedyMoneyOrBackwages`, `remedyEnforcementOrRecords`; `amountComputed := false` | Feeds `hasDoleVsNlrcBoundary` screening only; desired remedy never advances `ComplaintStage` or unlocks referral/docketing steps; `guards.amountComputed = false` universally | `nlrc_never_decides_merits_forum_deadline_amount`, `nlrcLaborComplaint_guards_always_false` |
| **`INV-4`** | **Eligibility / Applicability** *(classification, EER continuity, money band, regime kept distinct; never denies assistance)* | `classification : NlrcClassification` (`reportedEmployee`, `disputedOrUncertain`, `contractorOrAgency`, `unknown`), `employmentRelationshipActive : EerContinuity`, `moneyClaimBand : MoneyClaimBand`, `specialRegime : SpecialRegime`; `assistanceDenied := false` | `nlrc_review_worker_status` (`unresolved_check`, `CIT-WORKER-CONTROL-UNRESOLVED`), `classification` in `missingFacts` (non-blocking) | `nlrc_uncertain_classification_never_denies_assistance`, `nlrcLaborComplaint_uncertain_classification_preserves_assistance` |
| **`INV-5`** | **Forum** *(boundary warnings only; never forum selection)* | `hasDoleVsNlrcBoundary`, `hasSpecialRegimeCarveOut`, `hasExclusionHold`; `forumSelected := false` | `nlrc_check_forum_and_exclusions` (`route_warnings`); `specialRegimeOrExclusion` and `moneyClaimBandOrContinuity` in `missingFacts`; `guards.forumSelected = false` | `nlrc_carveout_or_exclusion_blocks_default_rfa`, `nlrcLaborComplaint_carveout_never_recommends_default_rfa` |
| **`INV-6`** | **Stage** *(6 explicit stages + `unknown`; never starts a clock or duplicates RFA)* | `stage : ComplaintStage` (`notSubmitted` … `postDecisionOrExecution`, `unknown`); `recommendsRfaFiling`, `deadlineComputed := false` | `currentStage`, steps 5–8 & 10; `stage` in `missingFacts` when `unknown`; `guards.deadlineComputed = false` | `nlrc_submitted_or_docketed_never_recommends_rfa`, `nlrcLaborComplaint_submitted_or_docketed_never_next_rfa` |
| **`INV-7`** | **Disposition** *(strictly separated from stage & referral)* | `disposition : ProceduralDisposition` (`openOrPending`, `settled`, `nonSettled`, `withdrawnOrDismissed`, `unknown`); `nonSettledWithoutReferral`, `settlementOrQuitclaimReviewNeeded` | `nlrc_review_settlement_or_quitclaim` (`settlementOrQuitclaimTerms` in `missingFacts`); `nonSettled` without issued referral triggers `issuedReferralDocument` | `nlrc_non_settled_without_issued_referral_blocked` |
| **`INV-8`** | **Referral** *(party request ≠ officer-issued endorsement)* | `referral : ReferralPosture` (`none`, `requestedByParty`, `issuedByOfficer`, `unknown`); `referralActuallyIssued`, `referralRequestPendingOnly` | `nlrc_verify_issued_sena_referral`, `nlrc_prepare_verified_complaint_and_position_paper`; `issuedReferralDocument` blocks steps 7 & 8 | `nlrc_referral_request_is_not_issued_referral`, `nlrcLaborComplaint_referral_request_never_unlocks_docketed_prep` |

---

## 4. Coverage Matrix (8 Manifest Catalog Entries)

`OracleCli/Manifest.lean` publishes `complaintCatalog[]` with **8 explicit entries** (`indexRef: 7`, `syntheticReviewOnly: true`, `reviewStatus: "unreviewed"`, `evidenceTier: "Tier 2"`): **5 `executable` private-general tracks** wired to `ph.scenario.nlrc_labor_complaint.v1`, and **3 `review_queue` tracks** (`scenarioId: null`) held out of execution pending dedicated statutory modeling, primary PDF verification, and Tier 1 IBP counsel sign-off.

| # | Catalog ID (`complaintCatalog[].catalogId`) | `coverageStatus` | `scenarioId` | Lean Module | Citation IDs (`SOURCES.md`) | Scope Rationale & Primary-Source Holds |
| :-: | :--- | :---: | :--- | :--- | :--- | :--- |
| 1 | `nlrc.catalog.illegal_dismissal_suspension` | `executable` | `ph.scenario.nlrc_labor_complaint.v1` | `UseCases.NlrcLaborComplaint` | `CIT-DOLE-DO-249-25`, `CIT-LC-ART224`, `CIT-LC-ART297-301`, `CIT-NLRC-RULES-2025`, `CIT-RA-10396-ART234`, `CIT-SENA-MERITS-OUT-OF-SCOPE`, `CIT-WORKER-CONTROL-UNRESOLVED` | Synthetic/review-only private-general dismissal, constructive dismissal, and suspension preparation flow across SEnA pre-docketing and verified-complaint boundaries. Holds: 2025 NLRC Rules PDF, D.O. 249-25 PDF, merits/four-fold test out of scope. |
| 2 | `nlrc.catalog.wages_benefits_money_claims` | `executable` | `ph.scenario.nlrc_labor_complaint.v1` | `UseCases.NlrcLaborComplaint` | `CIT-LC-ART106-118`, `CIT-LC-ART128`, `CIT-LC-ART129`, `CIT-LC-ART224`, `CIT-LC-PRESCRIPTION`, `CIT-PD-851-MO28`, `CIT-SC-DOLE-NLRC-BOUNDARY` | Synthetic/review-only wages, 13th-month pay, and statutory money-claim intake screening DOLE Art. 128/129 vs. NLRC Art. 224 boundaries using coarse `moneyClaimBand` (`none` / `upTo5000` / `above5000` / `unknown`) without computing amounts or deadlines. |
| 3 | `nlrc.catalog.final_pay_coe_deductions` | `executable` | `ph.scenario.nlrc_labor_complaint.v1` | `UseCases.NlrcLaborComplaint` | `CIT-DOLE-DO-249-25`, `CIT-DOLE-DO174-LA06`, `CIT-LC-ART106-118`, `CIT-LC-ART224`, `CIT-RA-10396-ART234` | Synthetic/review-only final pay, Certificate of Employment (COE), and illegal-deduction intake. Holds: primary PDF texts of DOLE L.A. 06-20 and D.O. 174-17 (`CIT-DOLE-DO174-LA06`, HTTP 403). |
| 4 | `nlrc.catalog.settlement_quitclaim_enforcement` | `executable` | `ph.scenario.nlrc_labor_complaint.v1` | `UseCases.NlrcLaborComplaint` | `CIT-LC-ART229-230`, `CIT-LC-ART233`, `CIT-NLRC-RULES-2025`, `CIT-RA-10396-ART234`, `CIT-SC-QUITCLAIM` | Synthetic/review-only compromise agreement, quitclaim review, and post-decision appeal/execution checklist without deciding validity, rescission vs. enforcement forum, appeal deadlines, or bond amounts. |
| 5 | `nlrc.catalog.mixed_claims_and_forum_boundaries` | `executable` | `ph.scenario.nlrc_labor_complaint.v1` | `UseCases.NlrcLaborComplaint` | `CIT-LC-ART128`, `CIT-LC-ART129`, `CIT-LC-ART224`, `CIT-RA-8799-CORP`, `CIT-SC-DOLE-NLRC-BOUNDARY`, `CIT-SENA-EXCLUSION-UNRESOLVED`, `CIT-SENA-MERITS-OUT-OF-SCOPE` | Synthetic/review-only multi-claim intake preserving wrong-forum, corporate-officer (`corporateOfficer`), public-sector CSC (`publicSectorCsc`), and non-EER civil (`nonEerCivil`) carve-out warnings without selecting a forum. |
| 6 | `nlrc.catalog.ulp_union_cba_strike` | `review_queue` | `null` | `PhComplianceLean.Modules.NlrcComplaintCatalog` | `CIT-LC-ART232`, `CIT-LC-ART259-260`, `CIT-LC-ART274-275`, `CIT-LC-ART278-279`, `CIT-SENA-EXCLUSION-UNRESOLVED` | **Held in `review_queue`:** Title VII-A Book V CBA/Voluntary Arbitration, BLR inter/intra-union conflicts, ULP, and strike/lockout jurisdiction require dedicated statutory modeling, NCMB primary rules retrieval (HTTP 403), and Tier 1 IBP counsel review. Flagging `cbaOrUnionOrStrike` blocks default SEnA RFA recommendation. |
| 7 | `nlrc.catalog.ofw_seafarer_migrant` | `review_queue` | `null` | `PhComplianceLean.Modules.NlrcComplaintCatalog` | `CIT-RA-12021-MATULA-HOLD`, `CIT-RA-8042-10022-11641`, `CIT-SENA-EXCLUSION-UNRESOLVED` | **Held in `review_queue`:** R.A. 8042/10022/11641 NLRC-vs-DMW split and post-Nov 11, 2026 SC En Banc *Matula* (G.R. No. 278986) invalidation of R.A. 12021 §§59–60 require primary SC decision PDF, post-ruling circulars, and Tier 1 counsel review. Flagging `ofwOrSeafarer` blocks default SEnA RFA recommendation. |
| 8 | `nlrc.catalog.kasambahay_domestic` | `review_queue` | `null` | `PhComplianceLean.Modules.NlrcComplaintCatalog` | `CIT-RA-10361-SEC37`, `CIT-SENA-EXCLUSION-UNRESOLVED` | **Held in `review_queue`:** R.A. 10361 §37 domestic-worker routing to DOLE Regional Office remains held pending primary IRR Rule XI PDF retrieval and SEnA harmonization review. Flagging `kasambahay` blocks default SEnA RFA recommendation. |

---

## 5. 6-Stage Procedural Lifecycle

`ComplaintStage` models six discrete procedural states plus fail-closed `unknown` (`stage_unknown`). Transitions are supplied by caller input — the kernel **never** computes calendar deadlines, conciliation day-counts, or filing windows (`deadlineComputed = false`).

| Stage # | Input Enum (`ComplaintStage`) | Wire Code (`currentStage.id`) | Layer | `nlrc_prepare_or_submit_sena_rfa` | `nlrc_track_sena_validation_and_conference` | `nlrc_verify_issued_sena_referral` | `nlrc_prepare_verified_complaint_and_position_paper` | `nlrc_review_post_decision_appeal_and_execution` |
| :---: | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| 1 | `notSubmitted` | `not_submitted` | `L` | `ready` *(or `blocked` if hold)* | `blocked` | `blocked` *(or `needs_review` if officer referral already present)* | `blocked` *(or `ready` only if officer referral & no hold)* | `blocked` |
| 2 | `senaSubmittedAwaitingValidation` | `sena_submitted_awaiting_validation` | `L` | `completed` | `needs_review` | `blocked` *(unless officer referral)* | `blocked` *(unless officer referral & no hold)* | `blocked` |
| 3 | `senaConferenceScheduled` | `sena_conference_scheduled` | `L` | `completed` | `ready` | `blocked` *(unless officer referral)* | `blocked` *(unless officer referral & no hold)* | `blocked` |
| 4 | `senaReferralIssued` | `sena_referral_issued` | `L` | `completed` | `completed` | `needs_review` | `ready` *(or `blocked` if hold)* | `blocked` |
| 5 | `nlrcDocketedOrPending` | `nlrc_docketed_or_pending` | `L` | `completed` | `completed` | `completed` | `needs_review` | `blocked` |
| 6 | `postDecisionOrExecution` | `post_decision_or_execution` | `L` | `completed` | `completed` | `completed` | `completed` | `needs_review` |
| — | `unknown` | `stage_unknown` | `U` | `unknown` | `unknown` | `unknown` | `unknown` | `unknown` |

---

## 6. Official Forms Inventory (Retrieval Status)

No form template, form revision number, or mandatory filing field list is hardcoded in Lean until verified from live `.gov.ph` sources and reviewed by IBP counsel.

| Procedural Surface / Form Category | Official URL | Automated Retrieval Status | Verification Hold |
| :--- | :--- | :---: | :--- |
| **DOLE ARMS (SEnA Online Request for Assistance intake)** | `https://arms.dole.gov.ph/` | **HTTP 200 (live verified)** | Confirms portal reachability only; field-level validation rules and current regional desk routing require manual verification. |
| **DOLE D.O. 249-25 Revised SEnA IRR & Annexed RFA / Referral Forms** | `https://dole.gov.ph/wp-content/uploads/2025/02/DO-249-25-Revised-Implementing-Rules-and-Regulations-Strengthening-Conciliation-Mediation-as-a-Voluntary-Mode-of-Dispute-Settlement-for-All-Labor-Disputes.pdf` | **HTTP 403 (WAF-gated)** | Exact RFA form number, referral endorsement template, and settlement agreement annex pending primary PDF retrieval. |
| **NLRC Portal — 2025 Revised Rules (Res. No. 09-25), Verified Complaint Form, Verification & Certification Against Forum Shopping, Appeal / Motion to Reduce Bond Templates** | `https://nlrc.dole.gov.ph/` | **HTTP 403 (WAF-gated)** | Exact post-Jan 13, 2026 form versions, e-filing portal mechanics, and RAB-specific filing rules pending primary PDF retrieval and counsel check. |
| **NCMB Portal — Preventive Mediation / Notice of Strike / Voluntary Arbitration Forms** | `https://ncmb.gov.ph/` | **HTTP 403 (WAF-gated)** | Required only if `nlrc.catalog.ulp_union_cba_strike` graduates from `review_queue`. |
| **Official Gazette — R.A. 10396, R.A. 12021, M.O. 28 (1986)** | `https://www.officialgazette.gov.ph/` | **HTTP 403 (WAF-gated)** | Mirror texts read via LawPhil; official enacted publication dates and texts remain pending manual verification. |
| **Supreme Court E-Library — Civil Code & Labor Jurisprudence** | `https://elibrary.judiciary.gov.ph/` | **Timeout / TLS error** | Primary Judiciary copies of *People's Broadcasting*, *Balladares*, *Matling*, *Cosare*, *Periquet*, *Goodrich*, and *Matula* (G.R. No. 278986) pending direct retrieval. |

---

## 7. 3-Tier Evidence Taxonomy

The catalog strictly separates evidence categories so preparation checklists never treat optional records or employer-held files as filing gatekeepers:

| Evidence Tier | Description | Examples (Non-Exhaustive, Zero-PII) | Model Behavior (`UseCases/NlrcLaborComplaint.lean`) |
| :--- | :--- | :--- | :--- |
| **Tier A — Optional Preparation Notes** | Helpful personal chronology and supporting copies that aid SEnA or counsel consultation, never mandatory to request SEnA assistance. | Personal timeline of events, copies of employment offer/ID/payslips if already in worker's possession, screenshots of messages/memos. | Modeled in `nlrc_organize_optional_evidence` with `requirementKind: "optional_preparation"` **universally** (`nlrcLaborComplaint_optional_evidence_never_mandatory`, `optionalEvidenceMandatory = false`). |
| **Tier B — Procedural Prerequisites** | Official agency-issued or statutory procedural artifacts required to advance from pre-docketing conciliation to formal adjudication. | Officer-issued SEnA Referral/Endorsement (distinct from a party's request to terminate conciliation), docketed complaint/position-paper notices, promulgated LA/NLRC decision or signed compromise agreement. | Modeled explicitly via `referral: issuedByOfficer` and `stage`; absence of an officer-issued referral surfaces `issuedReferralDocument` in `missingFacts` and keeps `nlrc_verify_issued_sena_referral` and `nlrc_prepare_verified_complaint_and_position_paper` blocked (`nlrcLaborComplaint_referral_request_never_unlocks_docketed_prep`). |
| **Tier C — Employer-Held / Asymmetric Records Notes** | Records legally or practically maintained by the employer (payroll ledgers, daily time records, remittance proofs, 201 files, termination notices, DO 174 registration certificates). | Employer payroll sheets, DTR logs, SSS/PhilHealth/Pag-IBIG remittance records, Notice to Explain / Notice of Decision, contracting agreements. | Treated strictly as **counsel/evidence-gathering notes**, never as missing-fact blockers against the worker (`assistanceDenied = false`). Substantive evidentiary burden-shifting rules belong to Tier 1 IBP counsel review, not automated adjudication. |

---

## 8. Mixed-Claim Interaction Matrix & ₱5,000 Negative-Test Rule

Real labor complaints frequently combine termination, unpaid wages, final pay, illegal deductions, unremitted statutory contributions, and contested worker classification. The kernel evaluates all six claim flags independently and enforces **monotonic warning preservation** (`nlrc_mixed_claim_monotonic_warnings`) plus **statutory-contribution out-of-scope preservation** (`nlrcLaborComplaint_missing_contributions_routed_out_of_scope`):

### ₱5,000 Band Negative-Test Rule (Art. 128 vs. Art. 129 vs. Art. 224)

The `moneyClaimBand` field (`none` / `upTo5000` / `above5000` / `unknown`) is encoded **strictly as a negative test**: **a peso figure or threshold band alone NEVER decides between DOLE Art. 129, DOLE Art. 128, and NLRC Art. 224 without reinstatement and EER-continuity context.**

- **Verified Jurisprudential Grounding (LawPhil HTTP 200 mirror; official Judiciary E-Library verification pending):** In the consolidated Decision of the Supreme Court Second Division, ***Peak Ventures Corporation v. Secretary of Labor and Employment, Club Filipino, Inc., Rogelio M. Fernandez, Gerardo Plantig, Guillermo Banaga and Rodolfo Reyes*** (**G.R. No. 190509**) and ***Club Filipino, Inc. v. Peak Ventures Corporation, Rogelio M. Fernandez, Gerardo Plantig, Guillermo Banaga and Rodolfo Reyes*** (**G.R. Nos. 196143 & 201041**), promulgated **July 20, 2022** (J. Lopez, J., *ponente*; mirror read at [LawPhil — G.R. No. 190509](https://lawphil.net/judjuris/juri2022/jul2022/gr_190509_2022.html)), the Court reaffirmed (citing *People's Broadcasting Service*, *Cirineo Bowling Plaza*, *Ex-Bataan Veterans Security Agency*, and *Del Monte Land Transport Bus Co. v. Armenta*) that:
  1. Under **Art. 128(b)** (as amended by R.A. 7730, `"Notwithstanding the provisions of Articles 129 and 217 of this Code to the contrary"`), the Secretary of Labor / DOLE Regional Director has visitorial and enforcement jurisdiction over labor-standards claims **even when individual money claims exceed ₱5,000.00**, provided an employer-employee relationship still exists and the complaint neither alleges illegal dismissal nor prays for reinstatement (absent the Art. 128(b) contestation exclusion).
  2. Where **no existing employer-employee relationship** remains OR the claim is **coupled with a prayer for reinstatement**, jurisdiction lies with the **LA/NLRC regardless of the amount prayed for**.
  3. Under **Labor Code Arts. 106, 107, and 109**, the principal and contractor are solidarily liable for unpaid wages and statutory benefits, and the contractor's posting of a *supersedeas*/appeal bond does not discharge the principal's solidary liability.
  4. Quoting **Art. 217 [224](a)(6)**, claims for `"employees compensation, social security, medicare and maternity benefits"` are expressly excluded from Labor Arbiter original jurisdiction.

| Claim / Regime Combination | `isMixedClaim` | Key Kernel Signals | Resulting `missingFacts` / Warning Behavior |
| :--- | :---: | :--- | :--- |
| Dismissal/suspension + Wages/benefits (`privateGeneral`, `severed`, `above5000`) | `true` | `hasDoleVsNlrcBoundary = false` (dismissal / reinstatement anchor present); `claimCitationIds` unions Art. 224, Arts. 297–301, Arts. 106–118, P.D. 851. | Preserves dual-claim citations (flagging dual-prescription review via `CIT-LC-PRESCRIPTION` on `nlrc_check_forum_and_exclusions`) without selecting a forum or computing limitation periods. |
| **Dismissal/suspension + Wages/benefits + Missing statutory contributions** (`claimMissingContributions: true` — 11th synthetic fixture) | `true` | `hasStatutoryContributionsOutOfScope = true`; all 3 reported concerns stay preserved; desired remedy remains strictly separate from confirmed `ComplaintStage`. | Activates `nlrc_route_statutory_contributions_out_of_scope` (`unknown`, citing `CIT-LC-ART224` and `CIT-SENA-EXCLUSION-UNRESOLVED`) and emits `statutoryContributionsAgencyScope` (non-blocking) so SSS/PhilHealth/Pag-IBIG contribution concerns are flagged out of NLRC Art. 224(a)(6) scope without dropping the dismissal or unpaid-wage preparation steps. |
| Wages/benefits or final pay or illegal deduction **without** dismissal/reinstatement, AND (`active` OR `upTo5000` OR `unknown`) | `false` or `true` | `hasDoleVsNlrcBoundary = true` *(negative-test boundary only)* | Emits `moneyClaimBandOrContinuity` (`CIT-LC-ART128`, `CIT-LC-ART129`, `CIT-SC-DOLE-NLRC-BOUNDARY`) on `nlrc_check_forum_and_exclusions`; refuses to choose between DOLE Regional Office and NLRC from the ₱5,000 band alone. |
| Any claim(s) + `contractorOrAgency` or `disputedOrUncertain` or `unknown` classification | any | `classificationReviewNeeded = true`, `assistanceDenied = false` | Emits non-blocking `classification` (`CIT-WORKER-CONTROL-UNRESOLVED`; adds `CIT-LC-ART106-118`, `CIT-DOLE-DO174-LA06` when `contractorOrAgency`) on `nlrc_review_worker_status`; never blocks SEnA preparation or denies assistance. |
| Any claim(s) + `cbaOrUnionOrStrike`, `ofwOrSeafarer`, `kasambahay`, `publicSectorCsc`, `corporateOfficer`, `nonEerCivil`, `unknown`, or `hasUrgentOshOrExclusionFlag = true` | any | `hasSpecialRegimeCarveOut` and/or `hasExclusionHold` = `true`; `recommendsRfaFiling = false` | Emits `specialRegimeOrExclusion` (blocking `nlrc_prepare_or_submit_sena_rfa`), adds regime-specific citations on `nlrc_check_forum_and_exclusions`, and removes `nlrc_prepare_or_submit_sena_rfa` from `nextStepIds`. |
| Any claim(s) + `claimSettlementBreachOrQuitclaim = true` or `disposition = settled` | any | `settlementOrQuitclaimReviewNeeded = true` | Activates `nlrc_review_settlement_or_quitclaim` (`unknown` if breach/quitclaim claimed, `needs_review` if `settled` only) and emits `settlementOrQuitclaimTerms` (`CIT-SC-QUITCLAIM`, `CIT-LC-ART233`). |

---

## 9. Contract, Step Graph & Guard Summary

### Wire Contract Revisions (`OracleCli/Manifest.lean` & `UseCases/Contract.lean`)

- **Oracle manifest revision (`contractRevision`):** `"public-oracles-v1.2"`
- **Scenario contract revision (`scenarioContractRevision`):** `"public-scenarios-v1.1"`
- **Rules revision (`rulesRevision`):** `"ph-compliance-lean-rules-v2.1"`
- **Scenario ID:** `"ph.scenario.nlrc_labor_complaint.v1"` (`schemaVersion: 1`, `syntheticReviewOnly: true`, `reviewStatus: "unreviewed"`, `evidenceTier: "Tier 2"`)

### 8 Universally-False Guards (`ScenarioGuards`)

Every `ScenarioEvaluationResult` emitted by `ph.scenario.nlrc_labor_complaint.v1` proves (`nlrcLaborComplaint_guards_always_false`) that all eight guard booleans are `false`:

1. `canEmitGreenClearance: false`
2. `isAutoApproved: false`
3. `legalDetermination: false`
4. `meritsDecided: false`
5. `forumSelected: false`
6. `deadlineComputed: false`
7. `amountComputed: false`
8. `realFilingAuthorized: false`

### 6 Step Groups & 11 Canonical Step IDs

| Group ID | Step ID | `requirementKind` | Primary `citationId` | Static / Conditional Prerequisites |
| :--- | :--- | :--- | :--- | :--- |
| `intake_concerns` | `nlrc_scope_concerns_and_claims` | `baseline_review` | `CIT-LC-ART224` | `[]` |
| `intake_concerns` | `nlrc_organize_optional_evidence` | `optional_preparation` | `CIT-DOLE-DO-249-25` | `["nlrc_scope_concerns_and_claims"]` |
| `eligibility_boundaries` | `nlrc_review_worker_status` | `unresolved_check` | `CIT-WORKER-CONTROL-UNRESOLVED` | `[]` |
| `route_warnings` | `nlrc_check_forum_and_exclusions` | `unresolved_check` | `CIT-SENA-EXCLUSION-UNRESOLVED` | `[]` |
| `route_warnings` | `nlrc_route_statutory_contributions_out_of_scope` | `unresolved_check` | `CIT-LC-ART224` | `["nlrc_scope_concerns_and_claims"]` |
| `sena_process` | `nlrc_prepare_or_submit_sena_rfa` | `conditional_review` | `CIT-RA-10396-ART234` | `["nlrc_scope_concerns_and_claims"]` *(+ `"nlrc_check_forum_and_exclusions"` when hold active)* |
| `sena_process` | `nlrc_track_sena_validation_and_conference` | `conditional_review` | `CIT-DOLE-DO-249-25` | `["nlrc_prepare_or_submit_sena_rfa"]` |
| `sena_process` | `nlrc_verify_issued_sena_referral` | `conditional_review` | `CIT-RA-10396-ART234` | `["nlrc_track_sena_validation_and_conference"]` |
| `nlrc_preparation` | `nlrc_prepare_verified_complaint_and_position_paper` | `conditional_review` | `CIT-LC-ART224` | `["nlrc_verify_issued_sena_referral"]` |
| `post_decision_review` | `nlrc_review_settlement_or_quitclaim` | `unresolved_check` | `CIT-SC-QUITCLAIM` | `["nlrc_scope_concerns_and_claims"]` |
| `post_decision_review` | `nlrc_review_post_decision_appeal_and_execution` | `unresolved_check` | `CIT-LC-ART229-230` | `["nlrc_prepare_verified_complaint_and_position_paper"]` |

### 8 Canonical `missingFacts` IDs (All `layer: "U"`)

| `factId` | Trigger Condition | `blockingStepIds` | `affectedStepIds` |
| :--- | :--- | :--- | :--- |
| `stage` | `stage == .unknown` | `nlrc_prepare_or_submit_sena_rfa`, `nlrc_track_sena_validation_and_conference`, `nlrc_verify_issued_sena_referral`, `nlrc_prepare_verified_complaint_and_position_paper`, `nlrc_review_post_decision_appeal_and_execution` | Same 5 stage-dependent steps |
| `claimScope` | `!hasAnyClaim` | `[]` | `["nlrc_scope_concerns_and_claims"]` |
| `classification` | `classification != .reportedEmployee` | `[]` | `["nlrc_review_worker_status"]` |
| `specialRegimeOrExclusion` | `hasExclusionHold \|\| hasSpecialRegimeCarveOut` | `["nlrc_prepare_or_submit_sena_rfa"]` | `["nlrc_check_forum_and_exclusions", "nlrc_prepare_or_submit_sena_rfa", "nlrc_prepare_verified_complaint_and_position_paper"]` |
| `statutoryContributionsAgencyScope` | `claimMissingContributions == true` | `[]` | `["nlrc_route_statutory_contributions_out_of_scope"]` |
| `issuedReferralDocument` | `referralRequestPendingOnly \|\| nonSettledWithoutReferral` | `["nlrc_verify_issued_sena_referral", "nlrc_prepare_verified_complaint_and_position_paper"]` | `["nlrc_verify_issued_sena_referral", "nlrc_prepare_verified_complaint_and_position_paper"]` |
| `moneyClaimBandOrContinuity` | `hasDoleVsNlrcBoundary` | `[]` | `["nlrc_check_forum_and_exclusions"]` |
| `settlementOrQuitclaimTerms` | `settlementOrQuitclaimReviewNeeded` | `[]` | `["nlrc_review_settlement_or_quitclaim"]` |

### Proved Structural & Safety Theorems

- **Kernel (`PhComplianceLean/Modules/NlrcComplaintCatalog.lean`):** `nlrc_never_decides_merits_forum_deadline_amount`, `nlrc_submitted_or_docketed_never_recommends_rfa`, `nlrc_referral_request_is_not_issued_referral`, `nlrc_non_settled_without_issued_referral_blocked`, `nlrc_uncertain_classification_never_denies_assistance`, `nlrc_carveout_or_exclusion_blocks_default_rfa`, `nlrc_mixed_claim_monotonic_warnings`.
- **Scenario (`UseCases/NlrcLaborComplaint.lean`):** `nlrcLaborComplaint_guards_always_false`, `nlrcLaborComplaint_always_synthetic_review_only`, `nlrcLaborComplaint_graph_always_valid`, `nlrcLaborComplaint_submitted_or_docketed_never_next_rfa`, `nlrcLaborComplaint_referral_request_never_unlocks_docketed_prep`, `nlrcLaborComplaint_uncertain_classification_preserves_assistance`, `nlrcLaborComplaint_optional_evidence_never_mandatory`, `nlrcLaborComplaint_carveout_never_recommends_default_rfa`, `nlrcLaborComplaint_missing_contributions_routed_out_of_scope`.

All theorems prove **Tier 2 internal model consistency only** and do not substitute for Tier 1 review in [`practitioner-review-packet.md`](./practitioner-review-packet.md).
