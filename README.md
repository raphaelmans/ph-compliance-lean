# ph-compliance-lean

**Proof of Concept (POC): Experimental Lean 4 formal verification models for bounded, deterministic Philippine compliance rules — currently used as an experimental verification POC in [balaod.ph](https://balaod.ph).**

> **IMPORTANT DISCLAIMER — PROOF OF CONCEPT · NOT OFFICIAL PHILIPPINE LAW · NOT LEGAL OR TAX ADVICE**  
> This repository is an **early-stage experimental Proof of Concept (POC)** written in Lean 4, pending independent review by a Philippine-licensed attorney (Integrated Bar of the Philippines) and Certified Public Accountant (PRC/BOA).  
> Lean 4 proofs establish **Tier 2: Formal Rule Proof (internal mathematical consistency with the encoded model only)** — they do **not** establish external legal truth, statutory effectivity, government clearance, or legal compliance. Always verify authoritative text directly from official `.gov.ph` sources and consult licensed Philippine counsel/CPAs. See [`DISCLAIMER.md`](./DISCLAIMER.md) before using or citing this repository.

## Domain indexes

- [**Index 1 · Philippine Digital Economy**](#domain-1) — the only domain with implemented Lean models. The 15 issue scopes cover bounded digital-business questions, not the whole economy.
- [**Index 6 · Philippine Taxation**](./indexes/tax/README.md) — standalone research inventory. **225 candidate items**, not new proofs. Other domains link to the same tax questions instead of maintaining separate tax rules.
- [**Index 7 · Philippine Labor Law and Social Legislation**](./indexes/employment/README.md) — standalone cross-cutting research inventory (**23 candidate items**, lead-only unreviewed proposals; no new Lean modules, oracle routes, or legal approval). Reuses [#18](https://github.com/raphaelmans/ph-compliance-lean/issues/18) as partial readiness overlap only and defers payroll and compensation tax rules to [Index 6](./indexes/tax/README.md).
- [**Indexes 2–5**](#planned-domains) — food and retail, property, building permits and regulated industries. Planned, not implemented.

## Companion Open Research (`balaod.ph/research`)

The source text controls. Guides are optional context; neither a guide nor a proof grants clearance:

`Official text → pinpoint and version → bounded model → proof and negative tests (Tier 2) → independent review (Tier 1)`

- Official `.gov.ph` statutes, issuances, and Judiciary rules are the **sole legal authority**; all literal citation IDs map to a source, non-statutory input or explicit retrieval gap in [`SOURCES.md`](./SOURCES.md) while keeping `.lean` files URL-free.
- Companion guides at [`https://balaod.ph/research`](https://balaod.ph/research) are **Draft Groundwork** pending independent Philippine counsel and CPA review (not legal or tax advice).

---

<a name="domain-1"></a>

## Active Index 1 — Philippine Digital Economy Coverage Checklist

[Tax questions for digital businesses](./indexes/tax/README.md#digital-economy) · [What existing proofs can and cannot establish](./indexes/tax/README.md#digital-proof-reuse)

**15 issue scopes, not exhaustive legal coverage.** The checked status column tracks the Lean task only. Issue #1 appears twice (core and privacy). The [module CLI](ORACLES.md) covers that core and the existing #18 employer-readiness slice only; the other 13 domain modules are library-only. The separate nonstatutory policy library is not an additional legal index. Neither workflow verification (Tier 3) nor application parity (Tier 4) follows from a successful build.

**How to reproduce:** select the applicable version of a primary text → record the pinpoint, layer and gaps → model bounded inputs → prove the invariant → test failures and unknowns → build and audit axioms → separately check CLI parity and obtain independent professional review. Missing texts, implementation details and unresolved interpretations stay open in the [source registry](./SOURCES.md).

**Legend:** `L` = Law/Regulator · `E` = Local Example · `U` = Unresolved/Escalation Hook · **T2** = Lean 4 Proved (zero `sorry`, `#print axioms` clean) · **Oracle** = Wired to legacy `--eval-stdin` CLI (not module discovery) · **T1** = Independent PH Counsel/CPA Signed Off

### 1A · Entity, Tax, EOPT, EIS, Digital VAT & POS
| Status | Module / Issue | Primary Authorities | Research | Layer | T2 Lean | Oracle | T1 Counsel/CPA |
| :---: | :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| `[x]` | [**#1 — Core `L/E/U`, Non-Linear BIR/LGU Timing, Micro `<₱3M`, Badge Suspension & Existing-TIN Review**](https://github.com/raphaelmans/ph-compliance-lean/issues/1) | R.A. 863, R.A. 11232, R.A. 11534, R.A. 11976, RR 8-2024, RMC 91-2024, RMC 113-2026 | [`entity-tax-location-jurisdiction`](https://balaod.ph/research/entity-tax-location-jurisdiction) + [`bir-pos-accreditation-ptu-eis`](https://balaod.ph/research/bir-pos-accreditation-ptu-eis) | `L/U` | `[x]` | `[x]` | `[ ]` |
| `[x]` | [**#6 — POS Accreditation, Merchant PTU, SPM & ESP Authorization**](https://github.com/raphaelmans/ph-compliance-lean/issues/6) | RMO 24-2023, RR 6-2022, Sep 14 2026 Advisory, RMC 110-2026 | [`bir-pos-accreditation-ptu-eis`](https://balaod.ph/research/bir-pos-accreditation-ptu-eis) | `L/U` | `[x]` | `[ ]` | `[ ]` |
| `[x]` | [**#7 — Electronic Invoice Issuance (PTI) vs. Electronic Sales Reporting (ESRS/PTT)**](https://github.com/raphaelmans/ph-compliance-lean/issues/7) | NIRC §§237/237-A, R.A. 12066, RR 11/26-2025, RMC 98-2026 | [`bir-pos-accreditation-ptu-eis`](https://balaod.ph/research/bir-pos-accreditation-ptu-eis) | `L/U` | `[x]` | `[ ]` | `[ ]` |
| `[x]` | [**#8 — Digital-Services VAT & Remittance Allocation (Resident vs. Nonresident B2C/B2B)**](https://github.com/raphaelmans/ph-compliance-lean/issues/8) | R.A. 12023, NIRC §§108-A/108-B/114(D), RR 3-2025, RMC 47-2025 | Primary `.gov.ph` only | `L/U` | `[x]` | `[ ]` | `[ ]` |
| `[x]` | [**#9 — E-Marketplace Creditable Withholding & ₱500k Declaration Gates**](https://github.com/raphaelmans/ph-compliance-lean/issues/9) | Historical RR 16-2023 / RMC 8-2024 model; RR 5-2025 and rounding need separate review | Primary `.gov.ph` only | `L/U` | `[x]` | `[ ]` | `[ ]` |
| `[x]` | [**#10 — OPC Statutory Exclusions, Financing Burden & Worldwide-Income / Form 5472 Escalation**](https://github.com/raphaelmans/ph-compliance-lean/issues/10) | R.A. 11232 §§116/130, NIRC §23(A), IRC §6038A / Form 5472 | [`entity-tax-location-jurisdiction`](https://balaod.ph/research/entity-tax-location-jurisdiction) | `L/U` | `[x]` | `[ ]` | `[ ]` |

### 1B · Data Privacy, AI Governance & Electronic Contracting
| Status | Module / Issue | Primary Authorities | Research | Layer | T2 Lean | Oracle | T1 Counsel/CPA |
| :---: | :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| `[x]` | **Core NPC DPO/DPS Registration Thresholds** *(included in [#1](https://github.com/raphaelmans/ph-compliance-lean/issues/1))* | R.A. 10173, NPC Circular 2022-04 (≥250 emp / ≥1,000 SPI / high-risk) | [`data-privacy-npc-compliance`](https://balaod.ph/research/data-privacy-npc-compliance) | `L/U` | `[x]` | `[x]` | `[ ]` |
| `[x]` | [**#11 — PIC vs. PIP Roles, Outsourcing DPA vs. Data Sharing & PI/SPI Lawful-Basis Gates**](https://github.com/raphaelmans/ph-compliance-lean/issues/11) | R.A. 10173 §§12–13, 2016 IRR §§20/44, NPC Cir. 2020-03 | [`data-privacy-npc-compliance`](https://balaod.ph/research/data-privacy-npc-compliance) | `L/U` | `[x]` | `[ ]` | `[ ]` |
| `[x]` | [**#12 — 72-Hour Data Breach Notification, ASIR & Cross-Border Cloud Accountability**](https://github.com/raphaelmans/ph-compliance-lean/issues/12) | R.A. 10173 §§20(f)/21, IRR §§38–41/50, NPC Cir. 16-03, Adv. 18-01 | [`data-privacy-npc-compliance`](https://balaod.ph/research/data-privacy-npc-compliance) | `L/U` | `[x]` | `[ ]` | `[ ]` |
| `[x]` | [**#13 — AI Automated Decision-Making, Profiling & LLM SPI Redaction Guardrails**](https://github.com/raphaelmans/ph-compliance-lean/issues/13) | R.A. 10173, NPC Cir. 2022-04, NPC Adv. 2024-04, EO 131 | [`data-privacy-npc-compliance`](https://balaod.ph/research/data-privacy-npc-compliance) *(EO 131 AI: Primary `.gov.ph` only)* | `L/U` | `[x]` | `[ ]` | `[ ]` |
| `[x]` | [**#14 — Affirmative Clickwrap Assent & Electronic Contract Validity Gates**](https://github.com/raphaelmans/ph-compliance-lean/issues/14) | R.A. 8792 §§8–9/16, Civil Code (R.A. 386) | [`payments-ecommerce-bsp-dti`](https://balaod.ph/research/payments-ecommerce-bsp-dti) | `L/U` | `[x]` | `[ ]` | `[ ]` |

### 1C · Digital Commerce, Consumer Protection, BSP Payments
| Status | Module / Issue | Primary Authorities | Research | Layer | T2 Lean | Oracle | T1 Counsel/CPA |
| :---: | :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| `[x]` | [**#15 — Internet Transactions Act, 7-Day Internal Redress & Advertising Guardrails**](https://github.com/raphaelmans/ph-compliance-lean/issues/15) | R.A. 11967 §§21–24, DTI OBD/Trustmark, R.A. 7394 Art. 50 | [`payments-ecommerce-bsp-dti`](https://balaod.ph/research/payments-ecommerce-bsp-dti) | `L/U` | `[x]` | `[ ]` | `[ ]` |
| `[x]` | [**#16 — BSP Payment Boundaries: Direct Billing vs. OPS, MAL & Closed-Loop EMI**](https://github.com/raphaelmans/ph-compliance-lean/issues/16) | R.A. 11127, BSP Cir. 1049, Cir. 1166, Cir. 1198 §§503.4–5 | [`payments-ecommerce-bsp-dti`](https://balaod.ph/research/payments-ecommerce-bsp-dti) | `L/U` | `[x]` | `[ ]` | `[ ]` |

### 1D · IP, Software Liability, Remote Hiring, Marketplace Ethics & Cross-Cutting Kernels
| Status | Module / Issue | Primary Authorities | Research | Layer | T2 Lean | Oracle | T1 Counsel/CPA |
| :---: | :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| `[x]` | [**#17 — Software Copyright, Trademark Registration & Use Windows, POS Disclaimer Limits**](https://github.com/raphaelmans/ph-compliance-lean/issues/17) | R.A. 8293 §§122–124, 145, 172, 178; R.A. 10372, R.A. 8491, IPOPHL MC 2023-001, NIRC §264-B, Civil Code | [`ip-software-licensing-liability`](https://balaod.ph/research/ip-software-licensing-liability) | `L/U` | `[x]` | `[ ]` | `[ ]` |
| `[x]` | [**#18 — Startup Hiring & Remote-Work Review Triggers**](https://github.com/raphaelmans/ph-compliance-lean/issues/18) | R.A. 11199, R.A. 11223, R.A. 9679, NIRC §§78–79, R.A. 11165; DOLE scope and notice unresolved | Primary `.gov.ph` only | `L/U` | `[x]` | `[ ]` | `[ ]` |
| `[x]` | [**#2 — Candidate Evidence Reuse != Transferred Permission & Dec 31 Permit Expiry**](https://github.com/raphaelmans/ph-compliance-lean/issues/2) | DTI/BIR/LGU separation, PD 856 / DOH IRR §3(5) year-end expiry | [`entity-tax-location-jurisdiction`](https://balaod.ph/research/entity-tax-location-jurisdiction) | `L/E/U` | `[x]` | `[ ]` | `[ ]` |

---

## Index 6 · Philippine Taxation

[Open the standalone tax index](./indexes/tax/README.md) · [Cross-domain map](./indexes/tax/README.md#domain-map) · [Implementation backlog](./indexes/tax/README.md#implementation-order)

| Research inventory | Items | Implementation status |
|---|---:|---|
| [Income tax, business structures, gains and incentives](./indexes/tax/income.md) | 66 | Research only |
| [VAT, withholding, percentage taxes, transfers, DST, excise and customs](./indexes/tax/transactions.md) | 78 | Research only |
| [Administration, remedies, LGU, real property and regional taxation](./indexes/tax/administration.md) | 66 | Research only |
| [Special taxes, regulatory charges and sector incentives](./indexes/tax/special-laws.md) | 15 | Research only |

Each entry identifies the question, source, proposed proof and a failure or unresolved case. The inventory references relevant Index 1 work without counting it again. It does not implement a tax calculator, current filing calendar or professional review.

---

## Index 7 · Philippine Labor Law and Social Legislation

[Open the standalone labor index](./indexes/employment/README.md) · [NLRC complaint catalog (synthetic / review-only)](./indexes/employment/nlrc-complaint-catalog.md) · [Practitioner review packet (IBP review pending)](./indexes/employment/practitioner-review-packet.md) · [Existing #18 overlap](./indexes/employment/README.md#existing-18-overlap) · [Index 6 tax boundary](./indexes/employment/README.md#tax-ownership) · [Evidence rules](./indexes/employment/README.md#evidence-rules)

This index uses **editorial classification only**, separate from substantive Philippine law: the subject name follows the [Supreme Court 2026 Bar Examinations subject list](https://sc.judiciary.gov.ph/bar-2026/) (and Bulletin No. 1 schedule), while the six selected division headings follow §§III–VIII of the [Supreme Court 2026 Bar Bulletin No. 1 syllabus ("Labor and Social Legislation")](https://sc.judiciary.gov.ph/wp-content/uploads/2025/10/2026-BAR-Bar-Bulletin-No.-1-October-16-2025.pdf) (§II recruitment and placement is not covered here). Neither document confers substantive legal authority.

| Research division | Items | Implementation status |
|---|---:|---|
| [7A · Employment relationship (§III)](./indexes/employment/README.md#employment-relationship) | 4 | Lead-only research |
| [7B · Labor standards (§IV)](./indexes/employment/README.md#labor-standards) | 6 | Lead-only research |
| [7C · Labor relations (§V)](./indexes/employment/README.md#labor-relations) | 3 | Lead-only research |
| [7D · Suspension and termination (§VI)](./indexes/employment/README.md#suspension-termination) | 4 | Lead-only research |
| [7E · Social legislation (§VII)](./indexes/employment/README.md#social-legislation) | 3 | Lead-only research |
| [7F · Labor adjudication (§VIII)](./indexes/employment/README.md#labor-adjudication) | 3 | Lead-only research |

All 23 entries are unreviewed research leads with explicit pinpoint, version, and review gaps. Existing [`#18`](https://github.com/raphaelmans/ph-compliance-lean/issues/18) remains partial readiness overlap only, and [Index 6](./indexes/tax/README.md) retains sole ownership of payroll and compensation tax questions.

---

<a name="planned-domains"></a>

## Future Domain Indexes (Planned — Not Yet Modeled)

These Philippine regulatory domains are **out of scope for the current POC** and listed here transparently as future index candidates once Index 1 reaches counsel-reviewed maturity:

| Future Index | Domain Scope | Example Philippine Authorities (To Source-Pin Later) | Status |
| :--- | :--- | :--- | :--- |
| <a name="domain-2"></a>**Index 2 · Physical Food & Retail** | Brick-and-mortar restaurants, cloud kitchens, retail stores, physical-merchant POS · [Food and retail tax references](./indexes/tax/README.md#food-and-retail) | LGU Code (R.A. 7160), Sanitation Code (P.D. 856), BFP Fire Code (R.A. 9514), FDA AO 2014-0029 / AO 2024-0015 | Planned *(boundary stress-test only in `#2`/`#3`)* |
| <a name="domain-3"></a>**Index 3 · Real Estate & Property** | Land transfers, condo/subdivision sales, broker/developer compliance, property taxation · [Property tax references](./indexes/tax/README.md#real-estate-and-property) | Property Registration Decree (P.D. 1529), DHSUD / P.D. 957, RESA (R.A. 9646), BIR CGT / DST / eCAR, LGU Transfer Tax & RPT | Planned — Not Yet Modeled |
| <a name="domain-4"></a>**Index 4 · Building & House Permits** | Residential & commercial construction, renovation, occupancy clearances · [Construction tax references](./indexes/tax/README.md#construction-and-permits) | National Building Code (P.D. 1096), LGU Office of the Building Official (OBO), Locational/Zoning Clearance, BFP FSEC/FSIC (R.A. 9514), Occupancy Permits | Planned — Not Yet Modeled |
| <a name="domain-5"></a>**Index 5 · Regulated Industry Verticals** | Fintech/VASP/Lending apps, Healthcare/Telemedicine, EdTech · [Regulated sectors tax references](./indexes/tax/README.md#regulated-industries) | BSP VASP / SEC Lending (R.A. 9474), DOH/FDA Health Regulations, DepEd/CHED rules | Planned — Not Yet Modeled |

---

## Related Global Law-in-Lean Projects

This Philippine POC builds on lessons from production formal verification ([AWS Cedar](https://lean-lang.org/use-cases/cedar)), Michael Bommarito's framework in [*Compiling the Law*](https://michaelbommarito.com/blog/compiling-the-law/), and open-source Lean 4 statutory projects worldwide:

| Jurisdiction | Project | Focus / Inspiration |
| :--- | :--- | :--- |
| **United States** | [`lexifina/lean-us-law`](https://github.com/lexifina/lean-us-law) & [`us-tax-code-lean`](https://github.com/kavanaghpatrick/us-tax-code-lean) | US federal & state statutes as Lean 4 data, cross-reference fault detection, and Title 26 tax-rule exploration |
| **Indonesia** | [`thoriqakbar0/hukum-id-lean`](https://github.com/thoriqakbar0/hukum-id-lean) | Bounded, deterministic Indonesian law & tax rules in Lean 4 with explicit `Unknown` returns and official-enactment pinning |
| **Canada** | [`richardsondx/lean-canadian-law`](https://github.com/richardsondx/lean-canadian-law) | Canadian federal Acts and regulations as Lean 4 structural data with kernel-checked cross-references |
| **Netherlands** | [`degrootruben/lean-dutch-law`](https://github.com/degrootruben/lean-dutch-law) | Dutch national *regelingen* in Lean 4 checking tagged cross-references and listing dangling references |
| **Mexico** | [`CoyStan/lean-mexican-law`](https://github.com/CoyStan/lean-mexican-law) | Mexican federal and state statutes as verifiable Lean 4 data with citation and regulatory proofs |
| **China** | [`lean-cn-law/lean-cn-law`](https://github.com/lean-cn-law/lean-cn-law) | Open-source Lean 4 formalization & machine-checked legislative verification of PRC statutory law |
| **Taiwan** | [`madeyexz/taiwan-law-lean`](https://github.com/madeyexz/taiwan-law-lean) | Taiwan's Constitution, interpretations, and statutory fault proofs in Lean 4 |
| **South Korea** | [`CodeBBakGoSu/krlaw`](https://github.com/CodeBBakGoSu/krlaw) | Korean statutes checked in Lean 4 for broken citations and drafting defects |
| **Japan** | [`eightman999/jp-law-lean`](https://github.com/eightman999/jp-law-lean) | Japanese e-Gov statutes extracted to Lean 4 cross-reference existence proofs |
| **Poland** | [`mateuszkardas/polish-law-lean`](https://github.com/mateuszkardas/polish-law-lean) | Polish statutes analyzed for drafting defects with selected findings checked in Lean 4 |

---

## What the Lean kernel checks

Import `PhComplianceLean.Model` for the 13 legal facts and legal checklist. `Architecture` checks its resolved imports during `lake build`. The statutory library does not import platform policies. A [separate policy library](PhPlatformPolicies/SOURCES.md) shares only the common vocabulary; the neutral CLI checks resolved imports across both libraries. See [the oracle contract](ORACLES.md) for the complete audit and test commands.

### Core only — issue #1

Checked universally by the Lean 4 v4.37.0 kernel with **zero `sorry`** and **standard core axioms only** (`#print axioms` verified):
- `opc_never_eligible_for_8pct` & `corp_never_eligible_for_8pct` (corporate exclusion from the modeled individual election; see NIRC §24 as amended by TRAIN)
- `above_3m_always_requires_vat` & `above_3m_checklist_includes_vat` (annual-sales proxy only; not a complete VAT registration test)
- `npc_threshold_triggers_dpo_reg` (NPC Circular 2022-04)
- `checklist_always_topologically_valid` (multi-lane prerequisite soundness — 0 axioms)
- `bir_arf_500_never_scheduled` (EOPT Act R.A. 11976 §34)
- `ambiguous_profile_returns_unknown` & `unknown_relevant_fact_never_produces_green_clearance` (Non-UPL safety)
- `bir_timing_never_blocked_on_all_lgu_permits` (RMC 91-2024 Q3; model timing invariant)
- `suspended_badge_deadline_never_marked_overdue` (RMC 113-2026 / 2026-10-26 BIR statement)
- `micro_classification_strictly_below_3m` (RR 8-2024: `3,000,000` PHP is not Micro)
- `existing_tin_routes_to_record_update_not_new_cor` (no duplicate TIN; required certificates still need review)
- `excluded_conduct_flags_are_false` (CPRA Canon II §17 / III §43 & BSP Cir. 1198) — the three flags are false by construction; this does not establish compliance or clearance.
- Plus 3 fail-closed kernel checks in `PhComplianceLean/Checks.lean`.

## Quick Start & Differential Oracle CLI

Use `--manifest` for discovery and [the module contract](ORACLES.md) for JSON and NDJSON. The unchanged legacy `--eval` and `--eval-stdin` modes accept **13 space-separated fields**, not JSON input. Batch mode emits one JSON object per nonblank input line and stops on a malformed vector. Order: entity, sales, net income, assets, election, employees, sensitive record count, high risk, ambiguity, locality, premises, TIN status, commencement. See [the parser](./PhComplianceLean/Oracle.lean) for allowed values. The input and output concern the core model, not every imported module.

Requires **Lean 4** (`elan` / `lake`, pinned in [`lean-toolchain`](./lean-toolchain) to `leanprover/lean4:v4.37.0`).

```bash
# 1. Build and prove all theorems (zero sorry)
lake build

# 2. Display the scope notice
lake exe ph_compliance_lean

# 3. Single-vector differential oracle mode
lake exe ph_compliance_lean --eval soleProp 3000000 1500000 1000000 true 2 100 false false resolved allowed absent notYet

# 4. One space-separated input vector per line; NDJSON output
printf 'soleProp 1200000 800000 500000 true 0 0 false false unknown unknown existsStatusOnly notYet\n' | lake exe ph_compliance_lean --eval-stdin
```

## Status & License

- **Status:** Proof of Concept (POC) — `draft-counsel-review` (`reviewed_by: null`).
- **License:** [Apache-2.0](./LICENSE).
