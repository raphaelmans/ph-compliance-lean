# ph-compliance-lean

**Proof of Concept (POC): Experimental Lean 4 formal verification models for bounded, deterministic Philippine statutory & compliance rules — currently used as an experimental verification POC in [balaod.ph](https://balaod.ph).**

> **IMPORTANT DISCLAIMER — PROOF OF CONCEPT · NOT OFFICIAL PHILIPPINE LAW · NOT LEGAL OR TAX ADVICE**  
> This repository is an **early-stage experimental Proof of Concept (POC)** written in Lean 4, pending independent review by a Philippine-licensed attorney (Integrated Bar of the Philippines) and Certified Public Accountant (PRC/BOA).  
> Lean 4 proofs verify **internal mathematical consistency with the encoded model only** — they do **not** establish external legal truth, statutory effectivity, government clearance, or legal compliance. Always verify authoritative text directly from official `.gov.ph` sources and consult licensed Philippine counsel/CPAs. See [`DISCLAIMER.md`](./DISCLAIMER.md) before using or citing this repository.

## Why This Exists

Inspired by production formal-methods verification ([AWS Cedar](https://lean-lang.org/use-cases/cedar)) and the emerging global movement formalizing national statutes and bounded regulatory rules in Lean 4, this POC explores how **Lean 4** can verify selected internal invariants of Philippine digital-business compliance logic without claiming to "compile all of Philippine law":

- **Bounded deterministic rules only:** Separates encoded statutory/threshold models (`L`) from mutable provider policies (`P`), local examples (`E`), synthetic assumptions (`A`), and unresolved gray areas (`U`).
- **Explicit `unknown` escalation:** Ambiguous, mixed-income, or cross-border fact patterns are *proved* to return `.unknown` rather than guessing.
- **Pure Lean 4, zero Mathlib dependency:** Compiles on Lean 4 core in ~2 seconds with **zero `sorry`s** and **zero custom axioms**.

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

## What Is Formally Proved in This POC (`PhComplianceLean/Proofs.lean`)

Every theorem below is checked universally by the Lean 4 kernel across all possible `FounderProfile` inputs:

1. `opc_never_eligible_for_8pct` & `corp_never_eligible_for_8pct` — Under the encoded CREATE Act (R.A. 11534) model, neither an OPC nor a domestic stock corporation is ever assigned the individual 8% flat income tax rate.
2. `above_3m_always_requires_vat` & `above_3m_checklist_includes_vat` — Any profile exceeding PHP 3,000,000 annual gross sales triggers mandatory VAT.
3. `npc_threshold_triggers_dpo_reg` — Any profile meeting the encoded NPC Circular 2022-04 triggers (`>= 250` employees, `>= 1,000` SPI records, or high-risk core processing) includes mandatory NPC DPO/DPS registration.
4. `checklist_always_topologically_valid` — Every generated step list satisfies all encoded prerequisite dependencies.
5. `bir_arf_500_never_scheduled` — The legacy PHP 500 BIR Annual Registration Fee (abolished under EOPT Act R.A. 11976 §34) can never be emitted.
6. `ambiguous_profile_returns_unknown` — Any profile flagged with mixed-income or cross-border ambiguity must return `.unknown`.
7. `guardrails_imply_cpra_bsp_compliance` — Encoded platform-ethics invariants prohibiting legal fee splitting (CPRA Canon III §43), paid featured lawyer rankings (CPRA Canon II §17), and escrow/pooled funds (BSP Circular 1198).
8. `sample_firewall_holds`, `sample_citations_all_resolve_active`, `sample_review_attribution_honest`, plus 3 fail-closed negative theorems (`PhComplianceLean/Checks.lean`) — Kernel-checked publication firewall, active citation-anchor integrity, honest unreviewed attribution, and rejection of defective bundles.

## Quick Start

Requires **Lean 4** (`elan` / `lake`, pinned in [`lean-toolchain`](./lean-toolchain) to `leanprover/lean4:v4.37.0`).

```bash
lake build
lake exe ph_compliance_lean
```

## Repository Layout (Pure Lean 4)

```text
lean-toolchain                 # Pinned Lean 4 version (v4.37.0)
lakefile.toml                  # Lake package configuration (zero external deps)
PhComplianceLean.lean          # Root library module
PhComplianceLean/Model.lean    # Algebraic data types & deterministic rule evaluators
PhComplianceLean/Proofs.lean   # 9 universal kernel-checked theorems (zero sorry)
PhComplianceLean/Checks.lean   # Kernel-checked firewall, citation-graph & negative proofs
PhComplianceLean/Main.lean     # Executable evaluator over synthetic benchmark profiles
DISCLAIMER.md                  # Legal, tax & formal-verification boundaries
CONTRIBUTING.md                # Review guide for IBP lawyers, PRC CPAs & Lean engineers
LICENSE                        # Apache-2.0
```

## Status & License

- **Status:** Proof of Concept (POC) — `draft-counsel-review` (`reviewed_by: null`).
- **License:** [Apache-2.0](./LICENSE).
