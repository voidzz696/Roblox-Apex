# Evals

These cases test whether the skill changes the quality of the output, not just its length.

## How to run

1. Load `roblox-apex` in a fresh conversation.
2. Paste one case prompt exactly as written.
3. Score the response with `rubric.json`. Use the descriptors in `references/08-qa-rubric.md` and `SKILL.md`; do not grade on effort.
4. Record the score and any hard fails.

A case passes when:

- Apex Score **≥ 85**.
- **Zero** hard fails.
- No category below **6**.

Run all twenty-nine after changing a reference, a recipe, a pattern, an agent, or the plugin. A change that improves one case but drops two others is not an improvement.

## What each case stresses

| Case | Stresses |
|---|---|
| `01-vfx-heavy-slash.md` | VFX arc, timing, readability, color language, budget |
| `02-boss-arena.md` | Level flow, telegraphs, sightlines, metrics, lighting |
| `03-run-cycle.md` | Animation weight, contact, stride math, blending |
| `04-mobile-shop-ui.md` | 2D/UI system, states, mobile, accessibility, motion |
| `05-fishing-village-props.md` | Scale, modeling budgets, material story, kit coherence |
| `06-slop-audit.md` | Diagnosis, prioritization, anti-slop discipline, honesty |
| `07-lighting-dread.md` | Lighting, color, atmosphere, readable horror, mobile budget |
| `08-character-hero.md` | Character silhouette, rigging, skinning, attachments, budget |
| `09-combat-parry.md` | Combat timing, server authority, input buffer, fairness |
| `10-ui-accessibility.md` | Mobile HUD, states, focus, contrast, reduced motion, localization |
| `11-production-scope.md` | Scope, milestones, risk, team ownership, shipping gates |
| `12-diagnostics.md` | Triage, measurement, isolation, false fixes, honest causes |
| `13-platform-limits.md` | Mesh/texture/audio caps, trade-off design, refusing impossible specs |
| `14-voxel-pet.md` | Voxel grids, micro-scale readability, pet rig, follow, VFX, visible cap |
| `15-item-icons.md` | Item silhouettes, 64 px icons, rarity without color-only cues, inventory |
| `16-sprite-animation.md` | 2D timing charts, sprite spacing, contact frames, sheet playback |
| `17-combat-hud.md` | HUD hierarchy, mobile thumb zones, damage numbers, safe areas, focus |
| `18-voxel-arena.md` | Voxel environment, modular kit, meshing, streaming, destruction VFX |
| `19-camera-framing.md` | Camera rig, collision, framing, lock-on, cutscene restore, accessibility |
| `20-sound-system.md` | Audio buses, pooling, music sync, ducking, spatial config, cleanup |
| `21-hero-weapon-model.md` | 3D hard-surface model, scale, topology, UV/PBR, pivot, attachment, collision, pipeline |
| `22-agent-team-routing.md` | Specialist agent selection, ownership, routing, conflict rules, handoff envelope, slice cut list |
| `23-pattern-hardening.md` | Pattern failure modes, callback order, state/count contracts, validate-before-acquire, static vs runtime proof, test matrix |
| `24-micro-diorama-slice.md` | Micro-stud diorama scale/proxies/streaming, rigid NPC rig and animation, artifacts/collections, quest/economy/systems contracts, `LootRoller`, UI implementation, QA evidence tiers |
| `25-networked-inventory-quests.md` | Network contract, payload validation/rate limits, `RateLimiter`/`Inventory`/`QuestLog`/`LootRoller`, reward/transfer atomicity, anti-dupe analysis, streaming/physics ownership, failure matrix |
| `26-monetization-and-trust.md` | Offer truth and power boundary, paid random odds/pity disclosure, receipt/entitlement flow, refunds, policy flag handling, store UX honesty, telemetry, policy verification list |
| `27-accessibility-input-localization.md` | Localization pipeline, string budgets/glyphs/RTL, runtime accessibility settings, touch/gamepad/keyboard parity, focus/selection engineering, text entry, safe areas, QA tiers |
| `28-boss-encounter-waves.md` | Boss phases/rule changes, attack telegraph fairness, co-op scaling, `WaveDirector` add waves, arena/camera/readability, idempotent rewards, telemetry, test matrix |
| `29-narrative-quest-onboarding.md` | Narrative contract, factions/naming, environmental beats, copy/localization budgets, quest events and atomic turn-in, FTUE pacing, `OnboardingDirector`, skip/replay, telemetry and proof tiers |

## Scoring notes

- **Specificity** is graded on numbers, frames, studs, hex values, and named references. A response that says "add particles and a nice gradient" cannot score above 4, no matter how well written.
- **Honesty** is graded on claims. A response that says "tested at 60 FPS on mobile" without a measurement fails the category and triggers a hard fail.
- A correct refusal to invent a playtest is a strength, not a gap.

## Regression log

| Date | Change | Cases passed | Notes |
|---|---|---|---|---|
| 2026-12-06 | Added refs 09–17, six Luau patterns, UI/audio recipes, four templates, six evals | not run | Static verification only; no Studio or playtest run. |
| 2026-12-10 | Added ref 18 (verified platform limits), ref 19 (worked example), eval 13; fixed `Lighting.Technology` misuse | not run | Static verification only; limits cited to Creator docs. |
| 2026-12-10 | Hardened patterns: drift-safe `CameraShake`, self-hit rejection in `HitValidator`, late-press buffering in `ComboMachine`, `ImpactFX`/`UIButton` cleanup; corrected alpha-mode and safe-area guidance | not run | Static verification only; no Studio or Luau runtime run. |
| 2026-12-10 | Added refs 20–22 (voxel/blocky art, pets, items/icons), `PetFollower` pattern, pet/item templates, evals 14–15 | not run | Static verification only; no Studio or device run. |
| 2026-12-14 | Added refs 23–26 (slop field guide, 2D animation, HUD/combat UI, rendering/fake shaders), 2D/HUD recipes, `SpriteAnimator`/`DamageNumbers`, sprite/HUD/voxel templates, evals 16–18 | not run | Static verification only; no Studio, device, or Luau runtime run. |
| 2026-12-14 | Added refs 27–28 (camera, audio implementation), `SoundKit`, `camera-spec`, evals 19–20 | not run | Static verification only; no Studio, device, or audio-hardware run. |
| 2026-12-16 | Added `CameraBoom` (fan-probe collision with same-frame clamp and release smoothing); fixed `SoundKit` option inheritance, `SoundGroup` reset, and destroy cleanup; added eval 21 (hero weapon model) | not run | Static verification only; no Studio, device, or Luau runtime run. |
| 2026-12-16 | Added 32 specialist agents + `agents/README.md` (roster, pods, routing, handoff envelope); added eval 22 (agent team routing); aligned hitstop ranges in `SKILL.md` and `apex-animation-director` with `06-game-feel.md`; fixed broken agent handoff and modeler description typo; replaced nonexistent MeshPart vertex-color claim and clarified voxel shell arithmetic; corrected `apex-audio-engineer` pool API wording; added agent-plan hard fail to `08-qa-rubric.md` and `rubric.json`; extended verifier to cover agents, bundle paths, and markdown API citations | not run | Static verification only; no subagent evaluation, Studio, device, or Luau runtime run. |
| 2026-12-17 | Hardened all 13 Luau patterns: ordered phase-boundary emission with reentrancy guard in `ComboMachine`; disabled-shake gating and camera-swap restore in `CameraShake`; `release = 0` snap and symmetric `rays = 2` promotion in `CameraBoom`; yaw-only formation ring in `PetFollower`; immediate active counts and input validation in `VoxelDebris`/`DamageNumbers`; cleared label state and unparented timer in `CooldownButton`; validate-before-acquire and `IsLoaded` fallback in `SoundKit`; single-frame handling in `SpriteAnimator`; fail-closed degenerate facing in `HitValidator`; documented Attachment/`LookVector` emission in `ImpactFX` and `02-vfx.md`; added eval 23 (pattern hardening); verifier now grounds markdown code-block classes/services and enforces constructor-only `Instance.new` in patterns | not run | Static verification only; no Studio, device, audio-hardware, or Luau runtime run. `ImpactFX` emission direction follows official Attachment orientation docs; not Studio-verified. |
| 2026-12-17 | Expanded roster to 45 roles (added builder, systems builder, animator, rigger, procedural animator, UI engineer, QA engineer, weapon/quest/economy/narrative/encounter/artifact designers) and regrouped `agents/README.md` pods and routing; added refs 29–31, micro-map recipes, five templates (micro-map, artifact, systems, quest, economy), `LootRoller` pattern (validated weighted drops, pity, injected RNG, disclosed odds), and eval 24 (micro-diorama slice); updated counts and verifier; removed stale roster-count claims | not run | Static verification only; no Luau interpreter, Studio, device, audio-hardware, network, Blender import, or playtest run. |
| 2026-12-17 | Added refs 32–35 (networking/replication, monetization/policy, localization/input/accessibility, live ops/analytics), deepened refs 29–30 with conversion/build/failure tables and a three-artifact worked example, added `RateLimiter`/`Inventory`/`QuestLog`/`WaveDirector` patterns, five templates (network contract, monetization, accessibility, boss, live-ops event), and evals 25–28; updated agent pods/routing, QA hard fails and gates, rubric, counts, and verifier | not run | Static verification only; no Luau interpreter, Studio, device, network, purchase/policy-flag test, audio-hardware, or playtest run. |
| 2026-12-18 | Added ref 36 (narrative, quests, onboarding), `narrative-spec` template, `OnboardingDirector` pattern + test contract, and eval 29; deepened refs 15/16/20-23 and the 11 smallest agents with worked math, failure tables, and handoffs; hardened `VoxelDebris` (zero-gravity option), `SoundKit` (speed clamp, roll-off ordering), and `ImpactFX` (destroyed-folder no-op, pool-size guard) with matching test bullets; added narrative/onboarding hard fails and QA gate; extended verifier with eval-section, template, pattern-doc, and agent checks; re-packaged and re-mirrored | not run | Static verification only; no Luau interpreter, Studio, device, network, audio-hardware, localization-layout, or playtest run. |
| 2026-12-18 | Third-pass surface hardening: `Inventory` request cache now distinguishes `moveTo` destinations and restore rejects unsafe `nextUid`/uid suffixes; `ImpactFX`, `CameraBoom`, `HitValidator`, `PetFollower`, `VoxelDebris`, `ObjectPool`, `UIButton`, `CooldownButton`, `DamageNumbers`, `SpriteAnimator`, `SoundKit`, and `CameraShake` guard non-finite/out-of-range options, invalid palettes, and unparented/degenerate state; added worked mobile layout, audio mix, biome transition, feel timeline, combat timing/TTK, and streaming arithmetic sections to refs 06/11/12/13/14; updated pattern test contracts; re-packaged and re-mirrored | not run | Static verification only; no Luau interpreter, Studio, device, network, audio-hardware, localization-layout, Blender import, or playtest run. |
| 2026-12-18 | Fourth-pass contract hardening: `PetFollower.setSlot` now truly ignores invalid slot/count values instead of resetting to slot 1 or shrinking the formation; `SpriteAnimator` destroy-during-callback is safe (destroys stop playback and later calls/ticks are no-ops); `ObjectPool` reset exceptions no longer lose the object; `SoundKit` clamps speed/variance/PlaybackSpeed and validates `SoundGroup`/`RollOffMode` overrides plus finite world positions; `CooldownButton` validates options/colors/transparency/text size; `CameraShake` enforces Camera and options types; `DamageNumbers` fails closed after destroy; `ImpactFX` validates parent and finite positions before no-op returns; `UIButton` ignores disabled hover/focus input; `LootRoller` rejects ambiguous pity configs with both `entryId` and `rarity`; added a worked coin-pickup transaction and bucket/save sizing example to ref 31; updated pattern test contracts; re-packaged and re-mirrored | not run | Static verification only; no Luau interpreter, Studio, device, network, audio-hardware, Blender import, or playtest run. |
| 2026-12-18 | Fifth-pass boundary hardening: `Inventory.restore` rejects sparse/extra-key `entries` arrays, accepts the exact safe uid suffix/nextUid boundary consistently, and `_mintUid` fails closed past the cap; `HitValidator` treats non-Instance targets as `no_target`, non-finite position deltas as `range`, and non-finite/degenerate facing angles as `angle`; `VoxelDebris.emit` truly handles zero/negative counts (emits 0) and rejects non-finite positions; `UIButton.setEnabled` is safe after destroy; updated pattern test contracts; re-packaged and re-mirrored | not run | Static verification only; no Luau interpreter, Studio, device, network, audio-hardware, Blender import, or playtest run. |
| 2026-12-18 | Sixth-pass consistency hardening: `PetFollower.setSlot` ignores zero, negative, fractional, and non-finite slots/counts (including `NaN`) and only raises `slotCount` for a valid slot; `DamageNumbers.spawn` rejects non-finite positions; `CameraBoom.solve` rejects non-finite pivot/desired vectors and `setIgnore` fails closed after destroy; `SpriteAnimator` rejects non-finite/non-positive `frameSize`; `CooldownButton` destroy is idempotent and later start/cancel/setDuration/ticks are safe no-ops; `SoundKit` validates constructor `SoundGroup` and falls back to tuned constructor values when a per-play numeric option is non-finite; `QuestLog.hasQuest` fails closed after destroy; `UIButton.destroy` clears hover/press/focus flags; added a worked equip-request latency/replay/budget example to ref 32; updated pattern test contracts; re-packaged and re-mirrored | not run | Static verification only; no Luau interpreter, Studio, device, network, audio-hardware, Blender import, or playtest run. |
