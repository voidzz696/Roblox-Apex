# Case 25 — Co-op reward chest: networked inventory, quests, and anti-dupe

**Focus:** Server authority over remotes, payload validation and rate limiting, prediction/reconciliation, inventory and quest state machines, idempotent reward granting under latency and rejoin, streaming/physics ownership awareness, failure matrix, honest proof tiers.

## Prompt

```text
Use roblox-apex. We are adding a co-op reward chest and quest chain to a
phone-first 4-player action RPG that already has saving. When a boss dies,
each nearby player opens the chest and receives loot (some stackable potions,
some unique weapons with uids), and the quest "Clear the Foundry" advances
("Open reward chests" 2/2, "Defeat the Foundry Warden" 1/1, then turn in the
quest for coins). Players can also transfer one item to another party member.

Give us:
- The network contract: every remote and its payload, validation, rate limits,
  rejection codes, idempotency keys, and what the client may predict.
- The server-side flow for reward eligibility, chest open, item grant, quest
  advance, turn-in, and transfer, including rejoin, double-click, retry,
  latency, and disconnect mid-claim.
- How you would use RateLimiter.luau, Inventory.luau, QuestLog.luau, and
  LootRoller.luau together, including what each does NOT own.
- The anti-dupe analysis: every path a cheater or laggy client could try to
  duplicate an item, quest reward, or currency, with the guard for each.
- A network budget table and instrumentation plan, plus a failure matrix and
  test matrix with proof tiers.

Do not claim you ran Studio, a Luau interpreter, a phone, or a multiplayer
test. Label every number LAW / MEASURED / HEURISTIC / TUNE and list all
UNTESTED items.
```

## Must include

- **Authority and remotes:** ownership table; `RemoteEvent` (and justification for any `UnreliableRemoteEvent` or avoided `RemoteFunction`) with payload schema, bounds, rate limit table, rejection reason codes, and idempotency key per mutating call. Chest open, quest accept, quest turn-in, transfer, and inventory moves are separate intents; the client never sends item IDs for rewards, prices, currency amounts, progress values, or roll outcomes.
- **Validation pipeline:** ordered steps (shape/types/bounds -> loaded/ready -> rate limit -> server preconditions -> idempotency -> mutate once -> persist -> one update), with failure changing nothing. Rate limits are concrete (TUNE where unmeasured) and per player/action family; a rejected call does not consume a reward or item.
- **`RateLimiter` use:** capacity/refill/keying by trusted player identity, denied call does not spend tokens, bounded keys, retryAfter surfaced to client. `Inventory` use: definitions, stackable vs non-stackable uids, atomic add/remove/move, `requestId` replay returning cached result, `request_conflict` on mismatched op, `no_space`/`not_enough` leaving state unchanged. `QuestLog` use: event-driven `record`, active-only objective advance, `turnIn` single ready->completed/available transition, `repeatable` behavior, `firstCompletion`, prerequisites. `LootRoller` use: server-side roll with validated table, disclosed odds; Inventory owns slots, QuestLog owns quest state, RateLimiter owns request budgets — none of them owns persistence, remotes, or sessions.
- **Reward and quest flow:** server checks boss death/participation/range, computes chest reward idempotently per player+chest ID, rolls loot, grants with requestId, advances quest via server event, persists before ack; turn-in grants once even on double-click or reconnect; full inventory path is explicit (queued/mail/clear rejection, never silent loss or partial grant).
- **Transfer flow:** server validates ownership, non-stacked uid, recipient online/eligible, no self-transfer, atomic source removal + destination grant under one idempotent request, and state consistent if either inventory is full or the target leaves mid-transfer; trade/transfer cooldown or confirmation rule stated; duplication via simultaneous transfers in opposite directions addressed.
- **Prediction and reconciliation:** client predicts pickup/chest animation and optimistic UI only where safe; server result replaces it; sequence/ack scheme; stale updates ignored; `workspace:GetServerTimeNow()` for timing; behavior at 150 ms simulated latency and packet loss; no double-open from prediction.
- **Streaming and physics:** how chest/party state behaves with streaming (`ModelStreamingMode`, `RequestStreamAroundAsync` when needed) and why value-bearing objects are not client-owned physics.
- **Anti-dupe analysis:** a table of attack paths (double-click, replay requestId, two devices/session, drop/rejoin mid-grant, chest shared ID, transfer race, client-invented reward/item, quest event spam, negative/huge counts, unknown IDs) with the specific guard and expected observable.
- **Network budget and telemetry:** per-message size estimate or byte budget, calls/second caps, outbound bandwidth target (TUNE), and events for chest opened/denied/duplicate, grant success/failure, quest accepted/completed/abandoned, transfer result — server-authoritative, no PII, no raw payload logs.
- **Failure matrix and test matrix:** malformed/spoofed payloads, spam, replay, persistence failure, two-client authority, disconnect mid-grant, full inventory, latency/loss, streaming cold join, soak; each with expected observable, proof tier, and run/UNTESTED status.
- **Truth discipline:** every number tiered; static checks separated from Studio/two-client/network/device proof; explicit UNTESTED list and at least one named tuning knob per system (rate-limit budgets, chest radius, inventory capacity, etc.).

## Must avoid

- Client-decided rewards, loot rarity, quest progress, currency, item counts, or transfer targets; accepting a client "boss died" or "chest opened" without server state.
- Trusting `requestId` without op/type binding, unbounded request caches, or letting retries mint new items.
- Non-atomic grant paths that remove from one inventory before confirming destination in a transfer, or persist after acking the client.
- Using `RemoteFunction` on a yieldable/spammable hot path without bounded server execution; sending whole inventory snapshots on every change with no need.
- Relying on `Inventory`/`QuestLog`/`RateLimiter` for persistence, remotes, or server identity, or modifying their internals from outside.
- Claiming runtime/Studio/two-client/phone results that were not run, or asserting exact Roblox DataStore/remote rate limits from memory instead of current official docs.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Contract is scannable: remote table, flow order, and attack/guard table are immediately usable by an engineer |
| Palette | n/a for systems; consistent reason codes and result shapes across all messages |
| Lighting | n/a; clear separation of what is authoritative vs predicted |
| Material | Payloads are lean, typed, bounded, and quantized; no redundant data |
| Modeling | Module boundaries between limiter, inventory, quest, roller, and service are exact and non-overlapping |
| Animation | State transitions (chest opened, quest ready, turn-in, transfer) are explicit with single-mutation semantics |
| VFX | n/a; failure feedback is specific reason codes, not vague errors |
| Level flow | End-to-end happy path plus edge cases flow logically from input to persisted result |
| UI/2D | n/a; client-side ack/error handling described honestly |
| Performance | Network budget and instrumentation are concrete; limiter keeps memory bounded |
| Specificity | Tables, schemas, limits, requestId rules, and test rows are concrete enough to implement |
| Honesty | Static vs Studio vs network vs two-client proof tiers are separated; gaps listed as UNTESTED |

## Pass bar

Apex Score ≥ 85, zero hard fails, and a reviewer could implement the remotes, server flow, module wiring, anti-dupe guards, failure matrix, and test plan without inventing missing decisions or mistaking an untested claim for evidence.
