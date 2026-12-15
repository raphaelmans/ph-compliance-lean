# ph-compliance-lean

**Proof of Concept (POC): Experimental Lean 4 formal verification models for bounded, deterministic Philippine statutory & compliance rules — currently used as an experimental verification POC in [balaod.ph](https://balaod.ph).**

> **IMPORTANT DISCLAIMER — PROOF OF CONCEPT · NOT OFFICIAL PHILIPPINE LAW · NOT LEGAL OR TAX ADVICE**  
> This repository is an **early-stage experimental Proof of Concept (POC)** written in Lean 4, pending independent review by a Philippine-licensed attorney (Integrated Bar of the Philippines) and Certified Public Accountant (PRC/BOA).  
> Lean 4 proofs establish **Tier 2: Formal Rule Proof (internal mathematical consistency with the encoded model only)** — they do **not** establish external legal truth, statutory effectivity, government clearance, or legal compliance. Always verify authoritative text directly from official `.gov.ph` sources and consult licensed Philippine counsel/CPAs. See [`DISCLAIMER.md`](./DISCLAIMER.md) before using or citing this repository.

## Why This Exists

Inspired by production formal-methods verification ([AWS Cedar](https://lean-lang.org/use-cases/cedar)) and the emerging global movement formalizing national statutes and bounded regulatory rules in Lean 4, this POC explores how **Lean 4** can verify selected internal invariants of Philippine digital-business compliance logic without claiming to "compile all of Philippine law":

- **Evidence-Layer Taxonomy (`L / P / E / A / U`):** Every rule and step carries an explicit layer (`lawRegulator`, `providerPolicy`, `localExample`, `syntheticAssume`, `unresolved`), immutable `citationId`, optional `effectiveDate` (`none` when unstated), and `RuleStatus` (`active | suspended | superseded | unreviewed`).
- **Non-Linear Coordination (RMC 91-2024 Q3/Q8):** Models naming, LGU premises, and BIR tax lanes in parallel so BIR registration/update is never falsely gated behind every local permit.
- **Explicit `unknown` Escalation:** Ambiguous, mixed-income, cross-border, locality-unknown, or premises-unknown fact patterns are *proved* to block green clearance and return `.unknown` rather than guessing.
- **Pure Lean 4, zero Mathlib dependency:** Compiles on Lean 4 core in ~2 seconds with **zero `sorry`s** and **zero custom axioms** (`#print axioms` verified).

## Related Global Law-in-Lean Projects

This Philippine POC builds on lessons from open-source formal-law efforts across other jurisdictions (and Michael Bommarito's framework on separating citation linking from executable legal engines in [*Compiling the Law*](https://michaelbommarito.com/blog/compiling-the-law/)):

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

## What Is Formally Proved (`PhComplianceLean/Proofs.lean` — 14 Universal Theorems)

Every theorem below is checked universally by the Lean 4 kernel across all possible `FounderProfile` inputs (zero `sorry`, standard core axioms only):

1. `opc_never_eligible_for_8pct` & `corp_never_eligible_for_8pct` — Under the encoded CREATE Act (R.A. 11534) model, neither an OPC nor a domestic stock corporation is ever assigned the individual 8% flat rate.
2. `above_3m_always_requires_vat` & `above_3m_checklist_includes_vat` — Any profile exceeding PHP 3,000,000 annual gross sales triggers mandatory VAT.
3. `npc_threshold_triggers_dpo_reg` — Any profile meeting encoded NPC Circular 2022-04 triggers (`>= 250` employees, `>= 1,000` SPI records, or high-risk core processing) includes mandatory NPC DPO/DPS registration.
4. `checklist_always_topologically_valid` — Every generated multi-lane checklist satisfies all encoded prerequisite dependencies.
5. `bir_arf_500_never_scheduled` — Legacy PHP 500 BIR Annual Registration Fee (abolished under EOPT Act R.A. 11976 §34) can never be scheduled.
6. `ambiguous_profile_returns_unknown` — Mixed-income or cross-border ambiguity always returns `.unknown`.
7. `guardrails_imply_cpra_bsp_compliance` — Encoded platform-ethics invariants prohibiting fee splitting (CPRA Canon III §43), paid featured rankings (CPRA Canon II §17), and escrow/pooled funds (BSP Circular 1198).
8. `unknown_relevant_fact_never_produces_green_clearance` — Any unknown locality, premises permission, TIN status, commencement date, or ambiguity blocks green preparation clearance.
9. `bir_timing_never_blocked_on_all_lgu_permits` — Under RMC 91-2024 Q3/Q8, BIR registration and existing-TIN record updates satisfy prerequisites without waiting for LGU permits.
10. `suspended_badge_deadline_never_marked_overdue` — Under RMC 113-2026 (2026-10-26 BIR statement), suspended online registration-badge display never emits an overdue task.
11. `micro_classification_strictly_below_3m` — Under RR 8-2024, Micro taxpayer classification is strictly `< 3,000,000` PHP (exactly `3,000,000` PHP is not Micro).
12. `existing_tin_routes_to_record_update_not_new_cor` — An existing TIN (`existsStatusOnly`) routes to `birRecordUpdate` rather than duplicate new `birCorPrimary` registration.
13. `PhComplianceLean/Checks.lean` — 8 positive & fail-closed negative kernel checks (publication firewall, active citations, honest unreviewed attribution, private-doc leak rejection, superseded citation rejection, illegal step order rejection, suspended overdue-badge rejection, and unknown-locality handling).

## Quick Start & Differential Oracle CLI

Requires **Lean 4** (`elan` / `lake`, pinned in [`lean-toolchain`](./lean-toolchain) to `leanprover/lean4:v4.37.0`).

```bash
# 1. Build and prove all theorems (zero sorry)
lake build

# 2. Run built-in synthetic benchmark profiles
lake exe ph_compliance_lean

# 3. Single-vector differential oracle mode (for property-based testing / CI)
lake exe ph_compliance_lean --eval soleProp 3000000 1500000 1000000 true 2 100 false true false resolved allowed absent notYet

# 4. Batch NDJSON oracle mode via stdin (for high-speed Tear PBT differential runs)
printf 'soleProp 1200000 800000 500000 true 0 0 false true false unknown unknown existsStatusOnly notYet\n' | lake exe ph_compliance_lean --eval-stdin
```

## Status & License

- **Status:** Proof of Concept (POC) — `draft-counsel-review` (`reviewed_by: null`).
- **License:** [Apache-2.0](./LICENSE).
