# Contributing & Practitioner Review Guide

We welcome audits, statutory corrections, and formal-proof contributions from:
- **Philippine Attorneys (IBP)** — statutory interpretation, CPRA/UPL guardrails, corporate/IP/privacy boundaries
- **Philippine CPAs (PRC/BOA)** — NIRC, CREATE (R.A. 11534), EOPT (R.A. 11976), BIR RR/RMC thresholds and effective dates
- **Lean 4 / Formal Methods Engineers** — theorem tightening, decidability, zero-`sorry` invariants

## Rules for Pull Requests
1. **Pin Official Primary Sources:** Cite official enacted statutes or regulator issuances (`officialgazette.gov.ph`, `bir.gov.ph`, `sec.gov.ph`, `privacy.gov.ph`, `bsp.gov.ph`, `sc.judiciary.gov.ph`, `lawphil.net`). Never cite blog summaries as authority.
2. **Preserve Explicit `Unknown` Escalation:** Do not hardcode ambiguous, LGU-discretionary, cross-border, or unverified legal interpretations as deterministic rules — return `.unknown` instead.
3. **Zero `sorry` / Zero Custom Axioms:** All PRs must pass `lake build` with zero `sorry` placeholders and zero custom axioms.
4. **No Real PII or Client Data:** All test fixtures must remain 100% synthetic.
