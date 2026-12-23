# Boss Spec — [Boss / Encounter Name]

## Identity and framing

| Field | Value |
|---|---|
| Boss / encounter ID | |
| Role in progression | gatekeeper / milestone / raid / event |
| Fantasy | one sentence: what the player should feel |
| Arena | beat chart hook, size, cover, hazards, spawn/reset point |
| Party size | solo / 2–4 co-op / scale rule |
| Target fight length | HEURISTIC: first clear 2–4 min, farm 1.5–3 min; TUNE in playtest |
| Failure and retry | respawn distance, attempt reset, partial progress rule |

## Health, phases, and pacing

| Phase | Trigger | HP band | New rules / behavior | Player read | Telegraph | Safe answer |
|---|---|---|---|---|---|---|
| 1 | fight start | | | | | |
| 2 | HP threshold / time / event | | | | | |
| 3 | | | | | | |

| Stat | Value | Tier | Why |
|---|---|---|---|
| Max HP (solo / per extra player) | | TUNE | target TTK arithmetic below |
| Contact / attack damage | | TUNE | survives N hits at intended defense |
| Move speed / turn rate | | TUNE | |
| Damage windows | | TUNE | |
| Enrage / soft timer | | TUNE | prevents infinite stall |

Rules:

- Every phase changes a rule the player must answer, not just numbers.
- No unavoidable overlap of two lethal telegraphs; track overlap windows explicitly.
- Phase transitions are readable (animation + VFX + audio + HUD + arena change), not a stat-only flip.
- Server owns HP, phase, telegraph timing, cooldowns, add caps, and rewards.

## Attack and telegraph table

| Attack | Phase | Tell / anticipation | Active window | Damage | Range / shape | Cooldown | Safe answer | Punish window |
|---|---|---|---|---|---|---|---|---|
| | | | | | | | dodge / block / spacing / interrupt | |

- Telegraph budget: at least the reaction floor stated in `11-combat-systems.md`; verify with latency.
- Color/shape language: each lethal attack has a unique shape + motion + sound, readable in grayscale and with sound off.
- Hit detection validated on the server; client predicts presentation only.

## Waves and adds

| Wave / add group | Trigger | Enemies (ID / count) | Spawn points | Cap alive | Clear condition | State owner |
|---|---|---|---|---|---|---|
| | | | | | | server (`patterns/WaveDirector.luau` or service) |

- Zero-intermission waves advance immediately inside the clear handler and return fresh spawn copies.
- Adds never exceed the concurrent cap; spawning respects streaming and arena bounds.
- Adds despawn or convert on boss death/defeat; no orphaned wave state blocks a retry.

## Co-op scaling and fairness

| Player count | Boss HP | Damage | Add count | Mechanics changed | Why fair |
|---|---|---|---|---|---|
| 1 | | | | | |
| 2 | | | | | |
| 4 | | | | | |

- Target damage windows per role; no mechanic requires a role that matchmaking does not guarantee.
- Downed/dead players keep credit and rewards per the idempotent reward rule; no loot denial on disconnect during reward.

## Arena, camera, and readability

| Requirement | Rule |
|---|---|
| Arena footprint and lanes | avatar-relative; lanes >= 8 studs where combat happens |
| Telegraph visibility | attack cones/AOEs visible from the gameplay camera; never hidden by VFX or HUD |
| Camera | lock-on/boom do not hide boss tells or push the player into hazards |
| Hazard language | one reserved color + shape per hazard; no color-only meaning |
| Performance | peak VFX/adds budget for the lowest target device; TUNE and measure |
| Sound-off / reduced motion | all tells visible; screen shake toggleable; full-screen flash <= 2 frames |

## Rewards and anti-exploit

| Reward | Amount / table | Idempotency key | First-clear vs repeat | Duplicate rule |
|---|---|---|---|---|
| | | | | |

- Reward eligibility is computed server-side from participation rules; client never chooses loot.
- Reward grant persists before confirmation; replay or rejoin cannot double-grant.
- Drop odds/pity disclosed per `33-monetization-and-policy.md` if paid chance is involved; no undisclosed mechanics.

## Telemetry and tuning

| Metric | Target / guardrail | Tuning knob |
|---|---|---|
| Attempts to first clear | | |
| Phase reached distribution | | |
| Death cause top 3 per phase | no single unavoidable cause dominant | |
| Average fight duration | | |
| Add overlap incidents | zero unavoidable overlaps | |

- One or two tuning knobs named before launch; all telemetry excludes PII.

## Test matrix

| Case | Expected | Proof tier | Status |
|---|---|---|---|
| Phase transitions at exact thresholds | rule change fires once, HUD/VFX/audio match | Studio | run / UNTESTED |
| Telegraph overlap / fairness | no unavoidable lethal overlap; answer possible at 150 ms | Studio + network simulation | run / UNTESTED |
| Co-op scaling 1/2/4 players | HP/damage/add caps match table | Studio multiplayer | run / UNTESTED |
| Defeat and retry mid-wave | state resets cleanly; no stale adds or intermission | Studio | run / UNTESTED |
| Disconnect/rejoin during fight and reward | credit and idempotent reward per rules | Studio two-client | run / UNTESTED |
| Hit validation and client spoofing | server rejects forged hits/damage | Studio two-client | run / UNTESTED |
| Sound off, grayscale, reduced motion | all tells readable, no flash storm | Studio / screenshot | run / UNTESTED |
| Phone frame time at peak adds + VFX | within frame budget | Device profiling | run / UNTESTED |

- [ ] TTK arithmetic recorded and tiered.
- [ ] Static contract review complete.
- [ ] Studio/network/device rows recorded / UNTESTED.
