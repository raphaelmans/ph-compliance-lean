# Index 6 · Philippine taxation

**225 research items across four chapters.** This is the standalone tax inventory, not a tax calculator, a list of 225 statutes, or 225 completed proofs. It includes individuals, companies, nonprofit and special entities, estates, transactions and government process. You can start here without selecting a business sector.

[Browse by domain](#domain-map) · [Reuse existing proofs](#digital-proof-reuse) · [Implementation order](#implementation-order) · [Source and review rules](#evidence-rules) · [All domains](../../README.md#domain-indexes)

> Research snapshot: **16 December 2026**. All items in this index are **unreviewed proposals**. None adds a Lean module or an oracle route. Existing proofs remain in their original modules. Not official law, legal or tax advice, or authorization to implement a filing. Independent Philippine counsel and CPA review is pending. See the [disclaimer](../../DISCLAIMER.md).

## Find a tax question

| Chapter | What to open | Items |
|---|---|---:|
| [6A · Income tax](./income.md) | [Taxpayer, source and timing](./income.md#part-1) · [Employment, self-employment and mixed income](./income.md#part-2) · [Deductions, losses and credits](./income.md#part-3) · [Corporate, branch and incentives](./income.md#part-4) · [Investments, capital gains and special taxpayers](./income.md#part-5) · [Returns and settlement](./income.md#part-6) | 66 |
| [6B · Transactions and collections](./transactions.md) | [VAT and refunds](./transactions.md#part-1) · [Percentage taxes, stock transactions, payroll and withholding](./transactions.md#part-2) · [Estates, gifts and documentary stamps](./transactions.md#part-3) · [Excise and mining](./transactions.md#part-4) · [Customs, tariffs and trade remedies](./transactions.md#part-5) | 78 |
| [6C · Administration and local taxation](./administration.md) | [Registration, books, invoices and filing](./administration.md#part-1) · [Audits, penalties, protests, collections, refunds and appeals](./administration.md#part-2) · [Local taxes, situs and fees](./administration.md#part-3) · [Property, valuation, special zones and BARMM](./administration.md#part-4) | 66 |
| [6D · Special laws and charges](./special-laws.md) | [Travel](./special-laws.md#travel) · [Housing and Fire Code](./special-laws.md#land-and-buildings) · [Vehicles, energy and telecom](./special-laws.md#vehicles-and-utilities) · [Sector incentives, donations and reporting](./special-laws.md#incentives-and-reporting) | 15 |

**Example: a shop sells through a marketplace.** One sale can raise separate questions about [the buyer’s invoice](./transactions.md#6b-v18), [withholding on the seller’s settlement](./transactions.md#6b-w04), [the seller’s income-tax credit](./income.md#inc-065) and [which locality receives the sale](./administration.md#6c-l07). Do not create a second sale when the platform pays out, treat withholding as a reduction in gross sales, or assume payment is proof of a credit.

## Domain map

Index 6 owns the tax question. A sector supplies facts, not a second copy of the rule. The links below run both ways. Indexes 2–5 are planned domains, not implemented rule sets.

### Digital economy

[Back to Index 1](../../README.md#domain-1) · Start with [registration](./administration.md#6c-a01), [business income and the 8% election](./income.md#inc-019), [digital VAT](./transactions.md#6b-v14), [platform withholding](./transactions.md#6b-w04), [e-invoicing](./administration.md#6c-a13), [first payroll](./transactions.md#6b-w07) and [cross-border income](./income.md#inc-009). Where a buyer consumes a digital service does not by itself establish income source.

### Food and retail

[Back to Index 2](../../README.md#domain-2) · Check [food and input exemptions](./transactions.md#6b-v08), [senior and disability transactions](./transactions.md#6b-v11), [POS controls](./administration.md#6c-a14), [sweetened beverages](./transactions.md#6b-x05), [branch situs](./administration.md#6c-l07) and [packaging costs](./special-laws.md#6d-12). A permit is not a tax exemption.

### Real estate and property

[Back to Index 3](../../README.md#domain-3) · Classify the [asset and gain](./income.md#inc-051) before selecting [property VAT](./transactions.md#6b-v09), [withholding](./transactions.md#6b-w03), [documentary stamps](./transactions.md#6b-d05), [local transfer](./administration.md#6c-p01) and [annual property tax](./administration.md#6c-p06). [Estates and gifts](./transactions.md#part-3) and [socialized housing](./special-laws.md#6d-04) require separate evidence.

### Construction and permits

[Back to Index 4](../../README.md#domain-4) · Distinguish [long-term contracts](./income.md#inc-003), [retention and billing](./transactions.md#6b-v04), [contractor withholding](./transactions.md#6b-w02), [project-site allocation](./administration.md#6c-l08), [permit fees](./administration.md#6c-l13) and [Fire Code assessments](./special-laws.md#6d-06). A paid assessment does not grant occupancy.

### Regulated industries

[Back to Index 5](../../README.md#domain-5) · Route [financial intermediaries](./transactions.md#6b-p04), [education and hospitals](./income.md#inc-053), [project incentives](./income.md#inc-038), [excise and mining](./transactions.md#part-4), [customs](./transactions.md#part-5), [telecom franchise claims](./special-laws.md#6d-11) and [special jurisdictions](./administration.md#6c-j05) by dated facts. Regulatory licensing does not settle tax treatment.

## Digital proof reuse

[Audited Index 1 snapshot](https://github.com/raphaelmans/ph-compliance-lean/tree/cd2f16e02956c6792eee5787b6a148cbee59d32d) · [Source registry and open gaps](../../SOURCES.md). These references are **partial overlaps**, not completed Taxation rows. Only the first row has a CLI route. Reuse the underlying declaration only if its assumptions, tax period and units match; otherwise return unknown or propose a versioned extension.

| Existing scope | What transfers | What the tax index still needs |
|---|---|---|
| [#1 · Core](../../PhComplianceLean/Model.lean) | Micro boundary, corporate exclusion from the individual election, ambiguity guard, parallel BIR/LGU preparation | [Administrative size](./income.md#inc-004) ≠ [VAT](./transactions.md#6b-v02) ≠ [corporate rate](./income.md#inc-032). Model sales are only an annual proxy. An existing TIN is not proof of a current certificate. |
| [#2 · Evidence](../../PhComplianceLean/Modules/EvidenceReuse.lean), [#3 · Provider policies](../../PhComplianceLean/Modules/ProviderPolicies.lean), [#4 · Rule changes](../../PhComplianceLean/Modules/ShockRadar.lean) | Evidence does not transfer permission; provider approval and suspended sources are distinct | [Version selection](./income.md#inc-001), [branch registration](./administration.md#6c-a02) and [local scope](./administration.md#6c-l01) require their own sources. |
| [#6 · POS](../../PhComplianceLean/Modules/PosAccreditation.lean), [#7 · Invoices](../../PhComplianceLean/Modules/ElectronicInvoicing.lean), [#17 · POS disclaimer](../../PhComplianceLean/Modules/SoftwareIpLiability.lean) | Distinct authorization, issuance, reporting and non-waiver checks | [Cohorts and prior coverage](./administration.md#6c-a13), [equipment and site](./administration.md#6c-a14), [invoice versus settlement](./transactions.md#6b-v18). A classifier cannot establish guilt or authorize operation. |
| [#8 · Digital VAT](../../PhComplianceLean/Modules/DigitalServicesVat.lean) | Standard arithmetic and bounded remitter routing | [Buyer status and prepaid contracts](./transactions.md#6b-v15), input evidence and [refund procedure](./administration.md#6c-r09). An amount is not an assessment. |
| [#9 · Marketplace](../../PhComplianceLean/Modules/MarketplaceWithholding.lean), [#16 · Payment boundaries](../../PhComplianceLean/Modules/BspPaymentBoundaries.lean) | Historical formula and payment-role evidence, not a current withholding engine | [RR 5-2025](./transactions.md#6b-w04): match the effective version, party and base. Equivalent arithmetic does not certify rounding, exceptions or [credit eligibility](./income.md#inc-065). |
| [#10 · OPC and foreign income](../../PhComplianceLean/Modules/OpcForeignIncome.lean) | Individual scope and escalation, not automatic attribution of a foreign company’s profits | [Residence](./income.md#inc-005), [income source](./income.md#inc-008), [treaty](./income.md#inc-010) and [related parties](./income.md#inc-011). |
| [#18 · Hiring](../../PhComplianceLean/Modules/StartupEmployerTriggers.lean) | A reported hire opens a review task, not a positive liability | [Wage exclusions](./income.md#inc-015), [compensation withholding](./transactions.md#6b-w07), [fringe benefits](./transactions.md#6b-w08) and [certificates](./transactions.md#6b-w09). |

## Implementation order

These are unstarted work packages, **not** published GitHub issues. Keep one authoritative rule per provision, version and jurisdiction. Split an item when its obligations have different actors, effectivity or evidence. An ID identifies the research question, never a statutory citation.

- [ ] **Foundation:** [version and period](./income.md#inc-001), [taxpayer and branches](./administration.md#6c-a01), jurisdiction, exact amounts, evidenced rounding and calendar exceptions. Test missing publication, overlapping rules and unknown locality.
- [ ] **Classification:** [sole and mixed earners](./income.md#inc-020), [corporate tests](./income.md#inc-032), [registration](./transactions.md#6b-v02) and [incentive boundaries](./administration.md#6c-j02). Test below, equal and above each applicable boundary.
- [ ] **Transaction to return:** [invoice](./transactions.md#6b-v17) → [collection](./transactions.md#6b-w01) → [recipient credit](./income.md#inc-065) → [settlement](./income.md#inc-066) → [filing and payment](./administration.md#6c-a09). Test duplicate certificates, reversals and partial settlement.
- [ ] **Extend by event:** payroll, capital and property transfers, indirect taxes, customs, special levies, [local law](./administration.md#part-3) and [remedies](./administration.md#part-2). Pin agency, place, forum, receipt/service and interruption evidence before computing a deadline.

## Evidence rules

1. **Source first.** Link to the instrument and pinpoint; compare signed text, amendments, publication, vetoes, implementing orders and controlling decisions for the target period. LawPhil is a reading copy. A BIR digest is not the full issuance. Unconfirmed effectivity stays unset, not the date of retrieval.
2. **Bound the model.** Document actors, exclusions, examples, units and evidence. Keep statutory/regulator rules (`L`), provider policy (`P`), local examples (`E`), synthetic fixtures (`A`) and unresolved inputs (`U`) distinct. A missing order, disputed source or unknown fact must not produce clearance, a guessed deadline or a zero tax bill.
3. **Verify separately.** Add the eventual source ID and implementation to [SOURCES.md](../../SOURCES.md) only when encoded. Require a universal invariant, negative tests, clean `lake build`, `#print axioms` without placeholders or custom axioms and a public-content scan. Track CLI exposure separately. Tier 2 proves internal consistency, not applicability or app behavior.
4. **Retain review gates.** Independent Philippine counsel/CPA review (Tier 1), workflow checks (Tier 3) and application testing (Tier 4) are separate. Do not use the inventory to file returns, authorize transactions or infer professional sign-off.

**Coverage limit.** This is a national topic inventory, not a consolidated tax code or an exhaustive list of every ordinance, treaty, tariff line, charter, case, form or deadline. A named locality, treaty partner, incentive grant, sector or tax period needs its own source check. No active relief window or current rate is certified by this index.
