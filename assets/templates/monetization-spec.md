# Monetization Spec — [Offer / Store Name]

## Offer contract

| Field | Value |
|---|---|
| Offer ID / display name | |
| Type | Game Pass / Developer Product / Bundle / Subscription / Paid random item / Currency pack |
| Price (live product ID) | Robux price read from `MarketplaceService:GetProductInfo`; never hard-coded in UI |
| Contents | exact items, currency, quantity, duration, limits |
| Value rationale | expected session earnings / playtime the price replaces or skips |
| Power boundary | cosmetic / convenience / content / power — with rationale |
| Limits | per-account, per-week, stock, expiry, region/audience restriction |
| Delivery path | server receipt / entitlement check -> persist -> grant -> return decision |
| Recovery | refund / chargeback / failed grant / revoked entitlement behavior |
| Policy review | current Roblox monetization, paid random item, and audience rules verified by `apex-platform-auditor` on date |

Rules:

- If the offer cannot be stated honestly in one sentence, do not sell it.
- Permanent passes remain honored across updates; removed features need a published owner policy.
- One-time offers and limits are enforced on the server; hiding a button is not a limit.

## Price and contents truth

| Check | Rule | Verified by |
|---|---|---|
| Reference price / discount | real, previously offered price with real end time; no invented anchor | screenshot audit |
| Bundle math | itemized normal prices sum >= bundle price; bonus is a real extra | arithmetic + store audit |
| Store icon / thumbnail | shows the actual in-game item and contents | truth map |
| Terms placement | price, contents, quantity, duration, limits near the Buy action | UI review |
| Localized price / long strings | fits smallest phone width and largest text scale | screenshot audit |

## Paid random items (if applicable)

| Field | Value |
|---|---|
| Cost per roll / multi-roll | |
| Entries and weights or probabilities | generated from the same server config as the roll (`patterns/LootRoller.luau`) |
| Odds disclosure surface | reachable beside the roll action; text + numbers, not color alone |
| Pity / guarantee | threshold, natural reset rule, duplicate behavior, carry-over rule |
| Duplicate conversion | declared outcome, shown before purchase and in the reveal |
| Policy flags | `PolicyService:GetPolicyInfoForPlayerAsync` honored server-side; fields verified against current docs |
| Audience / regional restrictions | route and UI behavior when restricted |

- No fake countdowns, resetting timers, invented social proof, pre-selected expensive packs, or pity expiry that is not clearly disclosed.
- No free-path misery tuned to sell convenience; tune the free path first.

## Receipt and entitlement flow

```text
Client: PromptProductPurchase(player, productId)      -- UX only
Server: ProcessReceipt(receiptInfo)
  1. validate productId against server catalog
  2. receipt PurchaseId already granted? -> return PurchaseGranted (no second grant)
  3. player/profile loaded and eligible? if not -> return NotProcessedYet
  4. grant contents from server catalog (never client data)
  5. persist receipt record + granted contents atomically
  6. persistence succeeded -> return PurchaseGranted; else -> NotProcessedYet (retry-safe)
```

| Concern | Rule |
|---|---|
| Receipt ledger key | receipt identifier; value: player ID, product ID, payload summary, granted time |
| Receipt retention | long enough to cover retry window |
| Pass entitlement | `MarketplaceService:UserOwnsGamePassAsync` checked server-side on join and after prompt; cached with bounded recheck |
| Pass prompt result | `PromptGamePassPurchaseFinished` is a hint to re-check, never proof |
| Purchases disabled | `MarketplaceService:PlayerCanMakePurchases(player)` consulted before showing store; honest disabled state |
| Client unlock | UI updates only from the server grant result, not optimistic local state |
| Refund / chargeback | revoke reversible entitlement safely, never drive currency negative, log case |
| Unknown / retired product | documented support or fallback; never silently return granted with no grant |

## Store UX and accessibility

| Requirement | Rule |
|---|---|
| States | default / hover / pressed / focus / disabled / loading / pending / failed / owned / purchases-disabled |
| Confirmation | clear confirmation step for bundles and multi-rolls; safe default focus (Cancel/Close) for expensive actions |
| Error copy | payment cancelled, pending, failed, already owned, unavailable — each with honest next step |
| Contrast | 4.5:1 body / 3:1 large text and icons; price not conveyed by color alone |
| Targets and focus | tap targets >= 44 px (48 px working target); gamepad focus visible, never trapped, restored on close |
| Motion | limited motion respected; no flashing urgency animation |

## Telemetry and guardrails

| Event | Source | Key fields (no PII, no receipt IDs in public logs) |
|---|---|---|
| offer viewed / prompt opened / prompt finished | client + server correlation | offer ID, result |
| receipt granted / failed / unknown | server | product ID, result code |
| roll odds / pity trigger / duplicate conversion | server | table ID, entry, pity flag |
| refund / chargeback / support case | server | anonymized case ID |

- Guardrails: store failure rate, unknown-product rate, refund rate, negative-balance count (must be zero), support contacts.
- Experiments change one variable, randomize server-side, and never test dark patterns.

## Test matrix

| Case | Expected | Proof tier | Status |
|---|---|---|---|
| Product happy path | prompt -> receipt -> grant persisted -> `PurchaseGranted` once | Studio with API access | run / UNTESTED |
| Receipt replay | second call returns granted, no second grant | Studio | run / UNTESTED |
| Persistence failure during grant | no partial grant, `NotProcessedYet`, retry grants once | Fault injection + Studio | run / UNTESTED |
| Fake client purchase / entitlement signal | ignored, no grant or unlock | Studio two-client | run / UNTESTED |
| Pass ownership join/rejoin/revoke | entitlement correct per policy | Studio + support simulation | run / UNTESTED |
| Purchases disabled | honest disabled store, no dead-end prompt | Studio / device | run / UNTESTED |
| Odds / pity / duplicate vs config | disclosure matches server table exactly | Static audit + scripted check | run / UNTESTED |
| Policy flags | restricted offer blocked/hidden server-side | Studio / region where testable | run / UNTESTED |
| Refund / rollback | safe reversal, no negative balance | Design review + Studio | run / UNTESTED |
| Store UI truth, focus, contrast, long locale | passes audits; no dark patterns | Screenshot + device audit | run / UNTESTED |

- [ ] Every offer row complete; policy claims verified against current official docs (not memory).
- [ ] Receipt flow and idempotency reviewed statically.
- [ ] Studio purchase tests recorded / UNTESTED.
- [ ] Device/store UI and localization screenshots recorded / UNTESTED.
