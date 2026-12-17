# PhPlatformPolicies disclaimer

`PhPlatformPolicies` models private platform onboarding and policy only. Its scope is strictly non-statutory. Layer P represents mutable policy hypotheses. Layer U marks unresolved questions. Neither layer represents Layer L Philippine law or regulation.

## What a result means

- A platform block, restriction or denial never implies that an activity is illegal under Philippine law.
- No result grants or implies automatic provider approval, onboarding acceptance or account activation. `isAutoApproved` always returns `false`, even when modeled verification succeeds.
- No platform policy or Merchant-of-Record arrangement waives Philippine statutory registration, tax, labor or privacy obligations. `preserveRegistration` returns the externally supplied statutory registration requirement unchanged. It does not determine which requirements apply.

## Historical model and evidence limits

`evaluateProvider` reproduces the historical model adapted from public predecessor `9b99b1d`. Its illustrative conditions do not establish a provider’s current requirements.

`assessPolicy` limits its assessment to the narrow first-party retrieval notes in [the policy source register](SOURCES.md). It withholds unsupported outcomes. A retrieval date does not establish when a policy took effect or whether it still applies. Neither function performs a live platform status check.

## Review status

**Tier 2 Formal Rule Proof** establishes only the internal mathematical consistency of the modeled rules. It does not validate the assumptions or establish real-world compliance. Independent Tier 1 review by IBP counsel and a PRC CPA is pending. This library provides no legal, tax or compliance advice.
