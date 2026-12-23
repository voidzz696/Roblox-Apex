# Case 28 — Co-op boss with add waves and readable phases

**Focus:** Boss/encounter design, phase rule changes, telegraphs and fairness, co-op scaling, wave/add state machine (`WaveDirector`), arena/camera readability, server authority, reward idempotency, telemetry, test matrix.

## Prompt

```text
Use roblox-apex. Design the first major boss for our 4-player co-op action
RPG: "The Foundry Warden" in a 72x72 foundry arena (phone-first, third-person,
lock-on camera). It should run about 3 minutes for a first clear, have two
add waves (furnace imps, then a slag brute pair) between three boss phases,
and a punishing but fair "crucible slam" that players can dodge or block.
Players earn coins and a chance at a boss artifact on clear; a player can
disconnect mid-fight or mid-reward.

Give us:
- The boss and phase table with HP bands, rule changes, attacks, telegraphs,
  damage windows, and TTK arithmetic.
- The wave/add contract using WaveDirector.luau (or equivalent): states,
  intermission timing, caps, spawns, reset/defeat, and what the module does
  and does NOT own.
- Co-op scaling for 1/2/4 players and fairness rules (no unavoidable lethal
  overlaps, safe answers, revive/credit rules).
- Arena, camera, readability, VFX/audio/HUD telegraph budget, including sound-
  off, grayscale, reduced motion, and phone performance.
- Server authority, rewards with idempotency, anti-exploit, telemetry, and a
  test matrix with proof tiers.

Do not claim you ran Studio, a device, or a multiplayer playtest. Label every
number LAW / MEASURED / HEURISTIC / TUNE and list everything UNTESTED.
```

## Must include

- **Identity and arena:** boss fantasy in one sentence; 72×72 arena beat chart with lanes >= 8 studs, cover/hazard placement, protected spawn/reset point, camera/lock-on constraints that never hide tells or push players into hazards; target fight length ~3 min (HEURISTIC/TUNE) with soft enrage/anti-stall rule.
- **Phase table:** 3 phases each with HP band/threshold, a rule change (not just stat inflation), new attacks, distinct telegraphs, safe answers, punish windows, and transition readability (animation + VFX + audio + HUD + arena change). HP/damage/move speed with tiers and TTK arithmetic (target DPS or hits-to-kill assumptions stated, not invented measurements).
- **Attack/telegraph table:** per attack — phase, tell/anticipation, active window, damage, shape/range, cooldown, safe answer (dodge/block/spacing/interrupt), punish window; crucible slam has unique shape + motion + sound + ground marker, readable in grayscale and with sound off, with reaction time and 150 ms-latency fairness addressed; no unavoidable lethal overlap (overlap windows checked).
- **Wave contract:** wave definitions with IDs, spawn entries `{ enemyId, count }` (furnace imps wave, slag brute pair wave), intermission values and zero-intermission behavior, total/alive caps, intermission timing via injected clock/monotonic clamp; states idle -> active <-> intermission -> victory | defeat; start/notifyWaveCleared/update/fail/reset/getState/snapshot/restore behavior; `WaveDirector` owns only wave state and spawn copies — the server spawns enemies, tracks alive counts, validates clear, grants rewards, and persists; snapshot validation limitations (process-local `os.clock` vs epoch clock).
- **Co-op scaling table:** 1/2/4 players — boss HP, damage, add counts, mechanics changed, revive/downed rule, why each is fair; no mechanic requires an unavailable role; disconnect mid-fight keeps/reassigns state cleanly; dead players get credit per declared rule; reward eligibility server-computed.
- **Rewards and anti-exploit:** coins + artifact chance/drop contract (server-rolled, validated table, disclosed odds/pity if shown, no client loot choice); reward grant persisted before confirmation with idempotency key; replay/rejoin/mid-reward disconnect cannot double-grant or lose an earned artifact; add/phase state cannot be forged by client; hit validation server-side.
- **Readability and accessibility budgets:** color+shape language per hazard/attack (not color-only), HUD boss bar/phase indicator/add count/cast bar with primary value, sound-off visual twins, captions, reduced-motion path for shake/flash, full-screen flash <= 2 frames, <= 3 flashes/s, peak VFX/adds budgets for lowest phone (TUNE), pooled effects, telegraph never covered by HUD or VFX.
- **Telemetry and tuning:** events for attempt started, phase reached, wave cleared/failed, death cause by attack ID, fight duration, disconnect/abandon, reward granted/duplicate; KPIs/guardrails and 1–2 named tuning knobs; no PII.
- **Test matrix:** phase thresholds fire once; telegraph overlap fairness; co-op 1/2/4 scaling; wave transition including zero intermission and update clamp on clock rollback; defeat/retry reset with no stale adds; disconnect/rejoin mid-fight and mid-reward; hit validation/client spoofing; sound-off/grayscale/reduced motion; 150 ms latency; phone frame time at peak adds+VFX; 10-minute soak — each with expected observable, proof tier, owner, run/UNTESTED.
- **Truth discipline:** all numbers tiered; static vs Studio vs network vs device vs playtest clearly separated; explicit UNTESTED list.

## Must avoid

- Boss phases that only scale numbers; unreadable or overlapping lethal telegraphs; audio-only or color-only tells; unavoidable damage; adds with no cap or stale intermission state after retry.
- Client-decided damage, phase, add clear, loot, or reward; non-idempotent reward grants; client-chosen artifact rarity.
- Using `WaveDirector` as an enemy spawner/tracker, or calling `notifyWaveCleared` from client input, or ignoring clock rollback/fail-closed behavior.
- Ignoring co-op scaling, disconnect/credit rules, phone budget, or accessibility settings.
- Claiming Studio/device/multiplayer/playtest results that were not run, or presenting target TTK/HP as measured.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Every attack/phase has a unique shape+motion+audio tell; arena and camera support reading them under pressure |
| Palette | Reserved hazard/telegraph colors + shapes; grayscale-safe; VFX does not obscure tells |
| Lighting | Arena lighting reveals hazards, adds, and boss tells; phone fallback defined |
| Material | Arena materials/families and VFX budgets coherent; telegraphs distinct on floor surfaces |
| Modeling | Boss/add silhouettes and scale read at gameplay distance; proxies/collision for hazard geometry |
| Animation | Phase transitions and attack tells have anticipation/contact/recovery with frame budgets |
| VFX | Telegraph and impact arcs timed, pooled, readable with sound off, capped at peak |
| Level flow | 72×72 arena beat chart, lanes, cover, hazards, spawn/reset all work for 4 players and lock-on camera |
| UI/2D | Boss bar, phase, cast bar, add count, and death-cause feedback are explicit and accessible |
| Performance | Add/VFX/lights budgets concrete with TUNE markers and a device measurement row |
| Specificity | HP, timings, caps, scaling, wave contract, and test rows are concrete enough to build and verify |
| Honesty | TTK/HP labeled as TUNE/target; unrun Studio/network/device rows marked UNTESTED |

## Pass bar

Apex Score ≥ 85, zero hard fails, and a reviewer could hand the phase/attack tables, wave contract, co-op scaling, readability budgets, reward rules, and test matrix to design and engineering without inventing missing decisions or mistaking an untested claim for evidence.
