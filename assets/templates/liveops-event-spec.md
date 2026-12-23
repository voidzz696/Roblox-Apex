# Live-Ops Event Spec — [Event Name]

## Event contract

| Field | Value |
|---|---|
| Event ID / display name | |
| Type | season / weekend modifier / limited drop / community challenge / sale / challenge / maintenance |
| Start (UTC epoch) | |
| End (UTC epoch) | |
| Claim grace window | none or duration after end; enforced server-side |
| Audience / eligibility | all / new players / region / pass owners / opt-in; policy check owner |
| Config version / schema | |
| Owners | design / config / comms / rollback |
| Kill switch | named flag/control that disables the event without a release |

- Eligibility uses `workspace:GetServerTimeNow()` on the server; local time is display only.
- Timers never reset on rejoin; the end time is the same for every player.
- Windows and grace rules are shown in the player's local time and with a UTC reference where relevant.

## Schedule and pacing

| Beat | UTC time | Player-facing message | Config field | Owner |
|---|---|---|---|---|
| Announce / start | | | | |
| Mid-event beat | | | | |
| Last-call reminder | | | | |
| End | | | | |
| Grace window closes (if any) | | | | |

- Modifier stacking order and caps (if multiple events overlap): stated explicitly.
- No risky migration or deploy shares the event start window.

## Rewards and claims

| Reward | Source / condition | Amount | Per-account cap | Expiry | Idempotency key | Duplicate/compensation rule |
|---|---|---|---|---|---|---|
| | | | | | | |

- Claims are server-validated, persisted, and idempotent; no cross-server message grants currency or items directly.
- Already-earned claims survive a kill switch or rollback; rollback never silently deletes granted rewards.
- Compensation grants are idempotent, audited, and bounded.

## Remote config, flags, and kill switches

| Field | Type | Default | Bounds / validation | Read by | Fallback |
|---|---|---|---|---|---|
| enabled | boolean | false | must be boolean | server | false |
| rewardMultiplier | number | 1 | finite, 1..max | server | 1 |
| scheduleOverride | table/nil | nil | start < end, UTC epochs | server | shipped schedule |

| Rule | Behavior |
|---|---|
| Fetch location | server only; client never fetches/trusts config for rewards, prices, or eligibility |
| Fetch failure | last known-good or shipped default; log; never half-apply |
| Schema version | config + code versioned; incompatible snapshot rejected |
| Kill switch | immediate; hides entry point and blocks new claims; in-flight idempotent claims stay consistent |
| Secrets | server-side only (`HttpService:GetSecret` or environment config); never shipped to clients |

## Cross-server coordination

| Need | Primitive | Message / key schema | Idempotency / dedupe | Failure behavior |
|---|---|---|---|---|
| Broadcast config/event change | `MessagingService:PublishAsync` / `SubscribeAsync` | `{ type, id, version, ts }` | dedupe by message ID/version; re-fetch validated config | keep last known-good |
| Shared queue (match/sign-up) | `MemoryStoreService` queue | bounded payload + id | dedupe by id; visibility timeout; ack rules | retry; expire stale |
| Global leaderboard / top-N | `MemoryStoreService` sorted map | server-computed score + id | rate-limit writes; bounded page size | display unavailable honestly |
| Shared counters / buckets | `MemoryStoreService` hash map / distributed counter | bounded keys | atomic update where available | fail closed |
| Durable progress / claims | `DataStoreService` with `UpdateAsync` | profile/claim schema | same rules as `31-systems-and-data.md` | retry-safe |

- `MemoryStoreService` is transient: never the only copy of purchases, quests, or permanent items.
- Handlers assume at-least-once delivery; duplicates must not double-apply.

## Telemetry and KPIs

| Event (`domain.action`) | When | Required fields (no PII) | Answers |
|---|---|---|---|
| `event.started` | server accepts active config | event ID, config version, server time | is the event live everywhere? |
| `event.claimed` | claim persisted | event ID, reward ID, result | are claims healthy? |
| `event.ended` | window closes | event ID, totals by band | reach and completion |
| `reward.granted` / `reward.failed` | server mutation path | source ID, reward band, reason | loss/duplication detection |

- KPI targets and stop thresholds defined before launch; dashboards built before launch.
- Privacy review recorded; no receipt IDs, chat, player names, or raw payloads in logs.
- Use `AnalyticsService` hooks the project actually supports and verify current platform behavior in official docs; unqueried results are UNTESTED.

## Rollback and incident runbook

| Step | Action | Owner | Time target |
|---|---|---|---|
| Detect | alert from error spike, claim anomalies, store failures, or reports | on-call | |
| Contain | flip kill switch / pause offer / disable event / roll back config version | ops owner | |
| Protect players | preserve earned progress; stop harmful grants; post honest notice | systems + comms | |
| Fix | hot-fix config or deploy patch; idempotent compensation if rewards lost | engineering | |
| Verify | dashboards, two-client test, sample economy balance | QA / on-call | |
| Postmortem | timeline, cause, impact, compensation, preventive test | production lead | |

## Test matrix

| Case | Expected | Proof tier | Status |
|---|---|---|---|
| Config validation (bad bounds/types/dates/missing IDs) | rejected or flagged at startup; safe fallback | Static + Studio | run / UNTESTED |
| Start/end/grace boundaries with mocked time | server decides in UTC; local display correct | Studio | run / UNTESTED |
| Claim replay / duplicate message | granted once; idempotent result | Studio | run / UNTESTED |
| Two-server broadcast / queue duplicate and delay | handler dedupes; state unchanged on replay | Two-server test | run / UNTESTED |
| Kill switch mid-window | entry hidden, new claims blocked, earned claims intact | Studio / ops test | run / UNTESTED |
| Rollback config version | players see prior values; no lost or duplicate grants | Studio / ops test | run / UNTESTED |
| Cold join during event / streaming | event state and UI correct | Studio / device | run / UNTESTED |
| Shutdown mid-claim | flush completes or claim retry-safe | Studio shutdown | run / UNTESTED |
| Analytics schema and privacy review | required fields, no PII, bounded values | Static + log inspection | run / UNTESTED |
| 10-minute busy-event soak | no leak, no idle remote spam | Studio profiling | run / UNTESTED |

- [ ] Static config/claim review complete.
- [ ] Studio and two-server tests recorded / UNTESTED.
- [ ] Dashboards and rollback path verified / UNTESTED.
