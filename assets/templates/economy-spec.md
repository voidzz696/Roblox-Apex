# Economy Spec — [Game / Loop Name]

## Frame

| Field | Value |
|---|---|
| Target session length | |
| Target player / progression horizon | |
| Currencies and roles | |
| Core value loop | action -> faucet -> sink -> progression -> repeat |
| Paid boundary | earned vs Robux; policy check owner |

## Faucets and sinks

| Currency / resource | Source or sink | Amount / rate | Cap | Frequency | Tier |
|---|---|---|---|---|---|
| | faucet | | | | HEURISTIC / TUNE |
| | sink | | | | HEURISTIC / TUNE |

| Check | Value |
|---|---|
| Faucet total per session vs sink total | |
| Daily / weekly limits | |
| End-game excess sink | |
| Inflation / duplication risk | |

## Reward and drop tables

| Table / reward | Entries | Rarity | Weight or probability | Quantity | Duplicate rule | Pity / cap |
|---|---|---|---|---|---|---|
| | | | | | | |

- Roller owner: server-authoritative, startup validation, injectable RNG (`patterns/LootRoller.luau` or equivalent).
- Guarantee / pity contract: threshold, trigger, natural-reset rule, where pity progress is stored and shown.
- Disclosure: player-facing odds/pity text must be generated from or audited against the server table.
- Seeds and hidden tables are not sent to clients when knowing them enables prediction or replay.

## Time-to-earn arithmetic

| Unlock / milestone | Reward source | Expected rate | Expected time | Tier | Why it fits the session |
|---|---|---|---|---|---|
| First upgrade | | | | HEURISTIC | |
| First rare pet / item | | | | TUNE | |
| First artifact / set | | | | TUNE | |

## Shop and offers

| Offer | Price | Contents | Earned vs paid | Limits | Disclosure |
|---|---|---|---|---|---|
| | | | | | |

- Compare each price against expected session earnings and competing rewards.
- Bundles state original price, contents, duration, and limits truthfully; no fake scarcity or fake discounts.
- Power boundary: cosmetic / convenience / content / power; randomized paid outcomes require current-policy and regional disclosure review with `apex-platform-auditor`.

## Server and telemetry contract

| Requirement | Rule / owner |
|---|---|
| Authority | server computes prices, rewards, rolls, currency deltas, duplicate conversion |
| Idempotency | reward/receipt/trade replay cannot grant twice |
| Caps and validation | finite bounds, overflow handling, malformed payload rejection |
| Events to track | faucet totals, sink totals, held currency, time-to-first-purchase, drop counts by tier, pity triggers, duplicate rate, session length |
| Privacy / consent review | required before collecting or exporting player data |
| Tuning knobs | 1–2 named knobs + target range before changing prices |

## Player-facing UX

| Surface | Requirement |
|---|---|
| Drop odds / pity | reachable near roll action; text + icon, not color alone |
| Pity progress | visible when active |
| Shop offers / bundles | price, contents, limits, original price if discounted |
| Duplicate conversion | shown in reveal and collection detail |
| Reward ceremony | owned by artifact/pet ceremony spec; ordinary currency does not interrupt |

## Test and simulation matrix

| Case | Expected |
|---|---|
| Cap overflow, negative/NaN payload, unknown item ID | rejected, balances unchanged |
| Duplicate claim / receipt replay / trade replay | one grant only |
| Full inventory on reward/roll | queued or clear rejection; no loss/duplication |
| Pity triggers exactly on declared roll | forced entry, counter resets |
| Disclosure vs server table audit | exact match |
| Worst-case farming simulation | no unbounded currency printing |
| Paid product policy review (if any) | current policy verified and recorded |
| Economy simulation / telemetry review / playtest: run / UNTESTED | |
