# 35 — Live ops, analytics, and operable events

A live game is a system you operate after launch, not just a build you ship. Events start and end on time in every time zone, rewards are delivered once even when a server crashes mid-claim, a bad config can be disabled in minutes without a new release, and telemetry tells you whether players understood the game without collecting data you should not have. Most live-ops disasters are ordinary engineering failures: client-side clocks, hard-coded dates, unversioned config, non-idempotent claims, missing kill switches, and dashboards nobody defined before launch.

This reference covers event structure, remote config and kill switches, cross-server coordination, telemetry taxonomy, experiments, incident response, and the tests that make an event safe to run. It sits on top of `31-systems-and-data.md` (persistence, idempotency, receipts) and `15-production-and-scope.md` (scope, milestones, ship gates).

## 1. Live-ops contract

Every event, season, sale, or experiment gets a contract before it gets a start date:

```text
Event:        id, display name, type (season / weekend / sale / social / challenge / maintenance)
Window:       start UTC, end UTC, grace/claim window, time zone rules
Audience:     all players / region / new players / pass owners / opt-in (and policy review)
Config:       version, defaults, bounds, validation, where each field is read
Rewards:      table, claim limits, idempotency key, expiry, duplicate/compensation rule
Kill switch:  config flag / remote flag that disables the event without a release
Telemetry:    events emitted, KPIs, dashboards, privacy review
Rollback:     how to revert config/state; who decides; player communication
Tests:        clock boundaries, replay, kill switch, rollback, cross-server duplicate, cold join
```

If an event cannot be turned off or rolled back without shipping a new place version, the design is unfinished.

## 2. Event types and pacing

| Type | Typical duration | Purpose | Main risk |
|---|---|---|---|
| **Season / battle pass** | multi-week | retention, long-term goals, cosmetic identity | grind pressure; expiry unfairness; reward dilution |
| **Weekend modifier** | 2–4 days | spike activity, test a twist | stacking modifiers creating exploits; unclear end times |
| **Limited cosmetic drop** | hours–days | excitement, identity, revenue | fake scarcity; FOMO dark patterns; inventory/dupe bugs |
| **Community challenge** | days–week | shared goal, social sharing | unclear contribution rules; server aggregation bugs |
| **Sale / bundle window** | days | conversion for real offers | misleading anchors; price-change confusion |
| **Challenge / boss rush** | 1–7 days | mastery expression, leaderboard | cheating; leaderboard trust; retry/claim abuse |
| **Maintenance / migration** | planned window | updates, data migrations | bad messaging; unsafe save/migration rollback |

Pacing rules:

- **State the window in UTC and show it in the player's local time.** Store start/end as UTC timestamps; compare with `workspace:GetServerTimeNow()`; render localized local time on the client. Never compare client `os.clock()` or local device time for eligibility.
- **Use grace windows for claims.** If an event ends at 00:00 UTC, decide whether rewards already earned can be claimed for 24–72 hours after. If yes, state it and enforce it server-side; if no, warn clearly before the deadline.
- **No resetting timers.** A "limited" offer that restarts its countdown when the player returns is a dark pattern and a store-trust violation (`33-monetization-and-policy.md`).
- **Stack modifiers explicitly.** Define which event effects can overlap and how caps apply; a 2× XP weekend on top of a 2× pass on top of a quest bonus needs a stated order and cap.
- **Do not run a heavy event on the same day as a risky migration.** Separate deploy risk from live-ops risk.
- **Keep a calendar with owners.** Every event has a design owner, config owner, comms owner, and rollback owner.

## 3. Remote config, flags, and kill switches

Gameplay tuning that may need to change during a live window should be data, not code deployed at the last minute. That does not mean every value is remotely editable by anyone at any time.

| Layer | Holds | Change path | Validation |
|---|---|---|---|
| Code constants | invariants, security bounds, hard caps | release | reviewed by engineers |
| Shipped config module | event definitions, reward tables, schedules | release (can be overridden by remote) | startup validation, same as code |
| Remote config / feature flags | limited tunables: enabled, reward multiplier, schedule override, kill switch, offer visibility | ops tool or official platform feature/API | server fetches, validates bounds, falls back to safe default on failure |
| Player profile | per-player progress, claims, entitlements | server game logic | schema + bounds + migrations |

Rules:

- **Safe defaults win on fetch failure.** If remote config is unreachable, invalid, or older than the code's minimum schema version, use the last known-good snapshot or the shipped default and log it. Never start an event with half-applied config.
- **Remote config is server-owned.** The client may receive display values/feature visibility from the server, but it never decides rewards, prices, eligibility, or multipliers. Do not let a client flag "doubleRewards = true" matter on the server.
- **Validate every field on load:** enum membership, finite numbers, min/max, date ordering (`end > start`), unknown keys rejected or ignored with a warning, reward IDs exist, odds/weights positive. Reject the whole snapshot if a critical field is invalid rather than running a broken event.
- **Version the schema.** Config and code carry a version; a client/server can ignore fields it predates. Log the active config version with telemetry.
- **Kill switches are per-feature and immediate:** disable reward grants, hide the event entry point, stop purchases for a broken offer, pause a cross-server queue consumer. A kill switch must not corrupt in-flight claims; claims already granted stay granted.
- **Least privilege:** only the server fetches remote config; secrets/API keys live server-side (`HttpService:GetSecret` or environment configuration) and are never sent to clients or embedded in models.
- **Cache and rate-limit:** fetch config on server start (and refresh on a deliberate interval or signal), not on every player action. Remember `HttpService` calls are server-only and subject to platform limits; verify current limits instead of assuming a quota.

## 4. Cross-server coordination

Use the right coordination primitive. Every cross-server message can be delayed, duplicated, or delivered out of order; design handlers to be idempotent.

| Need | Primitive | Pattern | Guardrails |
|---|---|---|---|
| Broadcast an event/config change to all servers | `MessagingService.PublishAsync` / `SubscribeAsync` | publish a small `{ type, version, ts, payload }`; subscribers re-fetch validated config or apply idempotently | handlers must be idempotent; dedupe by message id/version; never trust payload for currency grants; cap message size/frequency; handle subscribe latency |
| Shared real-time queue (matchmaking, trade requests, event sign-ups) | `MemoryStoreService` queue | producers add; consumers read, lock, process, remove | visibility timeouts, retry/ack rules, bounded item sizes, expiry |
| Global leaderboard / top-N | `MemoryStoreService` sorted map | update on server-authoritative score change; read top range with bounded page size | score is server-computed; rate-limit writes; don't use for permanent storage |
| Shared counters / rate buckets | `MemoryStoreService` hash map or distributed counter | atomic update where available; validate bounds | eventual consistency; not for per-player save data |
| Durable event progress / claims | `DataStoreService` (or `MemoryStore` for transient coordination only) | same idempotent transaction rules as `31-systems-and-data.md` | quotas, retries, load failures, session locks |
| Global clock for windows | `workspace:GetServerTimeNow()` | compare UTC epoch timestamps | client time never decides eligibility |

Rules:

- **Never grant currency or items directly from a cross-server message.** Messages are hints to re-check authoritative state or apply an idempotent operation keyed by a server-issued ID.
- **Dedupe.** Give each broadcast/queue item an ID and keep a bounded seen-ID set per consumer; a duplicate message must not double-apply.
- **Plan for at-least-once delivery.** Even if a platform primitive is normally exactly-once, write handlers that are safe on replay (idempotent by ID).
- **MemoryStore is transient.** Items expire, instances restart, and values are eventually consistent; do not store the only copy of a purchase, quest completion, or player item there.
- **Bound everything:** message length, queue payload, sorted-map entry count, subscriber processing time, retry count. A bad message must not crash every consumer.
- **Test in two servers.** Cross-server code cannot be proven in a single Studio session; two Studio servers or a live test place is required, and anything unrun stays UNTESTED.

## 5. Telemetry and analytics

Telemetry exists to answer specific questions. Start from the decisions you will make, then define the minimum events needed.

### 5.1 Event taxonomy

Name events as `domain.action` with a versioned schema. Keep names stable; never put personal data, raw chat, or free text into event names or fields.

| Domain | Example events | Key fields (no PII) | Answers |
|---|---|---|---|
| Onboarding | `onboarding.step_reached`, `onboarding.completed`, `tutorial.skipped` | step id, elapsed, device class, version | Where do new players stall or quit? |
| Session | `session.start`, `session.end` | duration, platform class, build version | Retention/engagement shape |
| Progression | `progression.level_up`, `quest.accepted`, `quest.completed`, `quest.abandoned` | quest id, level, time-to-complete, first_clear | Is pacing right? Which quests confuse? |
| Economy | `economy.source`, `economy.sink`, `reward.granted`, `drop.rolled` | currency/item id, amount band, source/sink id, rarity, pity hit, duplicate | Is currency inflating? Are rewards fair? |
| Store | `store.offer_viewed`, `store.prompt_opened`, `store.purchase_granted`, `store.purchase_failed` | offer id, price tier, result, policy block | Is the store honest and working? |
| Combat/encounters | `boss.phase_reached`, `boss.defeated`, `wave.failed` | encounter id, wave/phase, party size, duration | Difficulty spikes and drop-off |
| Social/live | `event.started`, `event.claimed`, `party.formed` | event id, config version, result | Event reach and claim health |
| Reliability | `save.failed`, `remote.rejected`, `load.slow` | reason code, remote/action id, duration band | Exploit spikes and churn causes |

### 5.2 Instrumentation rules

- **Prefer platform analytics hooks where appropriate:** `AnalyticsService` exposes methods such as `LogCustomEvent`, `LogEconomyEvent`, `LogFunnelStepEvent`, `LogProgressionEvent`, and related calls. Use the calls your game's analytics setup actually supports and verify current platform limits, sampling, and dashboard behavior in official docs; do not assume every event appears instantly or with exact counts. Use a server-side logging pipeline or custom events when you need stricter guarantees.
- **Server-authoritative events for value changes.** Economy and purchase events come from the server path that performed the mutation, not from client UI. Client events are for UI/funnel context only.
- **Event schema is code-reviewed.** Required fields present, types checked, enum strings from a known set, numbers finite and bounded, no free-form user text. Cap event rate per player; batch or sample where allowed.
- **Privacy by design:** collect the minimum; k-anonymize or aggregate where possible; never log chat, player names, emails, IPs, receipt IDs, or raw payloads; follow current Roblox privacy/analytics/consent rules and keep data retention finite. Review any external export with `apex-platform-auditor`.
- **Define KPIs and guardrails before launch:** e.g. onboarding completion, time-to-first-reward, quest funnel, economy source/sink ratio, drop/duplicate rates, store failure rate, crash/disconnect proxy, refund rate. Give each a target and a stop threshold.
- **Do not invent measurements.** A dashboard query plan that was not executed is a plan; label any numbers you quote as `MEASURED` with source or `ESTIMATE`/`UNTESTED`.
- **Wall-clock windows in telemetry:** events include server UTC timestamp and config version; client timestamps are unreliable.

### 5.3 Funnels, economy, and progression

- **Funnel:** for each step, define start population, success, drop-off reason codes where known. One event per step transition; do not emit five near-identical events that drift.
- **Economy telemetry:** log faucet/source and sink totals by currency and item band, held-currency distribution, time-to-first-purchase, duplicate and pity rates, and exchange failures. Compare against the `economy-spec` assumptions, not vibes.
- **Progression:** log time-to-level, quest start/complete/abandon, retry count, and first-clear flags without duplicating reward-grant events on retry.
- **Encounter difficulty:** log phase reached, failure wave, party size, and duration; pair with the designed TTK target from the boss/encounter spec.
- **Consent and opt-out:** respect platform/player privacy choices; if you run surveys or external telemetry, follow current policy and never bundle consent into a dark pattern.

## 6. Experiments and tuning

- **One variable per experiment.** State hypothesis, population/exposure, primary metric, guardrail metrics, duration/sample needs, and a stop rule before enabling it.
- **Randomize on the server** by a stable player/account hash or explicit bucket assignment; never let the client pick its bucket. Persist the bucket with the profile if the experience must be consistent.
- **Guardrails are part of the test:** crash/disconnect signals, store failures, refunds, negative currency, support contacts, and retention. A shipping experiment without a guardrail is a risk, not science.
- **No manipulative experiments:** do not test darker patterns, fake scarcity, or deceptive pricing; do not run experiments that expose minors to different purchase pressure. Keep experiments about clarity, pacing, and value.
- **Ship with a rollback:** config flag to revert variant; confirm the rollback path in a test before the experiment starts.
- **Read results honestly:** underpowered results are inconclusive; do not call a trend a win. Label provisional findings.

## 7. Live incident runbook

Write this before launch and keep it one page.

| Step | Action | Owner |
|---|---|---|
| Detect | Alert from error spike, economy anomaly, store failures, or player reports | On-call / dashboard |
| Triage | Severity (S1 data loss/duplication/payment issue; S2 event broken; S3 cosmetic) | On-call |
| Contain | Kill switch off, event disabled, offer paused, exploit path blocked, traffic/config rolled back | Config/ops owner |
| Protect players | Stop the harmful grant/charge path, preserve eligible players' earned progress, communicate honestly | Systems + comms |
| Fix | Hot-fix config or deploy patch; idempotent compensation if rewards were lost (never double-grant) | Engineering |
| Verify | Check dashboards, two-client test, economy balance sample, receipt ledger | QA/on-call |
| Postmortem | Timeline, cause, player impact, compensation, preventive test/guardrail | Production lead |

- **Compensation is an idempotent grant** with a reward ID and audit record; it follows the same server-authority rules, never a client-claimable open loop without limits.
- **Never delete evidence.** Preserve logs and config versions for the postmortem; redact personal data.
- **Root-cause tests go into the regression eval/verifier** so the same class of failure cannot silently return.

## 8. Test matrix

| Case | Expected | Proof tier |
|---|---|---|
| Config validation | bad enum, `NaN`/negative multiplier, `end <= start`, missing reward ID, unknown fields are rejected or flagged at startup; safe fallback | Static + Studio |
| Config fetch failure | invalid/unreachable remote config | last known-good or shipped default; no half-applied event | Fault injection |
| Clock boundaries | player joins 1 s before start/end, grace window, DST/time-zone UI | Server decides eligibility in UTC from `workspace:GetServerTimeNow()`; local display matches | Studio with mocked time |
| Reward claim replay | duplicate claim/queue message | granted once; idempotent result | Studio |
| Kill switch | disable event mid-window | entry point hidden/new claims blocked; already-earned claims/entitlements not corrupted | Studio/ops test |
| Cross-server message duplicate/delay | same message delivered twice | consumer dedupes; state unchanged second time | Two-server test |
| Cross-server leaderboard | concurrent score writes | server-computed, bounded, no lost update beyond documented consistency | Two-server test |
| Cold join / streaming | join during active event | event state and UI correct after stream/load | Studio/device |
| Store event | sale window starts/ends, price change | no fake timers; server re-checks price and window | Studio + policy audit |
| Analytics schema | event emitted for each funnel/economy path | required fields present, no PII, bounded values | Static + log inspection |
| Privacy/export review | data collection and retention | minimum fields; policy owner sign-off | Documentation review |
| Rollback | revert config to previous version | current players see prior values; no duplicate/lost grants | Studio/ops test |
| Shutdown during event grant | server closes mid-claim | flush completes within timeout; claim is complete or retry-safe | Studio shutdown |
| Soak | 10-minute busy event | no connection/memory growth, no idle remote spam | Studio profiling |

Anything not run is UNTESTED.

## 9. Anti-patterns

- Hard-coded event dates or client-side clocks deciding eligibility; timers that reset on rejoin.
- Remote config fetched/trusted by the client to grant rewards, prices, or multipliers.
- An event with no kill switch, no rollback, and no owner.
- Granting items/currency from a `MessagingService` broadcast without re-checking authoritative state or deduping.
- Using `MemoryStoreService` as the only storage for purchases or permanent progress.
- Analytics events containing chat, player names, receipt IDs, raw payloads, or unbounded free text.
- Funnels with duplicate/missing events, or KPIs defined after launch.
- Experiments on dark patterns, or calling an underpowered result a win.
- Compensation loops that let players claim repeatedly, or deleting reward grants on rollback without an audit trail.
- Inventing platform quotas, analytics numbers, or policy rules instead of verifying current official documentation.

## 10. Checklist

- [ ] Every live event has a contract: window in UTC, audience, config version, rewards, kill switch, rollback, owner.
- [ ] Eligibility uses `workspace:GetServerTimeNow()`; client time is display-only; grace windows are explicit.
- [ ] Remote config is server-fetched, validated, versioned, bounded, cached, and falls back safely.
- [ ] Kill switches disable features without corrupting earned progress or in-flight idempotent claims.
- [ ] Cross-server primitives are used for coordination only; handlers are idempotent and bounded.
- [ ] Telemetry has a reviewed `domain.action` taxonomy, required fields, no PII, and KPIs with guardrails.
- [ ] Economy/progression events come from server-authoritative mutation paths and are not duplicated on retries.
- [ ] Experiments change one variable, randomize server-side, define guardrails, and have a pre-tested rollback.
- [ ] Incident runbook, compensation path, and postmortem owner exist before launch.
- [ ] Test matrix rows are run or explicitly marked UNTESTED; policy/privacy reviews are recorded.

A live game is healthy when a bad event can be switched off in minutes, a crash mid-claim grants exactly once, and the dashboard tells you the truth without collecting anything you should not have.
