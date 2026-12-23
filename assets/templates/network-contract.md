# Network Contract — [Feature / System Name]

## Ownership and topology

| Field | Value |
|---|---|
| Feature / version | |
| Server owner module | |
| Client owner module | |
| Server-authoritative state | |
| Client-predicted presentation | |
| Transport choice per message | `RemoteEvent` / `UnreliableRemoteEvent` / `RemoteFunction` / attribute / none |

| Fact | Owner | Client sees | Client may send | Trust tier |
|---|---|---|---|---|
| health / position / cooldowns | server | replicated read model | intent only | server-truth |
| currency / inventory / quests | server | snapshot + deltas | request with requestId | server-truth |
| cosmetics / VFX / UI state | client | local | nothing value-bearing | presentation-only |
| physics props / vehicles | server (network ownership rules stated) | replicated | input | server-truth |

Rules:

- `RemoteFunction` is avoided on client-invoked paths that can yield or be spammed; use `RemoteEvent` with a result event or ack sequence unless the call is trusted, bounded, and rate-limited.
- `UnreliableRemoteEvent` is allowed only for cosmetic, loss-tolerant signals; never for currency, damage, inventory, quests, or purchases.
- No client message may set currency, price, reward, damage, cooldown, quest progress, or drop outcome.

## Message table

| Message | Direction / transport | Payload schema | Bounds / quantization | Rate limit | Rejection reasons | Idempotency key |
|---|---|---|---|---|---|---|
| | C→S | | | TUNE | | |
| | S→C | | | — | — | |

- Payload rules: arrays/tables of primitives only, no functions/userdata, finite numbers, enum strings from a known set, string length caps, max keys per table.
- Quantization: positions to the precision gameplay needs (for example 0.5–1 stud), angles/CFrames reduced, omit fields derivable on the receiver.
- Rejection shape: `{ ok = false, reason = "<code>", data = ...? }`; client maps codes to localized copy; logs keep codes only.
- Server never echoes raw client payloads or blames the player.

## Validation pipeline

| Step | Check | Failure result |
|---|---|---|
| 1 | type / shape / length / finite numbers / known IDs | `invalid_payload` |
| 2 | player and profile loaded and not leaving | `not_ready` |
| 3 | rate limit per player and per action family (`patterns/RateLimiter.luau`) | `rate_limited` + retryAfter |
| 4 | server-side state preconditions (alive, cooldown, range, ownership, phase) | specific reason code |
| 5 | idempotency / sequence / requestId replay | cached result, no second mutation |
| 6 | mutate once on server -> persist if value-bearing -> emit one update | on persistence failure: retry-safe, no partial grant |

## Prediction, reconciliation, and time

| Concern | Rule |
|---|---|
| Client prediction | presentation only; predicted state is replaced by server truth without snapping |
| Reconciliation | sequence numbers; stale server updates ignored; rollback cap / smoothing stated |
| Server clock | `workspace:GetServerTimeNow()` for eligibility windows, cooldowns, timers |
| Client clock | display only; never decides rewards or eligibility |
| Latency targets | happy path and 150 ms simulated latency; TUNE on target network |

## Streaming and physics

| Case | Rule |
|---|---|
| `ModelStreamingMode` per zone | `Atomic` / `Persistent` / `PersistentPerPlayer` / `Nonatomic` with reason |
| Client needing distant data | `Player:RequestStreamAroundAsync` for teleports/spectating; server still validates |
| Network ownership | server owns value-bearing or combat-relevant parts; client ownership only where physics feel requires it and checks exist |
| Unloaded / streamed-out target | server handles missing target with a reason code, never a hang |
| Cosmetic unreliable signals | dropped packets degrade cleanly; never affect state |

## Failure matrix

| Failure | Expected behavior | Observable | Proof tier |
|---|---|---|---|
| Malformed payload / wrong types | rejected, state unchanged | reason code, no log spam | Static + Studio |
| Spam / burst | rate limited with retryAfter; no mutation | limiter count stays bounded | Studio |
| Replay / duplicate requestId | cached result returned; one mutation | balances/progress unchanged | Studio |
| Client lies about position, cooldown, price, item | server rejects from authoritative state | reason code | Studio two-client |
| Persistence failure during grant | no partial grant; retry-safe | error metric | Fault injection |
| High latency / packet loss | prediction reconciles; no double-fire | sequence log | Network simulation |
| Server shutdown mid-operation | in-flight save flushed within timeout or retry-safe | bind-to-close log | Studio shutdown |

## Budget and instrumentation

| Metric | Target (TUNE unless LAW) | How measured |
|---|---|---|
| Outbound bandwidth per player, normal play | | |
| Outbound bandwidth per player, peak event | | |
| Remote calls per player per second (per family) | | |
| Largest payload bytes | | |
| Rejection rate per reason code | | |

## Test matrix

| Case | Setup | Expected observable | Proof tier | Status |
|---|---|---|---|---|
| Happy path | | | Studio | run / UNTESTED |
| Malformed / spoofed payload | | | Studio | run / UNTESTED |
| Rate limit burst | | | Studio | run / UNTESTED |
| Replay / idempotency | | | Studio | run / UNTESTED |
| Two-client authority | | | Studio two-client | run / UNTESTED |
| 150 ms latency / packet loss | | | Network simulation | run / UNTESTED |
| Streaming cold join | | | Studio / device | run / UNTESTED |
| 10-minute soak / leak | | | Studio profiling | run / UNTESTED |

- [ ] Static review complete (payload checks, rate limits, no client-trusted fields, API names grounded).
- [ ] Studio runs recorded / UNTESTED.
- [ ] Two-client and network simulation recorded / UNTESTED.
- [ ] Device bandwidth and memory measured / UNTESTED.
