# 31 — Systems, data, and server authority

Art gets players in the door; systems decide whether they stay and whether the game survives contact with players. Roblox clients are untrusted. Anything that grants value — items, currency, pets, quest progress, artifact ownership, purchases, cooldowns — must be owned, validated, and persisted on the server.

This reference covers the ownership boundary, module layout, profile schema and migrations, remote contracts, transactions and idempotency, saving and session locks, inventory/currency/quest/artifact wiring, purchase receipts, and the tests that catch duplication and data loss before players do.

## 1. Ownership boundary

| State | Owner | Client sees | Client may send |
|---|---|---|---|
| Combat validity / hit result | Server (`HitValidator`, combat service) | Presentation + reason/result | Intent (target/facing/sequence) |
| Health, cooldowns, status | Server | Snapshot/updates | Action requests |
| Inventory, equipment, currency | Server | Read-only snapshot/delta | Equip/use/sell/move intent |
| Pets owned / equipped / visible cap | Server owns ownership; client renders followers | Owned list + equipped set | Equip/unequip/rename intent |
| Quests / objectives progress | Server | Progress snapshot | Accept/turn-in/abandon intent |
| Artifacts / collections | Server | Owned list, new-item event | Equip/display/inspect request |
| Drop rolls / pity counters | Server | Result + disclosed table info | Roll request (if allowed by cost) |
| Purchases / receipts | Server | Product UI + result | Prompt only; receipt decision is server-side |
| Settings / camera / UI prefs | Client (or profile if cross-device) | Local | Optional save intent |

If a remote can change any value in the server-owned rows, it is an exploit path. Validate the caller, payload types, state preconditions, cooldowns, and rate limits before mutation.

## 2. Module layout

A sane starting layout (adapt names, keep boundaries):

```text
ReplicatedStorage/
└── ApexShared/
    ├── Config/            items, pets, artifacts, quests, drop tables, shop prices
    ├── Net/               remote definitions and payload schemas
    └── Types/             shared result/reason codes and read-model shapes
ServerScriptService/
└── ApexServer/
    ├── Bootstrap.server.lua
    ├── PlayerService.lua      join/leave, load gate, session lifecycle
    ├── ProfileService.lua     schema, migrations, save/load, locking
    ├── InventoryService.lua   inventory, equipment, unique ownership
    ├── EconomyService.lua     currency, shop, rewards, idempotent grants
    ├── QuestService.lua       quest state machine and progress events
    ├── PetService.lua         ownership, equip, visible caps
    ├── ArtifactService.lua    grant, collection, display, duplicates
    ├── CombatService.lua      HitValidator + authoritative attack state
    └── PurchaseService.lua    MarketplaceService receipt handling
StarterPlayer/StarterPlayerScripts/
└── ApexClient/
    ├── InputController.lua
    ├── ProfileController.lua
    ├── UIController.lua       menus, shop, inventory, collection
    ├── HudController.lua      combat HUD
    └── Presentation/          animation, VFX, audio, camera layers
```

Rules:

- Shared config is data-only and read-only at runtime; never store functions or secrets there.
- Services require each other explicitly; avoid cycles and hidden singletons that capture `LocalPlayer`.
- One update loop per module that needs one. Cache `GetService` at module top. No `wait()`, `delay()`, or `spawn()`; use `task.wait`, `task.delay`, `task.spawn`.
- No `Instance.new` in per-hit, per-frame, or per-remote hot paths; preallocate pools/UI.

## 3. Profile schema and migrations

Store a plain table with an explicit version and defaults. Example:

```lua
local PROFILE_VERSION = 3

local DEFAULTS = {
    schemaVersion = PROFILE_VERSION,
    currencies = { coins = 0, shards = 0 },
    inventory = {},              -- { { id = "iron_sword", qty = 1, uid = "..." } }
    equipment = {},              -- slot -> unique record id
    pets = { owned = {}, equipped = {} },
    quests = { active = {}, completed = {} },
    artifacts = { owned = {}, displayed = {}, seenReveal = {} },
    stats = { kills = 0, playSeconds = 0 },
}
```

- **Defaults are deep-copied** per player; never hand out a shared table reference.
- **Validate on load:** wrong types fall back to defaults, numbers clamp to configured bounds, unknown item/pet/artifact IDs are quarantined or dropped with a log. Never let a corrupt save crash join.
- **Migrate deterministically:** `migrate(profile)` runs version-to-version pure functions, updates `schemaVersion`, and is safe to re-run after failure. Keep migrations in code, test them with old fixture tables.
- **Bound everything:** inventory slots, stack sizes, pet counts, artifact counts, string lengths (names), transaction logs. Cap nested table depth and reject unknown keys from clients.

## 4. Remote contracts

Every remote gets a row:

| Name | Direction | Payload | Server validation | Limit | Rejection reasons |
|---|---|---|---|---|---|
| `EquipItem` | C→S `RemoteEvent` | `{ slot, uid, seq }` | owns `uid`, item fits slot, not in combat/dead, seq fresh | 8/s | `invalid_payload`, `not_owned`, `in_combat`, `rate_limited` |
| `ClaimQuest` | C→S `RemoteEvent` | `{ questId, seq }` | active + ready, reward not claimed, inventory space | 4/s | `not_ready`, `already_claimed`, `inventory_full` |
| `RollEgg` | C→S `RemoteEvent` | `{ eggId, count, seq }` | currency/cost, count bounds, server `LootRoller` | 2/s | `insufficient_funds`, `invalid_count`, `rate_limited` |

- **One result shape:** `{ ok = boolean, reason = string?, data = table? }`. Clients branch on reason codes; never silently swallow bad requests.
- **Validate first, mutate second, emit one update third.** A rejected call must not consume cooldown, currency, or an item.
- **Use server-issued sequence/token per player** for value-granting actions (rewards, rolls, purchases, trades) so a duplicated or delayed packet cannot apply twice. Record `lastSeq` or a short recent-ID set in session memory.
- **Rate-limit per action and per player** (token bucket or timestamp gate). Add global caps for expensive operations. Limits are TUNE unless tied to a verified platform rule.
- **Do not trust client-provided numeric deltas or config IDs.** Client sends an ID; server looks up price, cooldown, reward, and item definition.

## 5. Transactions and idempotency

Pattern for any value-bearing action:

1. Validate caller, payload types, finite/in-range numbers, state preconditions, rate limit, and idempotency key.
2. Re-check authoritative state (price, stock, cooldown, inventory space, quest readiness).
3. Apply the mutation in one synchronous function (deduct, add, update unique ID, mark reward ID claimed).
4. Update idempotency record/sequence so a replay returns the original result, not a second grant.
5. Emit one client update/reveal event; persist the changed profile asynchronously/debounced.

For trades or shared unique artifacts, use a single owner record and an atomic exchange (both sides locked, old owner cleared, new owner set, persisted). Never let two servers or two concurrent requests own the same unique artifact. Idempotency keys should come from server-allocated action/reward IDs when the server initiates the grant; for retried client requests, use a bounded nonce/sequence window.

## 6. Saving, lifecycle, and session locks

Roblox's DataStore APIs (`DataStoreService`, `GetDataStore`, `GetAsync`, `UpdateAsync`, `RemoveAsync`) are network calls with quotas and failure modes. Verify current limits and Studio/API-access behavior in the official Creator Hub before promising numbers; the limits are platform facts and must not be invented.

- **Load gate:** mark the player as loading; block value-bearing remotes until the profile is ready. On load failure, retry with backoff; if still failing, choose and document a policy (safe temporary profile? block join with a clear message?) rather than overwriting an unknown profile with defaults.
- **Atomic updates:** use `UpdateAsync` for read-modify-write when another writer could touch the same key (cross-server changes, session handoff). Avoid `SetAsync` for player profiles where a stale writer could overwrite newer data. Use separate keys for large/independent data only when you can keep them consistent.
- **Autosave:** debounce writes on meaningful changes and/or on a periodic timer; do not save on every coin pickup. Always save on `PlayerRemoving` and register a `BindToClose` flush for server shutdown with a bounded timeout and parallel tasks. A `BindToClose` handler should return only after flushes settle or the timeout is reached.
- **Session lock / fencing:** if the same user can have two sessions, acquire a lease (for example via `MemoryStoreService` hash map or a profile field with expiry/token) before load completes; fail or wait for the second session. Release on leave. Use a monotonic version/token on save so a stale server cannot overwrite a newer profile.
- **Corruption and rollback:** keep the last known-good schema, log migration/validation failures, and avoid destructive automatic resets. If using version history (`GetVersionAsync` on older APIs or your own backup key), make recovery an explicit audited action, not a silent overwrite.

## 7. Feature contracts

- **Inventory/equipment:** config definitions carry `id`, category, max stack, rarity, slot compatibility, tradeability, unique flag. Stacks merge only where allowed; unique items carry a unique instance ID. Equip validates ownership and slot; the client renders from the authoritative equipped state.
- **Economy and drops:** all price/currency changes happen server-side. Validate drop tables at startup (positive finite weights, known IDs, min/max integer quantities, non-empty table). Use an injectable RNG and `patterns/LootRoller.luau` for weighted rolls and pity. Publish odds UI from the same config the server uses.
- **Pets:** server owns owned/equipped lists and visible cap; clients spawn local followers from the equipped list. Equip/unequip requests validate ownership and slot cap. Never trust client pet IDs or counts. Despawn/cleanup followers on character removal.
- **Quests:** define states (locked/available/offered/active/ready/completed/failed) and event-driven progress from authoritative actions. Progress updates must be idempotent: late/duplicate kill or item events cannot double-count or advance the wrong step. Persist per quest/step. Reward grant uses the same idempotent transaction path.
- **Artifacts:** server creates a unique artifact record on grant and marks it owned before notifying the client to play the reveal. Rejoin sees it owned. Duplicate conversion is server-side. Display/equip changes are validated like equipment.
- **Leaderboards/stats:** server-authoritative stats, bounded updates, no client-supplied scores. Respect platform rules for player data and display.

## 8. Purchases and receipts

If the game sells Robux products or passes:

- Grant products only from the server-side receipt flow (`MarketplaceService.ProcessReceipt`) and record processed receipt IDs idempotently so replay/retry cannot double-grant. Return `Enum.ProductPurchaseDecision.PurchaseGranted` only after the grant is persisted.
- Check pass ownership server-side with `MarketplaceService.UserOwnsGamePassAsync` (or the current official API) before granting perks; never grant from a client signal.
- Never process a purchase twice after a failure; if persistence fails, return `NotProcessedYet` so Roblox can retry, and make the grant path safe to retry.
- Verify current Roblox monetization, disclosure, and audience policies with `apex-platform-auditor` before shipping paid chance mechanics, bundles, or subscriptions. Do not treat a policy guess as law.

## 9. Observability and tuning

- Log rejection reason counts (not full payloads or personal data) to spot exploit attempts and broken UI flows.
- Track funnel metrics you are allowed to collect: join load failures, save retries, action rejections, drop/pity counters, purchase receipt outcomes, quest completion, inventory-full rate. Review privacy/consent requirements before collecting or exporting any player data.
- Expose tunables in config (reward rates, caps, rate limits, pity thresholds) and name one knob per system so changes are testable.
- Never invent analytics numbers. Mark any metric plan that was not run as UNTESTED.

## 10. Worked example — one coin pickup, end to end

Scenario (TUNE): a player at 240 coins and 8/12 inventory slots walks over a 15-coin pickup. The authoritative flow is:

1. **Intent only.** The client sends `{ pickupId, seq = 41 }`; it never sends the 15-coin amount.
2. **Validate before mutate.** Handler: derive caller from `OnServerEvent`; reject if profile not loaded; consume one token from the `pickup` bucket (capacity 12, refill 6/s); require `seq` newer than the last accepted value; look up `pickupId` as an unconsumed server pickup; confirm profile state. Any failure returns `{ ok = false, reason = "rate_limited" | "already_claimed" | "not_ready" }` and changes nothing.
3. **One synchronous mutation.** Mark the pickup consumed, set coins `240 -> 255`, append a ledger row `{ id = "pickup_41", delta = 15 }`, and cache the result `{ ok = true, data = { coins = 255 } }` under the request identity.
4. **Replay safety.** A retried packet with the same `(seq, pickupId)` returns the cached result; coins stay 255. An older `seq` is rejected without consuming tokens beyond the rate check.
5. **Persist.** Mark the profile dirty and coalesce saves over a 30–60 s debounce (TUNE), force a flush on `PlayerRemoving`, and do not acknowledge a value-granting reward before the persisted snapshot if the reward is one-time.

Sizing arithmetic (TUNE):

| Bound | Value | Arithmetic |
|---|---|---|
| Bucket burst / sustained | capacity 12, refill 6/s | 2 s of idle refills a full burst; legitimate pickup rate is far below 6/s |
| Bucket memory | `maxKeys = 4096` | 4096 keys × ~120 bytes ≈ 0.5 MB, fixed cap under forged-key floods |
| Replay window | 64 recent `seq`/request pairs per player | Bounded per session; prune oldest, reject anything older |
| Save size | 12 slots × ~40 bytes + 64 quest flags | Under ~2 KB; debounce removes per-pickup writes while bounding loss |

## 11. Test matrix

| Layer | Test | Proof tier |
|---|---|---|
| Payload validation | wrong types, `nil`, `NaN`, infinities, negative/huge numbers, unknown IDs, oversized strings | Static review + Studio remote tests |
| Authority | client tries to set currency/damage/price/reward; server state unchanged, rejection reason returned | Studio with 2 clients |
| Idempotency | duplicate claim/roll/equip/purchase packets produce one result | Studio |
| Lifecycle | join, load failure, rejoin, disconnect mid-action, shutdown flush, two-session conflict | Studio with API access |
| Inventory/pets/quests | full inventory, cap limits, unique artifact transfer, late/duplicate quest events | Studio + static |
| Performance | no `Instance.new` in hot paths, one update loop, no leaked connections/memory over 10-minute soak | Studio + device profiling |
| Purchases | receipt replay, persistence failure/retry, pass ownership check | Studio with test products + policy review |

Static verification can prove structure, API names, and absence of banned patterns in source. It cannot prove runtime race freedom, DataStore behavior, or exploit resistance. List every unexecuted row in the handoff as UNTESTED.

## 12. Anti-patterns

- Client sends `{ coins = 999999 }` or `{ damage = 500 }`.
- `SetAsync` on leave without waiting for load; overwriting a newer profile from a second server.
- Reward granted before persistence, then persisted again on retry.
- Full inventory dropping a quest reward silently or duplicating it when space opens.
- Trusting `Tool` parent/equipment names from the client to decide attacks or ownership.
- A `while true do task.wait() end` poll loop per player for quests/inventory/economy.
- Sending hidden drop-table seeds or RNG internals to clients when prediction enables replay.
- Inventing DataStore limits, Robux policy, or analytics results.
