# 33 — Monetization, store truth, and policy safety

Players forgive a lot of jank. They do not forgive feeling tricked about money. Monetization is a trust system: every offer must be exactly what it says, every purchase must grant once and persist, every randomized paid outcome must be disclosed and policy-checked, and every store screen must be honest about price, contents, duration, and odds. A single misleading bundle or double-charged receipt poisons reviews, support queues, and platform standing.

This reference covers offer types, the paid-vs-earned power boundary, pricing and value, paid random items, receipt and entitlement engineering, store truth, refunds and rollbacks, and the tests that must pass before a store goes live. It is design and engineering guidance, not legal advice; **verify current Roblox monetization, paid random item, audience, and regional policies with `apex-platform-auditor` and the official Creator Hub before shipping any offer.** Policy details change; never present a guess as LAW.

## 1. The monetization contract

Every offer gets a row before it gets art:

```text
Offer:        id, display name, type, price, currency
Contents:     exact items / currency / duration / limits / odds or pity (if random)
Value:        what the player gets, why it is worth the price, what it replaces
Power:        cosmetic / convenience / content / power — and why that is acceptable
Limits:       per-account, per-week, stock, expiry, region/audience restrictions
Delivery:     server grant path, receipt/entitlement record, idempotency key
Truth:        store art, icon, text, and in-game contents match exactly
Policy:       policy flags, audience check, disclosure review, owner sign-off
Recovery:     refund/chargeback/rollback path; what happens if persistence fails
```

If the offer cannot be explained in one honest sentence to a player, do not sell it.

## 2. Offer types and what each one demands

| Type | Examples | Must state | Main risk |
|---|---|---|---|
| **Game Pass** | permanent VIP, extra inventory tab, cosmetic aura | permanent or not, exact perks, any limits | granting perks from a client signal; ownership check skipped |
| **Developer Product** | currency pack, revive token, one-time bundle | exact amount/contents, repeatability, price | receipt replay, double grant, grant before persistence |
| **Bundle** | starter pack, season bundle, cosmetic set | every item, quantities, duration, original price if discounted, limit | implying more value than is delivered; fake discount |
| **Subscription** | monthly membership, recurring perk | renewal terms, price cadence, cancellation path, what happens on lapse | hidden renewal, perk stacking/expiry bugs |
| **Paid random item** | loot crate, gacha, paid egg with rare outcomes | odds/weights, pity rule, duplicate conversion, cost per roll | undisclosed odds, manipulative pressure, regional/audience restrictions |
| **Currency pack / soft currency purchase** | Robux → gems/coins | exact amount, bonus split, caps, what it can/cannot buy | confusing exchange math; pay-to-win framing |
| **Cosmetic / convenience only** | skins, emotes, extra save slots | exactly what changes and what does not | implying power; broken entitlement restore |

Offer-type rules:

- **Permanent means permanent.** A pass sold as permanent must remain honored after updates; if a mode or feature is removed, have an explicit published policy for existing owners.
- **One-time means server-enforced.** Starter packs and first-purchase bonuses need a server-side claimed record; hiding the button on the client is not a limit.
- **Bundles state total contents and limits.** Show the full list, quantities, and any expiry before purchase; if a discount is shown, show the real unchanged reference price and duration.
- **Subscriptions show renewal and cancellation plainly.** Entitlement checks must handle launch, renewal, cancellation, lapse, and re-subscribe without granting twice or stripping permanent items.
- **Paid random items are a policy product, not just a drop table.** See §4.

## 3. Paid vs earned, and the power boundary

Write the boundary down. It prevents both pay-to-win drift and accidental paywalls.

| Boundary | Rule | Examples |
|---|---|---|
| **Earned** | Obtainable through play within a stated reasonable time; the primary progression path | core weapons, story artifacts, quest pets, skill unlocks |
| **Cosmetic** | Changes look/identity only; never stats, hitboxes, timings, or readability | skins, trails, bases, emotes, nameplates |
| **Convenience** | Saves time or friction without exclusive power: extra loadout slot, inventory tab, fast travel | passes, extra slots, XP boosts that do not gate content exclusively |
| **Content** | New maps, quests, or modes. State whether it is matchmaking-separate and whether it affects shared progression | expansion pass, story chapter |
| **Power** | Stats, exclusive meta-defining items, or locked-win mechanics | Highest policy and design risk; require explicit owner sign-off and community rationale |

Rules:

- **Never sell an artifact, pet, or weapon as "cosmetic" if it changes stats, hitbox, cooldown, or readability.** Call it power and own the decision.
- **Paid random outcomes that grant power** are the highest-risk combination. Prefer cosmetic or duplicate-convertible tables, publish odds, and check current policy for the game's audience and regions.
- **Convenience cannot become a hidden gate.** If inventory space, energy, or timers are tuned so the game is miserable without buying, that is a dark pattern, not convenience. Tune the free path first in playtest.
- **Keep tradeable and non-tradeable separate.** Paid exclusive items with trading introduce economy and policy complexity; if in doubt, make them bound to the account.
- **Document the player-facing promise.** "Everything that affects combat is earnable in play" is a sentence the whole team can test against.

## 4. Paid random items and odds disclosure

If the player pays Robux (directly or via a purchased currency) and receives a random outcome, treat it like a regulated product.

- **Publish odds from the server's real table.** Generate the disclosure from the same config the server rolls against (`patterns/LootRoller.luau` `getOdds()` or equivalent), not from a hand-copied marketing table. Every entry lists its probability or weight-derived percentage, at the precision players see.
- **State pity and guarantees plainly.** If a rare outcome is guaranteed within N rolls, say so and show the player's progress; define whether a natural hit resets the counter, whether duplicates count, and whether pity carries across banners/events. The server owns the counter.
- **Disclose duplicates and conversions before purchase.** Say whether duplicates are possible, what they convert to, and whether the converted currency can buy more rolls. A duplicate that yields nothing useful reads as a scam even when legal.
- **Show the cost per roll and per multi-roll in Robux or purchased currency.** Do not hide currency conversions behind confusing pack math; show the total cost and what the player receives.
- **No manipulative pressure:** no fake countdown timers, no "last chance" that resets, no animated urgency on a purchase button, no pity progress that silently expires unless clearly stated, no default-selected purchase, no confusing double-negative confirm buttons, no spending prompts after failure/frustration loops.
- **Respect policy flags.** Call `PolicyService:GetPolicyInfoForPlayerAsync(player)` on the server and honor the returned flags (for example restrictions around paid random items, trading, or content sharing). Policy availability can vary by player, region, and platform; read current official docs for the exact fields and bake the handling into the offer table. Do not decide compliance on the client.
- **Audience check.** If the experience is directed at or likely played by children, assume stricter scrutiny: check current policies for paid random items, advertising, and spending controls before building the feature, not after.
- **Verification costs money.** If you simulate rolls to test odds, use the injected RNG in `LootRoller` and unit tests rather than buying products in production.

## 5. Pricing and value

Price is a design claim: "this is worth more to you than the money and effort it takes." Prove it with arithmetic, not vibes.

- **Compare against earned playtime.** State expected hourly/session earnings for soft currency and what a pack grants. If a pack skips 40 hours of play, it may be overpriced for the session length or the earn rate is broken; fix the curve.
- **State what the price replaces.** Zero-to-one purchases (first cosmetic, first convenience) convert for a different reason than endgame bundles; price and copy should match the player's stage.
- **Reference price honesty.** If you show a strike-through or "X% off", it must be a real, previously offered or stated reference price, with a real end time. No invented anchors.
- **Bundle math must add up.** Sum the itemized values at their normal store prices; the bundle price must not be higher than buying the same contents separately, and any "bonus" must be an actual extra with a stated value.
- **Avoid price traps between currencies.** Show what each currency is and what it buys; keep pack sizes aligned with real offer prices so players are not left with unusable remainders by design. Unused remainder pressure is a dark pattern.
- **Regional pricing/platform pricing:** follow current Roblox pricing tools and policies rather than hard-coding exchange tricks. Verify how your offer appears across devices and regions in test.
- **No paywalled pain.** Retries, energy walls, inventory limits, and timers must be tuned to be tolerable without paying. If telemetry shows players quitting at a wall, the wall is the bug.

## 6. Receipts, entitlements, and delivery

Purchases are asynchronous, retryable, and can arrive twice. The server flow is the only path to a grant.

### 6.1 Developer products (receipt flow)

1. Player prompts purchase on the client: `MarketplaceService:PromptProductPurchase(player, productId)`.
2. Roblox calls the server `ProcessReceipt` callback with receipt info (receipt ID `PurchaseId`, player, product ID, and related fields). Validate the product ID against your catalog.
3. Check whether this `PurchaseId` is already recorded as granted for this player. If yes, return `Enum.ProductPurchaseDecision.PurchaseGranted` immediately — never grant twice.
4. Validate the player and profile are loaded, the product is still for sale, and grant the contents from the server catalog (never client data).
5. **Persist** the receipt ID and the granted contents atomically with the profile (or record the receipt in a durable idempotent grant ledger).
6. Only after persistence succeeds, return `Enum.ProductPurchaseDecision.PurchaseGranted`.
7. If persistence fails or the player is not ready, do not grant partially and return `Enum.ProductPurchaseDecision.NotProcessedYet` so Roblox can retry. Make the retry path safe.
8. If the catalog no longer contains the product, do not silently grant nothing while returning granted for a known purchase; have a documented support/refund or fallback path.
9. Record outcome metrics (granted / retried / failed / unknown product) without logging receipt IDs publicly.

### 6.2 Passes and entitlements

- Grant pass perks from server checks, not client signals. Check ownership with `MarketplaceService:UserOwnsGamePassAsync(userId, gamePassId)` on join and after `PromptGamePassPurchaseFinished` (server-side prompt result or a re-check), then cache per session with a bounded TTL/recheck policy.
- `PromptGamePassPurchaseFinished` fires with purchase info; treat it as a hint to re-check ownership server-side, not as proof.
- If a pass grants a permanent item or slot, store the entitlement or derive it from the ownership check consistently; define what happens if the pass is later revoked by support.
- Use `MarketplaceService:PlayerCanMakePurchases(player)` before showing purchase UI; if purchases are disabled (for example in some regions or by platform/parental controls), hide or disable the store honestly rather than failing at click.
- Fetch product/pass metadata with the current `MarketplaceService:GetProductInfo`/`GetProductInfoAsync` API, validate that the price/name still matches your catalog, and cache it; never hard-code a price that can drift from the live item.

### 6.3 Entitlement state and rollback

- **Receipt ledger:** keyed by `PurchaseId` (or the current official receipt identifier), value `{ playerId, productId, grantedAt, payloadSummary }`, retained long enough to cover retries. Keep it in the same atomic profile update or a durable store that cannot diverge from the grant.
- **Client is untrusted:** ignore any client-sent "purchase succeeded" or "I own the pass" signal for granting; local prompts are UX only.
- **Refund/chargeback:** know what your game does if Roblox reverses a purchase (remove the granted entitlement/currency if recoverable, never drive balance negative, log the case). Follow current Roblox guidance for refund handling; do not build custom off-platform refund flows.
- **Failed grant after purchase:** leave a support-visible record and an idempotent retry path. "The player paid and got nothing, silently" is the worst possible bug.
- **Insufficient-currency/price changes:** re-read price from the server catalog at purchase time. If the client showed a stale price, reject and refresh rather than charging a mismatched amount.

## 7. Store UX truth

The store interface is where trust is won or lost. Treat every tile as a claim that must match the game.

- **Show the real item.** Store icon, thumbnail, and banner must come from the actual model/VFX in-game, not an aspirational render. If the item is a bundle, show what is inside.
- **State all terms near the buy button:** price, contents, quantity, duration, limits, and odds/pity if random. No essential term only in a linked document or tiny footer.
- **Offer purpose and limits.** "One per account", "cosmetic only", "includes 200 gems", "ends Sunday 23:59 UTC" — clear, short, localized.
- **Confirmation step for Robux purchases with meaningful content.** The platform shows the purchase prompt; your own UI must not make a single accidental tap buy a bundle or trigger a multi-roll. Avoid pre-selecting the biggest pack.
- **No dark patterns:** fake scarcity, resetting timers, fake social pressure ("3 friends bought this" invented), roach-motel confirmation wording, hidden opt-ins, difficult cancellation, or pay-to-continue failure loops. Also avoid "first purchase bonus" countdowns that pressure without a real window.
- **Accessibility:** price/value contrast passes 4.5:1 body / 3:1 large; price is not conveyed by color alone; tap targets ≥ 44 px; long localized prices fit; reduced motion respected; gamepad focus lands on Close/Cancel by default for destructive or expensive actions.
- **Restore/refresh:** on join or reconnect, re-check entitlements and reflect them; after purchase, update UI from the server result, not an optimistic unlock that may be rejected.
- **Error states:** payment cancelled, pending, failed, already owned, purchases disabled, product unavailable — each has honest copy and a clear next step.

## 8. Telemetry, experiments, and privacy

- Track the purchase funnel with server-authoritative events: offer viewed → prompt opened → prompt finished → receipt received → granted → failed. Never treat a client click as a purchase.
- Track economy sources/sinks, duplicate conversions, odds/pity triggers, and refunds so pricing and odds can be tuned with evidence, not guessing.
- If you run price or offer experiments, change one variable at a time, define exposure, guardrails (spend, complaints, refunds, retention), and a stop rule. Do not experiment with manipulative urgency or dark patterns on any audience.
- Privacy: collect the minimum; never log payment details, receipt IDs, or personal data in public logs; review current privacy/consent requirements before exporting analytics. Mark unrun analyses UNTESTED.
- Never invent revenue, conversion, or odds results; measure them.

## 9. Test matrix

| Case | Expected | Proof tier |
|---|---|---|
| Product purchase happy path | prompt → receipt → idempotent grant persisted → `PurchaseGranted` once | Studio test product + API access |
| Receipt replay | same `PurchaseId` returns granted; no second grant | Studio |
| Persistence failure during grant | no partial grant; return `NotProcessedYet`; retry grants once | Fault injection / code review + Studio |
| Client sends fake purchase/entitlement | ignored; no grant, no UI unlock | Studio two-client |
| Pass ownership check on join/rejoin | entitlement correct; revoked pass handled per policy | Studio + two accounts |
| Product metadata/price drift | stale price rejected/refreshed; catalog validated | Static + Studio |
| Purchases disabled (`PlayerCanMakePurchases == false`) | store honest, no dead-end prompt | Studio/device where testable |
| Paid random item odds vs config | disclosed numbers exactly match server table | Static audit + scripted check |
| Pity/guarantee and duplicate conversion | trigger exactly on declared roll; conversion correct; disclosure matches | Scripted check + Studio |
| Policy flag restrictions | server honors returned flags; restricted offer hidden/blocked | Studio/region test as available |
| Refund/chargeback handling | entitlement/currency rollback safe; no negative balance | Design review + Studio where testable |
| UI truth & dark patterns | offers match actual contents; no fake timers/pressure; confirm step clear | Screenshot/UX audit |
| Localization/accessibility of store | long prices fit; focus safe; contrast passes | Device/screenshot audit |
| Mobile/console/desktop purchase UI | prompt works, focus returns, errors clear | Device test (UNTESTED until run) |

Any row not actually executed stays UNTESTED in the handoff.

## 10. Anti-patterns

- Granting on a client "purchase succeeded" event or `PromptGamePassPurchaseFinished` without a server ownership check.
- Returning `PurchaseGranted` before the grant is persisted; or granting twice on receipt retry.
- Hand-copied odds that differ from the server drop table.
- Hiding odd/pity rules in a footer, or a "guaranteed rare" that the table does not guarantee.
- Fake discounts, invented original prices, resetting "limited" timers, or pre-selected expensive bundles.
- Pay-to-win power sold as cosmetic, or a free path tuned into misery to sell convenience.
- Permanent passes whose perks vanish silently after an update.
- Bundles whose itemized normal prices sum to less than the bundle price.
- Refund/chargeback handling that drives balances negative or deletes unrelated earned items.
- Logging receipt IDs or personal data into public logs.
- Citing an invented Robux percentage, price floor, or policy rule instead of verifying the current official source.

## 11. Checklist

- [ ] Every offer has a completed contract row: contents, price, limits, power boundary, delivery, disclosure, policy owner.
- [ ] Paid, earned, and random offers are separated and the power boundary is written down.
- [ ] Paid random items disclose odds, pity, and duplicate rules generated from the server table.
- [ ] Current policy flags are checked server-side with `PolicyService:GetPolicyInfoForPlayerAsync`; restrictions are honored.
- [ ] Products grant only from the server receipt flow; receipt IDs are idempotent and persisted before `PurchaseGranted`.
- [ ] Passes are checked server-side; prompt results trigger re-checks, not trusted grants.
- [ ] Prices and metadata are validated against the live product catalog; the client never sends price or amount.
- [ ] The store shows exact contents, real reference prices, honest limits, and no dark patterns.
- [ ] Refund, failed-grant, revoked-entitlement, and purchases-disabled paths are defined and tested.
- [ ] Store UX passes contrast, focus, touch-target, long-text, and reduced-motion checks.
- [ ] All policy claims are verified against current official documentation and marked as such; unrun tests are UNTESTED.

A store is finished when a player can predict exactly what they get before paying, receives it exactly once, and never sees a timer or discount that is not real.
