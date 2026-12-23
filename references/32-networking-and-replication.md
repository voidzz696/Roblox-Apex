# 32 — Networking, replication, and anti-exploit

Most "Roblox jank" is a networking contract problem: the client guesses something the server never agreed to, a remote trusts a number it should have looked up, or a cosmetic flood eats the bandwidth that combat updates needed. A shippable game defines who owns every piece of state, which transport carries each message, what the server validates before mutating anything, and what happens when packets are late, duplicated, lost, or forged.

This reference is the deep pass behind `31-systems-and-data.md` (which owns persistence, schema, and receipts) and `11-combat-systems.md` (which owns hit validation and combat state). Read all three before building a networked feature.

## 1. The network contract

Every mutable value gets one owner. Write it down before writing a remote.

| State | Owner | Client may | Replicated how | Never |
|---|---|---|---|---|
| Health, damage, death | server | predict presentation only | `Humanoid.Health` replication / combat updates | client-sent damage or hit lists |
| Cooldowns, ammo, stamina | server | gate local input for UX | compact state event or derived timers | client-set cooldown end times as truth |
| Currency, inventory, quests, artifacts, pets | server | request an action by ID | read-model snapshot + deltas | client-sent totals, prices, rewards, roll results |
| Position / velocity | client-owned character, server-validated | move, jump, use tools | physics replication | server trusting arbitrary teleports |
| Aim, camera, movement intent | client | full control | sent to server as intent | server treating intent as a hit |
| Cosmetic VFX, trails, footstep sounds | client (or server cue) | spawn local presentation | `UnreliableRemoteEvent` / local | server spawning one part per hit |
| UI selection, settings, camera prefs | client (optionally profile) | change locally | local only / save intent | server requiring UI state to function |
| World events, doors, timers, pickups | server | request interaction | `RemoteEvent` + replicated state | client opening doors or granting pickups locally |

Rules:

- **The client sends intent, IDs, and small numbers the server checks.** It never sends "set coins to 50,000", "deal 900 damage", "I won the roll", or "grant artifact X".
- **One writer per value.** If two systems write currency or combat state, merge ownership before adding remotes. Ambiguous ownership is how dupes and double-hits happen.
- **Prediction is presentation, not authority.** The client may play a swing, a footstep, a muzzle flash, or a UI coin animation immediately. The authoritative value changes only when the server says so; if the server rejects, the presentation rolls back cleanly.
- **Replication is not a message bus.** Attributes and `Value` objects are convenient for low-frequency state that many scripts read. Do not pulse them every frame or use them as an event log.

## 2. Choosing the transport

| Transport | Use for | Avoid for | Notes |
|---|---|---|---|
| `RemoteEvent` | reliable client→server intent; server→client state/result/broadcast | per-frame streams; cosmetic detail that can be batched | Ordering is guaranteed per sender; still validate payloads, caller, rate, and duplicates |
| `UnreliableRemoteEvent` | high-frequency, loss-tolerant presentation (casings, muzzle smoke, footsteps, minor hit sparks) | damage, currency, rewards, state transitions, purchases, prompts | Dropped or reordered packets are acceptable; the game must look right if one never arrives |
| `RemoteFunction` | rare request/response where a yield is natural and the caller is the client | server→client calls; gameplay hot paths | A server→client `InvokeClient` can hang if the client errors or disconnects. Prefer `RemoteEvent` + server timeout for server-initiated asks |
| Attributes / `Value` objects | low-frequency replicated state read by many local systems | event delivery, queues, per-hit triggers | Respect replication cost and avoid write storms |
| Server-owned instance replication | world state, doors, pickups, NPCs, pet display models | per-player private data or UI-only state | Stream and anchor deliberately (see §7) |

Hard rules:

- **Client→server `RemoteFunction` must be treated as hostile input.** It can be invoked at any time with any arguments or none. Validate arity, types, and bounds; never let a yield inside the handler leave state half-mutated.
- **Server→client `RemoteFunction` is banned for gameplay.** A slow, backgrounded, or malicious client can stall the server script indefinitely; a corrupted client can return anything. Use a `RemoteEvent` with a correlation ID and a server-side timer, or do not ask the client at all.
- **One remote per intent family, not per button or per attack animation.** Example: `Combat/Action` with an action ID beats 60 named remotes and makes rate limiting, logging, and schema validation tractable.
- **Never send an `Instance` reference when an ID works.** An ID is smaller, easier to validate, and does not expose server-only hierarchy or rely on replication timing. If a client must reference a character or part, the server resolves it from its own state.
- **Unreliable events must be cosmetic-only and self-healing.** No counters, no "I hit you", no "I opened the door", no purchase or reward flow.

## 3. Payload discipline

Every remote payload is a versioned, bounded schema. Keep it small and boring.

| Field type | Good | Bad | Rule |
|---|---|---|---|
| IDs | short string enum or integer ID looked up server-side | full config table, item stats, price | Server looks up price, damage, cooldown, reward from config; client sends the ID only |
| Numbers | finite integers or quantized values in a declared range | `NaN`, `inf`, huge floats, unused precision | Clamp or reject; state min/max in the remote table |
| Strings | enum action names or bounded display text | unbounded text, JSON blobs, serialized objects | Cap length (for example 32–64 chars for IDs, 120–200 for user text) and validate characters where relevant |
| Booleans / flags | explicit small set | bitfields nobody can read | Keep readable; reject unknown keys |
| Tables | flat arrays of primitives, small fixed shape | nested graphs, mixed keys, mixed types, functions | Reject unknown keys, cap depth and length, validate every element |
| Instances | almost never | passing server objects to clients | Resolve IDs server-side |

- **Request shape:** send the minimum: `{ action = "equip", itemId = "...", seq = 12 }`. The server fills in everything else.
- **Result shape:** `{ ok = boolean, reason = string?, data = table? }` or a dedicated compact update. Branch on reason codes; never silently swallow failures.
- **Sequence numbers:** for value-granting or order-sensitive actions, keep a per-player, per-action monotonic sequence (`lastSeq` plus a small recent-ID window for retries). A duplicated or delayed old packet must be rejected or return the cached original result, never apply twice.
- **Request IDs for retries:** a bounded recent-ID cache lets a retried claim return the original result. Server-initiated grants mint their own reward ID.
- **Quantize continuous values.** Positions and directions sent frequently can be rounded or compressed; send integers/booleans instead of full tables. Remember that the client's copy of a position is only a hint; the server owns hit validation.
- **Version the schema.** Ship a `protocolVersion` or deploy config and client together; reject mismatched payload shapes with `bad_version` rather than throwing mid-handler.

## 4. The validation pipeline

Run these steps in this order on every client→server remote. Do not reorder "mutate" ahead of any check.

1. **Caller identity:** derive the player from `OnServerEvent`'s first argument; never accept a `player` field in the payload. Use `player.Character` and server-side lookups for anything else.
2. **Load gate:** reject value-bearing requests while the player's profile is not loaded or the session is not initialized. Return `not_ready`.
3. **Shape:** check table type, arity, required keys, no unknown keys, types, finite numbers, string lengths, enum membership.
4. **Bounds:** clamp or reject numeric values against declared min/max; reject `NaN`, `inf`, negatives where disallowed, fractional counts, oversized arrays/strings.
5. **Rate limit:** per-player and per-action token bucket (`patterns/RateLimiter.luau` or equivalent); expensive global operations also get a server-wide cap.
6. **Idempotency / sequence:** reject stale or duplicate request IDs, or return the cached original result.
7. **Authoritative preconditions:** re-read server state: ownership, cooldown, distance, inventory space, currency, quest readiness, combat state. Never trust the client's copy.
8. **Mutate once:** one synchronous function applies the whole transition or none of it.
9. **Record idempotency:** store the request ID/sequence result and update the profile.
10. **Emit one update:** one result plus at most one batched state delta. Persist asynchronously/debounced per `31-systems-and-data.md`.

Additional rules:

- **A rejected request changes nothing:** no currency, cooldown, stamina, inventory slot, quest step, or reward log entry may be consumed. Do not increment the cooldown before validation passes.
- **Handlers must not throw on bad input.** Wrap parsing in explicit checks; a malformed payload returns `invalid_payload`, not a script error that spams logs. Log reason counts (not raw payloads or personal data).
- **Yielding inside a handler is a race risk.** If you must yield (for example a purchase prompt or a data call), mark the player/action busy, re-validate relevant state after the yield, and make the operation idempotent. Prefer resolving state before the yield and applying synchronously after.
- **Re-check after any yield.** Two requests can interleave; the second must see the first's committed state.

## 5. Rate limiting

Rate limits are a tax on abuse, not a substitute for validation. Per-player buckets stop spam; they do not stop a valid-but-cheating action, which must fail authority checks anyway.

| Action class | Example limit (TUNE) | Cost | On limit |
|---|---|---|---|
| High-frequency intent (movement/aim hints) | 20–30/s | 1 | drop updates, do not disconnect on the first burst |
| Combat action request | ≤ 10/s per player (`11-combat-systems.md`) | 1 | reject `rate_limited`, no cooldown change |
| Inventory / equipment | 6–8/s | 1 | reject, keep previous state |
| Quest claim / reward | 2–4/s | 2–3 | reject, idempotent retry safe |
| Roll / hatch / loot | 1–2/s | 3–5 | reject before any currency charge |
| Store prompt request | 1/s | 1 | ignore rapid repeats; prompts are client-initiated and server-rate-limited |
| Expensive global operations (market scan, world event) | server-wide bucket + per-player bucket | high | reject `busy` with retry hint |

- Use a **token bucket per player + action**, with a burst capacity that matches legitimate play and a refill rate that matches design intent. `patterns/RateLimiter.luau` injects the clock and stays dependency-free so you can test boundaries deterministically.
- **Charge differently by cost.** A single-equip request costs 1; a ten-roll costs 10. Do not let a bulk action bypass the per-action limit.
- **Global caps matter.** One player cannot be allowed to trigger a server-wide effect or a `MessagingService`/`MemoryStoreService` call storm. Add per-server buckets for those operations.
- **Cap keys in memory.** Evict oldest-seen keys at a hard cap so a flood of forged keys cannot grow memory without bound.
- **Log aggregates, not payloads.** Track rejections per reason and per remote; alert on spikes. Do not log full user input or personal data.
- **Limits are TUNE unless a platform rule says otherwise.** Write the starting value in the remote table and tune from measurements.

## 6. Prediction, reconciliation, and time

Separate three different clocks and three different truths.

- **Server-authoritative truth:** health, damage, currency, inventory, cooldowns, quests, rewards, world gates. The client displays it; it does not decide it.
- **Client-side prediction (presentation):** swing animation, movement, camera, local hit spark, recoil, footstep, UI optimistic state. It may appear instantly; if the server rejects, it must roll back without leaving ghost VFX, stuck input, or double feedback.
- **Reconciliation:** when the server's result arrives, compare it to the local prediction. For movement/aim, correct smoothly over a short blend rather than snapping (see `27-camera-and-cinematography.md` and `11-combat-systems.md`). For state (inventory, cooldown), overwrite local optimistic state with the authoritative snapshot/delta. Never keep two competing values.

Time rules:

- **Shared clock:** `workspace:GetServerTimeNow()` is the server-synchronized clock for cooldowns, event windows, and timers that clients display. Do not compare a client `os.clock()` or `tick()` to server timestamps or trust client time for eligibility (see `18-platform-limits.md`).
- **Client display timers** are cosmetic countdowns driven by server-provided durations or end timestamps; the server re-checks the actual time on every value-bearing action.
- **Latency awareness:** sample `player:GetNetworkPing()` and `player.InputLatency` server-side for telemetry and optional lag-compensation budgets; treat the numbers as measurements, not permissions. Do not let a high reported ping bypass validation.
- **Input buffering** (combat, interaction) lives on the server as a short bounded queue keyed to the action and re-validated at execution; see `11-combat-systems.md` for combat-specific windows.
- **Hit rewind** is bounded, server-side, and only for declared combat windows; never rewind currency, rewards, or quests.

## 7. Replication, streaming, and ownership

- **Physics ownership:** let Roblox own player character physics by default. Do not set network ownership of characters to the server unless a mechanic specifically needs it, and never grant a client ownership of a part it could use to teleport itself or fling others.
- **Streaming:** turn on `Workspace.StreamingEnabled` for large or open worlds and set `StreamingTargetRadius`/`StreamingMinRadius` deliberately (`18-platform-limits.md` suggests 512–1024 target, 64–128 minimum as a starting TUNE range). Dense arenas can use smaller radii; do not copy an open-world radius into a 64×64 diorama.
- **Per-model streaming intent:** set `Model.ModelStreamingMode` deliberately:
  - `Atomic` for compact zones that must appear together (a tabletop cluster, a shop interior, a puzzle room).
  - `Persistent` for geometry or interactables the player must always have (spawn hub, persistent quest area, lobby) only when justified — persistent models cost memory everywhere.
  - `Nonatomic` for large regions whose parts can stream independently.
  - Never leave critical interactables at default streaming behavior by accident.
- **Streaming requests:** use `player:RequestStreamAroundAsync(position)` when a server-authorized teleport or cutscene needs the destination loaded before the client sees it. Treat it as a yield; validate the destination from server state and handle failure.
- **Client joins are not instant.** Spawn/teleport/respawn flows must wait for the character, the profile, and relevant streamed zones. Never reveal a reward or start a fight in a zone the client has not loaded.
- **Replication of effects:** send a small cue (`effectId`, position, normal, seed) and let each client play a pooled local effect (`07-tech-art` and `02-vfx`). Do not replicate particle emitters or one part per hit from the server.
- **Coalesce and batch.** If a player generates 12 pickups in a frame, send one summary update or a batched event, not 12 remotes. If 40 enemies update health bars, send the deltas that matter to each client, not the whole table.
- **Area-of-interest filtering:** the server decides which players receive an event. Do not `FireAllClients` for a fight happening in one arena; iterate only eligible players (and respect streaming/visibility where relevant).

## 8. High-frequency presentation

`UnreliableRemoteEvent` earns its keep only when lost packets are harmless.

- **Good uses:** shell casings, footsteps, muzzle smoke, cloth/flag flutter hints, minor impact sparks, camera-independent ambience triggers, hit-confirm sizzle that is duplicated by reliable state.
- **Bad uses:** damage results, kill credit, currency, rewards, inventory, quest progress, purchase signals, ability activation that changes state, prompts that open UI, or anything a player could miss and be confused by.
- **Rate and coalesce at the sender.** Do not send one unreliable event per particle or per physics tick. Batch per interval (for example 10–20 Hz for cosmetic bursts), cap recipients by distance and relevance, and drop local generation when the effect budget is exhausted.
- **Make every critical result reliable.** The reliable combat/state event carries damage and outcomes; the unreliable event is garnish. If the unreliable event is dropped, the player still sees health change, hit sound, and UI feedback.
- **Unreliable events must be idempotent or stateless.** A duplicate or reordered cosmetic packet should at worst replay a harmless effect, never double a counter or retrigger a reward.

## 9. Latency, lost packets, and failure behavior

Design the game so each failure has a defined, non-destructive outcome.

| Failure | Expected behavior | Test |
|---|---|---|
| Remote call dropped / delayed | client remains responsive; UI shows pending, then server result or timeout; no double-send without idempotency | Studio network emulation / slow network |
| Duplicate or replayed request | returns original result or `rate_limited`/`duplicate`; state unchanged after first apply | Replay same packet/request ID |
| Out-of-order requests | stale sequence rejected; authoritative state stays consistent | Send seq 5 then seq 3 |
| Malicious payload (wrong types, `NaN`, huge arrays, unknown keys) | `invalid_payload`; no throw, no state change, rate limiter still counts | Fuzz each remote |
| Spoofed caller / fake player field | handler ignores payload identity and uses the real caller | Two-client test |
| Client tries to mutate server-owned state locally | only client view changes temporarily; server state and other clients unaffected | Exploit test |
| Player disconnects mid-action | server finishes or rolls back atomically; no orphan locks; profile flushed | Disconnect at each yield point |
| Slow / backgrounded client | server never blocks waiting on it; server→client requests have timeouts or are not used | Throttle one client |
| Streaming cold join or teleport | destination loaded before gameplay/reward; no missing floor or prompt | Fresh join + teleport on slow network |
| Server shutdown during event | `BindToClose` flush completes within timeout; event config/reward state survives or rolls back cleanly | Studio shutdown test |
| Two-server race (trade, session, event claim) | one writer wins via session lock/atomic update; loser gets clear rejection | Two Studio servers |

## 10. Worked example — one equip request over a 150 ms RTT link

Scenario (TUNE): a player taps Equip on a sword while a fight is starting. Round-trip latency is 150 ms (about 75 ms each way), and the client already has the inventory snapshot.

1. **Client intent (t = 0 ms):** the client sends only `{ action = "equip", itemUid = "inv7", slot = 2, seq = 118 }` to the `Inventory/Action` remote. It shows a short pending state on that slot; it does not move the sword into the authoritative slot or grant stats locally.
2. **Server validation (t ≈ 75 ms):** the handler derives the player from `OnServerEvent`, rejects `not_ready` if the profile is not loaded, checks the flat payload schema, and spends one token from that player's `inventory` bucket (capacity 8, refill 6/s). A `seq` not newer than `lastSeq = 117` returns the cached result or `stale_sequence`. Preconditions re-read server state: the player owns `inv7`, slot 2 is valid, and no equip lock is active. Any rejection returns `{ ok = false, reason }` and changes nothing.
3. **One synchronous mutation:** swap the server-side slots, update derived stats, store the result under `seq = 118` in a bounded 32-entry replay window, replicate a compact delta (two slot rows, not the whole inventory) to that player, mark the profile dirty, and coalesce persistence on the 30–60 s debounce.
4. **Client reconciliation (t ≈ 150 ms):** on `{ ok = true, data = { slot = 2, itemUid = "inv7" } }` the client replaces its pending state with the authoritative delta. On `{ ok = false, reason = "not_owner" }`, it restores the last server snapshot and plays one reject cue; no ghost item remains.

Arithmetic (TUNE):

| Bound | Value | Arithmetic |
|---|---|---|
| Replay window | 32 recent `seq` results per player | 32 × ~48 bytes ≈ 1.5 KB per player, fixed |
| Equip burst / sustained | capacity 8, refill 6/s | 8 taps in a burst, then 6/s; legitimate equip rate is far lower |
| Reliable traffic | 2 messages per equip × ~48 bytes | at one equip per 1.5 s ≈ 64 B/s per player, negligible next to state updates |
| Cosmetic split | 15 Hz unreliable to 6 nearby players, ~24 bytes | 90 packets/s → ~2.2 KB/s outbound; coalesce bursts and drop under load |
| Cold join | profile + inventory snapshot + streamed zone | wait for all three before enabling the button; never let the first click race the snapshot |

The same shape applies to a purchase or reward claim: add a server-minted request ID, cache the result, and persist before acknowledging anything value-bearing.

## 11. Network budgets and instrumentation

Exact engine bandwidth limits, remote size limits, and rate constants should be verified in current Creator Hub documentation and measured on target devices rather than invented. Measure these from your own game:

| Metric | Why it matters | Starting discipline (TUNE) |
|---|---|---|
| Remote calls per player per second, by remote | spots spam and accidental per-frame sends | combat ≤ 10/s; UI/inventory low single digits; cosmetic bursts coalesced |
| Payload bytes per player per second | large tables and strings cost more than small ints | send IDs/numbers; profile before and after batching |
| Reliable vs unreliable split | reliable queue congestion delays gameplay results | cosmetic volume should not dominate reliable traffic |
| Server handler time per remote | one slow handler blocks the server | keep handlers short; no waits/yields in hot paths |
| Client receive handler time | parsing and spawning on the client causes hitches | no `Instance.new` per event; pool effects |
| Outbound events per gameplay minute (idle vs busy) | idle loops are a common leak | zero remote traffic while idle except heartbeat state you actually need |

Instrument:

- Count sends/rejects per remote and reason code; log aggregates on a timer, not per event.
- Watch for **idle traffic** — a `while true` loop that fires state every second when nothing changed is a bug.
- Profile with the Studio network stats and a real phone on a throttled connection; record the measurement and label it `MEASURED`, never a guessed cap.
- Keep a named tuning knob per system (rate limit, batch interval, AoI radius, rewind window) with a target range.

## 12. Anti-patterns

- Client sends `{ coins = 999999 }`, `{ damage = 500 }`, `{ price = 0 }`, or `{ won = true }`.
- A `RemoteFunction` invoked from server to client with no timeout; one slow client freezes a match.
- One remote per attack/button instead of an action family with validation and rate limiting.
- CPS-style sensor remotes: firing a reset/input event every frame.
- Rate limiter created per request or per player without a cap; unbounded key tables.
- Cooldowns deducted before validation, so rejected requests still cost the player.
- Trusting `player.Character` presence or `player:GetJoinData()` teleport data for rewards, currency, or ownership.
- `FireAllClients` for local fights, private rewards, or store results.
- Relying on unreliable delivery for anything a player would call "the game broke".
- Server spawning one `Part`/emitter per hit, per footstep, or per pickup.
- `SetAsync` overwriting a profile on a concurrent save, or granting a receipt before persistence.
- Hard-coded engine limits or platform numbers presented as LAW without checking `18-platform-limits.md` or the official docs.

## 13. Checklist

- [ ] Every mutable state has one named owner; the ownership table exists.
- [ ] Every remote has a row: transport, payload schema, validation steps, rate limit, idempotency rule, rejection reasons.
- [ ] Client→server payloads contain IDs and intent, never totals, prices, rewards, or roll outcomes.
- [ ] Server→client `RemoteFunction` is not used; unreliable events are cosmetic-only.
- [ ] Validation runs before mutation; rejected actions change nothing and return a reason code.
- [ ] Per-player and per-action token buckets exist with bounded key memory; expensive operations have global caps.
- [ ] Sequence/request-ID rules make retries safe and duplicates harmless.
- [ ] Prediction is presentation-only and reconciles to authoritative state without ghost effects or stuck input.
- [ ] Cooldowns and event windows use `workspace:GetServerTimeNow()`; client time is never trusted for eligibility.
- [ ] Streaming and per-model streaming modes are deliberate; teleport/spawn flows wait for loading.
- [ ] Remote traffic is batched, area-filtered, and idle-quiet; budgets are instrumented and measured on device.
- [ ] Failure matrix has Studio two-client, replay, fuzz, slow-network, disconnect, and shutdown rows, each marked run or UNTESTED.

If a networked feature cannot say who owns each value, which transport carries each message, and what happens when the client lies, it is not ready to build.
