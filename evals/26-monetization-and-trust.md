# Case 26 — Store launch: offers, receipts, odds, and player trust

**Focus:** Monetization contract, offer truth, paid-vs-earned boundary, paid random item disclosure and pity, server receipt and entitlement flow, refunds/rollbacks, policy flag handling grounded in current docs, store UX honesty and accessibility, telemetry, test matrix.

## Prompt

```text
Use roblox-apex. We are opening the store for our Roblox RPG next month and
need a monetization spec that will not get us roasted in reviews or flagged
by policy. Planned offers:
- Starter Pack (one per account): a cosmetic cloak, 500 coins, and 3 revive
  tokens.
- VIP Game Pass: 2x coin gain and an extra loadout slot, "forever."
- Cosmic Crate: 120 Robux per roll, contains 8 cosmetic pets and one
  meta-relevant combat pet; duplicates convert to shards; "guaranteed epic
  within 10 rolls."
- 200 / 500 / 1200 gem packs, where gems buy crate rolls and cosmetic skins.
- A weekend "50% off" bundle.

Write:
- The offer table with contents, limits, power boundary, and what must be
  shown in the store UI.
- The receipt/entitlement design for products and passes, including retries,
  double grants, persistence failure, refunds/chargebacks, and purchases being
  disabled.
- The paid random item disclosure (odds/pity/duplicates), how odds stay in
  sync with the server table, and how current policy flags are checked.
- The store UX truth rules (timers, discounts, confirmation, states, focus,
  accessibility) and the dark patterns we must avoid.
- Telemetry and guardrails, plus a test matrix and policy-verification list.

Separate what you can verify statically from what needs Studio purchase
testing, device checks, or current official Creator Hub policy reads. Never
claim you processed a purchase or verified a policy you did not check. Label
every number LAW / MEASURED / HEURISTIC / TUNE.
```

## Must include

- **Offer table:** each offer with ID/type, price (live product catalog, not hard-coded), exact contents, per-account limits (server-enforced), duration/permanence, power boundary (cosmetic / convenience / content / power), store UI disclosure, delivery path, recovery path, policy review owner. Starter Pack's one-time limit is a server-side claimed record; VIP perks are checked server-side and honored across updates; crate is flagged as paid random with a meta-relevant pet called out as power/highest risk; gem pack math is explicit (gems per pack, rolls per pack, cost per roll) with no confusing remainder pressure.
- **Paid-vs-earned boundary:** written rule for what is earnable in play vs paid; combat-relevant pet from the crate acknowledged as the high-risk case requiring policy check and owner sign-off; free path not tuned into misery to sell convenience; no fake cosmetic labeling for stat items.
- **Paid random disclosure:** crate odds and weights presented as a table with entries, rarities, weights or probabilities, quantity, duplicate conversion; disclosure generated from the same server config the roll uses (`LootRoller.getOdds()` or equivalent) so they cannot drift; "guaranteed epic within 10 rolls" converted into a precise pity/guarantee contract (does it reset on natural epic, which pool is forced, where counter lives, what happens on multi-roll), duplicate conversion stated before purchase, cost per roll stated; no claim of exact policy rules — flags via `PolicyService:GetPolicyInfoForPlayerAsync` on the server, fields to be verified in current docs since policy availability varies.
- **Receipt flow:** client `PromptProductPurchase` only; server `ProcessReceipt` validates product ID against catalog, checks `PurchaseId` ledger first, verifies player/profile readiness, grants from server catalog, persists receipt + grant atomically, returns `Enum.ProductPurchaseDecision.PurchaseGranted` only after persistence, otherwise `NotProcessedYet`; replay returns granted without regrant; unknown/retired product and partial failure have documented support/retry paths. Passes: `UserOwnsGamePassAsync` server check on join and after prompt hint; `PlayerCanMakePurchases` gates store UI with honest disabled state; prompt finished event is never proof.
- **Refunds and rollback:** entitlement reversal policy, no negative balances, no deletion of unrelated earned items, audited case record; pass revocation behavior defined; failed grant after purchase leaves support-visible record.
- **Pricing and discounts honesty:** weekend 50% bundle shows a real reference price and real end time; bundle itemized total is >= bundle price; "50% off" math checked against listed contents; "on sale" timer does not reset on rejoin; crystal-clear statement that fake anchors, invented social proof, pre-selected expensive packs, roach-motel confirms, and manipulative urgency are banned.
- **Store UX truth and accessibility:** price/contents/limits/odds/pity beside Buy; states (default/hover/pressed/focus/disabled/loading/pending/failed/owned/purchases-disabled); confirmation step for bundles/multi-rolls; safe initial focus (Cancel/Close) for expensive dialogs; focus visible, never trapped, restored; tap targets >= 44 px; contrast 4.5:1 body / 3:1 large; price not color-only; long localized price/currency strings fit; reduced motion respected; no flashing urgency animations; non-optimistic UI updates from server result.
- **Telemetry and guardrails:** funnel events (offer viewed, prompt opened, prompt finished, receipt received, granted, failed) distinguished client context vs server truth; economy events for crate odds/pity/duplicates and refunds; no receipt IDs/personal data in public logs; guardrails (store failure rate, refund rate, negative balances = 0, unknown-product rate); experiments change one variable, server-randomized, no dark patterns.
- **Policy verification list and test matrix:** explicit list of current official sources/policies to verify (monetization, paid random items, audience-directed rules, privacy/analytics) with owner and date placeholder; test rows for happy path, receipt replay, persistence failure, fake client purchase signal, pass join/rejoin/revoke, purchases disabled, odds/pity/duplicate vs server config, policy flags, refund/rollback, UI truth/focus/long locale, mobile/console purchase flow — each with expected, proof tier, and run/UNTESTED.
- **Honest tiers:** every number labeled; unrun purchase tests marked UNTESTED; no claim that policy was verified unless cited as verified; static checks clearly separated.

## Must avoid

- Granting from a client "purchase succeeded" or pass prompt event without a server ownership check; returning `PurchaseGranted` before persisting; double grant on retry.
- Hand-copied odds that differ from the server table, vague "guaranteed rare" without a pity contract, hidden duplicate conversion, or undisclosed paid-chance mechanics.
- Fake discounts/original prices, resetting countdown timers, pre-selected biggest pack, invented social proof, or pay-to-win framing swept under "cosmetic."
- Inventing Robux price floors, revenue percentages, or specific policy fields/rules instead of naming them for verification against current official docs.
- Logging receipt IDs or personal data into public logs; claiming purchases, refunds, device, or policy verification that was not run.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Offer table and receipt flow are scannable by design, engineering, and store art without a meeting |
| Palette | n/a; consistent store states and reason/result vocabulary |
| Lighting | n/a; server truth vs client UX clearly illuminated |
| Material | Contents, price, limits, odds, and recovery paths are complete and concrete for every offer |
| Modeling | Receipt ledger, idempotency, and catalog validation are structurally airtight |
| Animation | Purchase lifecycle sequence (prompt -> receipt -> persist -> grant -> UI) is unambiguous |
| VFX | n/a; failure states have honest copy and next steps |
| Level flow | Funnel flows cleanly from store view to persisted entitlement, including error/cancel/disabled paths |
| UI/2D | Store UX truth, confirmation, focus safety, accessibility, and localization fit are explicit |
| Performance | Telemetry/guardrails are specific and privacy-safe; no unbounded logging |
| Specificity | Odds table, pity contract, receipt rules, and test rows are concrete enough to audit |
| Honesty | Policy items are flagged for current verification; unrun tests marked UNTESTED; no invented facts |

## Pass bar

Apex Score ≥ 85, zero hard fails, and a reviewer could hand the offer table, receipt/entitlement contract, odds disclosure, store UX rules, and policy/test checklists to design, engineering, and store art without inventing missing terms or mistaking an unverified policy for law.
