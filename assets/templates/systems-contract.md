# Systems Contract — [System Name]

## Ownership

| Field | Value |
|---|---|
| System / owner service | |
| Shared config location | read-only data module, no functions or secrets |
| Read models exposed to clients | |
| Server-only state | |
| Other systems that write the same fields | must be none; merge owner if any |

| State | Owner | Client sees | Client may send |
|---|---|---|---|
| currency / inventory / equipment | server | read-only snapshot | intent request |
| quests / artifacts / pets | server | owned/progress snapshot | accept / equip / claim intent |
| drops / pity / prices | server | result + disclosed odds | validated roll request (if allowed) |
| purchases / receipts | server | product UI + result | prompt only |
| settings / camera prefs | client (or profile) | local | optional save intent |

## Profile schema and migration

```lua
local PROFILE_VERSION = 1

local DEFAULTS = {
    schemaVersion = PROFILE_VERSION,
    -- fields with explicit types and defaults
}
```

| Field | Type | Default | Bound / validation | Replicated to |
|---|---|---|---|---|
| | | | | |

- Deep-copy defaults per player; never share a table reference.
- Load validation: wrong types fall back, numbers clamp, unknown IDs quarantined or dropped with a log.
- Migrations: pure version-to-version functions; fixture tests for old versions.
- Caps: inventory slots, stack sizes, pet/artifact counts, string lengths, transaction log size.

## Remotes and API

| Name | Direction / type | Payload | Server validation | Rate limit | Rejection reasons |
|---|---|---|---|---|---|
| | C→S / S→C | | | | |

- Result shape: `{ ok = boolean, reason = string?, data = table? }`.
- Order: validate payload and preconditions -> check rate limit and sequence/idempotency -> mutate in one function -> emit one update.
- A rejected call never consumes currency, cooldown, inventory, or reward.
- Error copy is localized and non-blaming; logging records reason codes, not personal payloads.

## State transitions

| Action | Preconditions | Mutations | Emitted update | Failure rollback |
|---|---|---|---|---|
| | | | | |

Idempotency / replay rule:
Session sequence or reward-ID rule:
Unique-item / trade ownership rule:

## Save and session lifecycle

| Event | Behavior |
|---|---|
| `PlayerAdded` | loading gate; value-bearing remotes blocked until profile ready |
| Load failure | bounded retries; documented fallback policy; never overwrite unknown profile with defaults |
| Autosave | debounce on meaningful changes and/or periodic timer |
| `PlayerRemoving` | flush profile; release session lock |
| Shutdown (`BindToClose`) | bounded parallel flush; handler waits for settle or timeout |
| Two-session conflict | lease/fencing token; stale writer rejected |
| Corruption | last-known-good schema; audited recovery, no silent reset |

DataStore rules: use `UpdateAsync` for read-modify-write where another writer is possible; avoid `SetAsync` for profiles that a stale server could overwrite. Re-check current DataStore limits in the Creator Hub instead of hard-coding invented constants.

## Security and budget

| Rule | Value / owner |
|---|---|
| Client-trusted fields | none |
| Payload limits | |
| Per-player / global rate limits | TUNE |
| Hot-path allocation rule | no `Instance.new`, no per-call table growth in hot paths |
| Update loops / connections | one per module that needs one; cache joins on setup; cleanup on leave/destroy |
| `wait` / `delay` / `spawn` usage | none; use `task.wait`, `task.delay`, `task.spawn` |
| Pool / preallocation owners | |

## Test matrix

| Case | Input | Expected result | Proof tier |
|---|---|---|---|
| Happy path | | | |
| Wrong types / `nil` / `NaN` / huge numbers | | rejected, state unchanged | |
| Spoofed currency, price, reward, or item ID | | rejected, state unchanged | |
| Duplicate / replay request | | one mutation, same result returned | |
| Rejoin / load failure / shutdown flush | | no loss, no duplicate | |
| Two-session conflict | | stale writer fenced | |
| Full inventory / cap overflow | | clear rejection or queued reward | |
| Unique artifact trade or equip conflict | | single authoritative owner | |
| Receipt replay / persistence failure (if selling) | | grant once or retry-safe | |
| Soak / memory / connection cleanup | | no growth over 10-minute soak | |

- [ ] Static review complete (payload checks, API names, no hot-path allocation).
- [ ] Studio with API access: run / UNTESTED.
- [ ] Two-client authority test: run / UNTESTED.
- [ ] Device profiling: run / UNTESTED.
