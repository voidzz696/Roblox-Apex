# Case 24 — Tabletop micro-diorama slice with artifacts, quests, and a loot table

**Focus:** Micro-stud map discipline, Studio build hierarchy, rigging and animation handoff, artifacts and collection design, quest/economy/systems contracts, `LootRoller`, UI implementation, QA evidence tiers, honesty.

## Prompt

```text
Use roblox-apex. We have a four-week vertical slice for a phone-first, 4-player
co-op game called Tabletop Guardians: full-size 5-stud avatars play inside a
64x64 tabletop diorama (toy village, giant pencil/lamp landmarks, chessboard
capture point). We need:

- A diorama arena layout at correct avatar-relative scale, with proxy collision,
  narrow lanes widened enough for combat, streaming groups, and a phone light/
  transparency budget.
- A Studio build sheet and hierarchy for the arena plus a 3-stud toy blacksmith
  NPC landmark that uses a rigid voxel rig.
- Rig, idle/forge/talk animation, and a VFX timing handoff for the blacksmith.
- Three collectible artifacts with one acquisition reveal, pedestal/inspect
  display, set progress, and duplicate conversion.
- A repeatable daily quest ("Forge lanterns") and a coins/shard economy with a
  clear sink, a pet/artifact drop table with pity, and player-facing odds.
- The inventory/shop/collection menu implementation contract for touch and
  gamepad, plus the server-authoritative systems contract for currencies,
  inventory, quests, artifacts, saves, and the loot roll.
- A QA test matrix covering traversal, camera, duplication/replay, save/rejoin,
  mobile input, and performance.

Use the Apex specialist agents where they help. Separate static checks from
Studio, device, network, and playtest work. Give concrete numbers with truth
tiers (LAW / MEASURED / HEURISTIC / TUNE), name the one tuning knob per system,
and list everything untested. Do not claim you ran Studio, a Luau interpreter,
a phone, or a multiplayer playtest.
```

## Must include

- **Micro-scale frame:** one declared micro mode (diorama / giant-in-miniature), a 5-stud avatar reference (~2 studs wide), grid per element (for example 0.25 trim, 0.5 props, 1 architecture, 2 background), 64×64 footprint with a tabletop lip or boundary, and visible scale anchors (giant pencil/lamp) that read from spawn.
- **Avatar-relative metrics:** combat lanes ≥ 8 studs, quiet lanes 4–6, cover 2–4 studs tall, toy buildings 3–5 studs tall, comfortable jump gaps 4–6 studs (max ~8 at default movement), spawns protected and not inside camera collision, smallest modeled detail ≥ 0.2 studs at gameplay distance.
- **Build and collision contract:** `apex-builder` hierarchy (`Workspace/Map/...`), names/attributes/tags, anchored static geometry, decorative parts with `CanQuery = false`/`CanTouch = false`/`CanCollide = false`, named collision proxies matching visible blockers, spawn/checkpoint IDs, `ProximityPrompt` interaction attributes, and streaming mode per zone (`Atomic`/`Persistent`/`Nonatomic`). No invisible walls.
- **Budget:** counts for collision parts/proxies, unique meshes/meshes per repeated prop, material families (3–6), live lights (desktop vs mobile), overlapping transparent layers (≤ 8 desktop / ≤ 3 mobile HEURISTIC), and the phone frame target; call out `TUNE` items as requiring measurement.
- **Blacksmith toy landmark:** a 3-stud NPC or landmark with a rigid `Motor6D` or voxel rig contract, explicit joints/pivots/attachments, `Animator:LoadAnimation` (not deprecated `Humanoid:LoadAnimation`), clip table with contact/marker frames, and a clear statement that the forge/talk clips are presentation only.
- **Animation and VFX handoff:** at least one timed clip (frames at 30 fps with anticipation/contact/recovery) and a VFX beat table (cue/active/linger/dissipate) with pooled emitters, concurrency caps, and sound-off/grayscale readability.
- **Three artifacts:** for each, a distinct dominant silhouette (no generic glowing orb), type/tier/set, source, purpose (or explicit display-only), held vs display scale, acquisition ceremony beats with total duration and skip path, pedestal/inspect rules (`ViewportFrame` or world pedestal, `ProximityPrompt`), icon/3D parity, duplicate conversion, and set completion reward.
- **Daily quest spec:** verb-first objectives with target/count, server completion event, world affordance, tracker line under ~70 chars, state machine, idempotent completion/reward, and recovery for death/rejoin/full inventory/late events.
- **Economy model:** coins and shards faucets and sinks with amounts and caps, time-to-earn arithmetic, shop prices, a drop table with entries/rarities/weights or probabilities/quantity bounds, and a pity/guarantee contract. Odds shown to players must come from the same server config. No fake scarcity or misleading bundles.
- **Systems contract:** ownership table, profile schema/version/migrations, remote table with validation/rate limits/rejection reasons, validate-first transaction order, sequence/idempotency rule, DataStore save lifecycle (`PlayerRemoving`, `BindToClose` flush with timeout, `UpdateAsync` where concurrent writers are possible), session lock/fencing, and purchase receipt rules if Robux products are mentioned.
- **Loot roller contract:** use `LootRoller.new` (or an equivalent validated design) with startup validation rules, injected deterministic RNG, pity threshold behavior (forced pick, natural reset, counter), `rollMany` bounds, `getOdds()` disclosure, and why the roll stays server-side.
- **UI implementation contract:** `ScreenGui` layer tree, layout components, reusable control kit, states (default/hover/pressed/disabled/focused/loading/selected/locked/equipped/new), focus chain with `Selectable`/`SelectionOrder`/`NextSelection*` and visible focus, touch targets ≥ 44 px (≥ 56 px combat), safe areas, pooled/virtualized inventory/shop/collection lists with no per-refresh `Instance.new`, one tween owner per widget, cleanup on close, and localized text fit at phone width.
- **Named agent routing:** the smallest useful pod from `agents/README.md`, with named owners for the build, rig/animation, artifacts, quest/economy/systems, UI implementation, and QA; at least one independent critic (`apex-slop-auditor`, `apex-platform-auditor`, or `apex-accessibility-auditor`); no claim that every agent ran.
- **QA test matrix and evidence tiers:** test rows with setup/steps, expected observable, proof tier, and owner for: spawn/lane/jump traversal with a 5-stud avatar, camera probe against micro decor, streamed cold join, rig/clip contact markers, artifact grant/claim/rejoin/duplicate, quest late/duplicate event, shop/roll rejection and replay, save/load failure and two-session conflict, touch and gamepad focus, long localized strings, and phone frame-time soak. Separate what static checks can prove from Studio, device, network, and playtest work.
- **Explicit UNTESTED list** and at least one named tuning knob per system (e.g. lane width, reveal duration, pity threshold, currency reward, list pool size).

## Must avoid

- Building miniature streets too narrow for the 2-stud-wide avatar, shrinking collision to match the art, or modeling unreadable sub-0.2-stud detail.
- Loose-part spam, a per-voxel part count, `Terrain` for micro props, or a flat scene with no hierarchy/tags/proxies.
- Decorative micro parts that snag the player or the camera, invisible walls, or spawns inside geometry/camera collision.
- Generic glowing artifacts, rarity shown by color/glow alone, unskippable or co-op-freezing reveal, or icon/3D mismatch.
- Client-authoritative currency, prices, rewards, quest progress, artifact grants, or loot rolls; non-idempotent grants; `SetAsync` overwriting profiles; blocking `PlayerRemoving`/shutdown saves.
- Drop tables with undisclosed or mismatched odds, zero/negative weights, fake discounts, or pay-to-win framing without policy review.
- UI that rebuilds full lists per update, leaks connections, traps gamepad focus, uses sub-44 px touch targets, or bakes text into images.
- Spawning the whole 45-role roster, vague ownership ("art team"), or claiming Studio, device, multiplayer, or playtest results that were not run.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Diorama scale is instantly sold by anchors, lanes are avatar-relative, landmarks and objectives read from spawn |
| Palette | Dominant/secondary/accent roles with hex and one banned color across world, artifacts, UI, and VFX |
| Lighting | Key/fill/rim and practical budget explicit for small scale; emissive does micro detail; mobile fallback defined |
| Material | 3–6 families and texture/atlas approach for micro geometry; no per-part detail spam |
| Modeling | Blacksmith rig, artifacts, and props have scale in studs, budgets, construction method, and collision/proxy rules |
| Animation | Clip table with frames, contact markers, `Animator` playback, and procedural/rig handoff boundaries |
| VFX | Timed arcs, pooled effects, concurrency caps, sound-off/grayscale tells, reveal ceremony restraint |
| Level flow | Beat chart, spawn frame, lanes, cover, streams, and reset are explicit and avatar-relative |
| UI/2D | Full states, focus path, safe areas, pooled lists, localized fit, artifact parity, gate/touch targets |
| Performance | Budgets named per zone, hot-path allocation banned, measurement rows marked TUNE/UNTESTED honestly |
| Specificity | Contracts, tables, schemas, weights, frames, and knobs are concrete enough to build and test |
| Honesty | Static vs Studio vs device vs network vs playtest proof tiers are separated; gaps are listed |

## Pass bar

Apex Score ≥ 85, zero hard fails, and a reviewer could hand the build sheet, artifact specs, quest/economy/system contracts, UI contract, and QA matrix to a small team without inventing missing decisions or mistaking an untested claim for evidence.
