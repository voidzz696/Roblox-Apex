# 21 — Pets and companions

A pet is a small character with a large job: it has to sell the fantasy of companionship, communicate rarity in one glance, and cost almost nothing while ten of them follow the player. Most pet systems fail on the last point. They give every pet a `Humanoid`, a physics body, and a full animation graph, then wonder why a phone drops frames in the hub.

This reference covers pet archetypes, scale, rig choice, follow math, animation, rarity, VFX, collection UI, and the performance discipline that lets a pet system scale.

## 1. The pet contract

```text
Role:        cosmetic / combat / utility / mount / collectible
Scale:       studs, next to a 5-stud avatar
Silhouette:  the one shape at 20–40 studs
Rig:         AnimationController / Humanoid / custom / none
Follow:      formation, radius, height, catch-up, update rate
Animation:   idle, move, rare, equip; frames at 30 fps
VFX:         trail / aura / hatch; budget per pet
Rarity:      tier, color + shape + sound (never color alone)
UI:          collection slot, preview, badge, equip state
Budget:      tris, texture, tracks, visible cap, update rate
```

A pet that cannot be identified at 64 px is a particle with a name.

## 2. Archetypes and silhouette

| Archetype | Motion | Silhouette | Use |
|---|---|---|---|
| Orbiter | circles the player at chest height | sphere, ring, star | simple cosmetic |
| Follower | trails behind at ground height | big head + small body | creature/animal |
| Shoulder | perches on a shoulder | compact, upright | bird, imp, mascot |
| Flyer | hovers with wing beats | wide wings, narrow body | dragon, fairy |
| Ground | walks/hops with a gait | low, wide, four legs | dog, slime, turtle |
| Swarm | many small units | tiny identical shapes | bees, spirits |

Rules:

- **One archetype per pet.** A pet that orbits, walks, and perches is three pets fighting for one slot.
- The outline must survive at 20 studs. A 3-stud pet is 15% of a 20-stud camera distance; detail is gone.
- Head **40–50%** of height, body block, one feature (horn, fin, crown, tail). That is a pet.
- Shape language: round = friendly, wedge = fast, block = heavy. Do not mix all three in one family.

## 3. Rig choice: do not give every pet a Humanoid

| Rig | Cost | Use |
|---|---|---|
| `AnimationController` + `Animator` | low | cosmetic pets, no health, no pathfinding |
| `Humanoid` | high | pets that take damage, pathfind, or use humanoid state |
| Custom rigid parts | low | blocky/voxel pets, 2–6 joints |
| Single mesh + bob | lowest | orbs, spirits, icons in the world |

- A cosmetic pet needs an **`AnimationController`**, an **`Animator`**, and one to three `AnimationTrack`s. It does not need a `Humanoid`, a health bar, or a state machine.
- A `Humanoid` per pet is expensive: physics, state transitions, and replication. Ten humanoid pets is a crowd simulation. Use it only when the pet fights or takes damage.
- Rigid voxel pets use `Motor6D`; do not skin them. See `references/20-voxel-and-blocky-art.md`.
- Keep the pet's parts **anchored** or welded to an anchored root and move the model with `Model:PivotTo`. Do not let ten pets run physics.

## 4. Follow behavior

The follow is a presentation system, not a physics system.

```text
Formation:   ring behind the player, 3.5–5 stud radius, 1–2 stud height
Slots:       one per visible pet; assign on equip, not per frame
Smoothing:   exponential lerp, factor 6–10
Catch-up:    teleport if farther than 20–30 studs
Update:      60 Hz hero pet, 15–30 Hz supporting pets
Collision:   off; CanQuery off; CanTouch off
```

- Compute the target in **owner space** so the formation turns with the character: `ownerRoot.CFrame:PointToWorldSpace(offset)`.
- Use `1 - math.exp(-lerp * dt)` for frame-rate-independent smoothing. A raw `CFrame:Lerp(target, 0.2)` is slower at 30 fps than at 60 fps.
- Add a small sine bob so a hovering pet does not look welded to the air.
- Catch-up teleport prevents a pet from being lost after a respawn or a fast travel.
- Assign each pet a **slot index and a slot count**; do not let every pet chase the same point.
- The full implementation is `patterns/PetFollower.luau`. It updates at a capped rate, reuses no per-frame instances, and does not require a `Humanoid`.

### 4.1 Formation math

For `n` pets and slot `i` (1-based):

```text
angle = ((i - 1) / n) * 2π + π
offset = (cos(angle) * radius, height, sin(angle) * radius)
```

The `+ π` puts the first pet behind the player instead of in front of the camera. For a shoulder pet, replace the ring with a fixed attachment offset and skip the formation.

## 5. Animation and VFX

A pet has four clips, not fourteen:

| Clip | Length | Notes |
|---|---|---|
| Idle | 1.2–2.4 s loop | breath, bob, blink, tail sway |
| Move | 0.4–0.8 s loop | hop, flap, or walk; phase-offset per pet |
| Rare / celebrate | 1.0–1.8 s one-shot | hatch, level-up, equip |
| Equip / unequip | 0.2–0.4 s | scale in, sparkle, sound |

- Phase-offset the idle and move loops per pet so a group does not pulse in unison. Use `AnimationTrack.TimePosition` or a random start offset.
- A pet's VFX is **one trail or one aura**, not both. Ten pets with two effects each is a particle screen.
- Hatch: 0.8–1.4 s anticipation, 0.2 s burst, 0.6 s settle. The rarity reveal is a shape + color + sound moment, not a paragraph.
- Trail budget: 20–40 particles per pet, one emitter. Aura: 10–20. No per-frame `Instance.new`.

## 6. Rarity and variants

Rarity is a language, and color is only one channel.

| Tier | Color role | Shape cue | Sound cue |
|---|---|---|---|
| Common | neutral gray | plain frame | soft tick |
| Uncommon | green | single notch | short chime |
| Rare | blue | double notch | two-note chime |
| Epic | purple | corner cut | rising arpeggio |
| Legendary | orange/gold | crown/star | full sting |
| Mythic | red/white | animated frame | unique sting |

- Pair every tier with a **frame shape**, a **label**, and a **sound**. A colorblind player must still read the tier.
- A variant is a silhouette or material change, not a hue shift. Twenty recolors of one mesh is a spreadsheet, not a collection.
- Variant matrix: base mesh × 2–3 silhouette variants × 3–5 material families × 1–2 VFX. Keep the matrix small enough to author.
- Do not put the rarity color on the pet's body if the body color is the pet's identity. Put it on the frame, the aura, and the badge.

## 7. Collection UI

- Grid cell: **96–128 px** on phone, **128–160 px** on PC. Icon plus name, rarity frame, and owned/equipped state.
- Show a **3D preview** in a `ViewportFrame` for the selected pet; clone the model, use a neutral camera, and disable scripts.
- Sort by rarity, then name, then acquisition. Do not sort by internal id.
- Equip slots are explicit: 1–4 slots, drag or tap, with a clear "equipped" state.
- Empty state, loading state, locked state, and max-owned state are part of the design, not an afterthought.
- A collection of 100 pets needs search/filter, not one long scroll.

## 8. Performance budgets

| Budget | Mobile | PC |
|---|---|---|
| Visible pets | 6–10 | 12–20 |
| Triangles per pet | 200–1,500 | 500–3,000 |
| Texture per pet | 128–256 | 256–512 |
| Animation tracks per pet | 1–2 | 2–3 |
| Update rate | 15–30 Hz | 30–60 Hz |
| Trail particles per pet | 20–40 | 40–80 |

- Cap visible pets and fade or hide the rest. A collection is not a parade.
- Disable animation and VFX on pets behind the camera or beyond 60 studs.
- Pool trails and hatch effects; do not create a `Trail` per equip.
- Measure with the full visible cap in the busiest hub, not one pet in an empty baseplate.

## 9. Rig and runtime budget math

Budget per pet, then multiply by the visible cap; a single pet that "seems fine" says nothing about ten.

| Rig choice | What runs per pet | Cost shape | Use when |
|---|---|---|---|
| Single mesh + bob | one anchored mesh, one or two tweens/updates | lowest | orbs, spirits, floating mascots |
| Custom rigid parts | 2–6 anchored/welded parts + 4–8 `Motor6D` joints | low | voxel/blocky pets, stylized birds |
| `AnimationController` + `Animator` | controller, 1–3 tracks, no humanoid physics | medium | cosmetic creatures with real clips |
| `Humanoid` | humanoid state, physics assembly, replication, multiple tracks | highest | combat pets that take damage or pathfind |

**Worked budget — 10 visible pets on a phone hub (HEURISTIC starting caps):**

```text
Triangles:      10 x 800 tris = 8,000 tris visible
Textures:       10 x 256 px sprite/atlas = 10 small textures (or one shared atlas)
Animation:      up to 10 x 2 tracks = 20 tracks; cap track weight on far pets
Particles:      10 x 1 trail x 30 live = 300 live particles peak
Follow updates: 10 pets x 15 Hz = 150 target/smoothing updates per second (not per frame)
Lights:         0 per pet unless a single pooled accent; never one PointLight per pet
Physics bodies: 0 for cosmetic pets (anchored/welded + PivotTo)
```

Rules:

- Multiply before approving: `perPetCost × visibleCap + playerBudget` must fit the target-device frame budget.
- At distance, drop animation/VFX first, then hide the pet mesh; the collection remains in the UI.
- "10 pets at 30 Hz = 300 updates/s" is fine only when each update is arithmetic on transforms, not a pathfinding call or `Humanoid:MoveTo`.
- Measure with the full cap in the busiest hub, using the lowest target phone; one pet on a baseplate is not evidence.

## 10. Server ownership and equip contract

Pets are a value-bearing collection: ownership, equip, hatch, trade, and duplicate conversion are server-owned. The client only sends intent and renders the resulting state.

```text
Data (profile):     owned = { [petId] = { count, variant, firstAcquiredAt } }
                    equipped = { [slot] = petUid }   -- 1..equippedCap
                    pity / hatch counters (server-owned)
Messages:
  equip.request     client -> server   { requestId, petUid, slot }
  equip.result      server -> client   { requestId, ok, reason?, equipped }
  party.update      server -> clients  { playerId, slots = { petId, variant } }  -- cosmetic read model
  hatch.request     client -> server   { requestId, eggId }                       -- server rolls + persists
  hatch.result      server -> client   { requestId, ok, reason?, petId, variant, duplicateConverted }
```

**Worked equip flow:**

1. Client sends `equip.request` with requestId, petUid, slot.
2. Server rate-limits per player, validates types/bounds, checks the pet is owned and not already equipped in another slot, and checks slot cap.
3. Server persists the new `equipped` snapshot with the requestId receipt; only after persistence succeeds does it acknowledge `ok = true`.
4. Server updates the replicated read model; the client binds follow slots from the authoritative list and plays equip VFX.
5. Duplicate/replayed requestId returns the cached result without a second mutation; bad requests change nothing and return a reason code.

**Recovery rules:**

- Rejoin: server loads `equipped`, drops any uid no longer owned, compacts slots, and sends the corrected list.
- Death/respawn: pets are cosmetic; they follow the respawned root and catch up by teleport beyond the catch-up distance; no pet state is lost.
- Trade/delete: reject while equipped or unequip server-side first; never leave a dangling uid in `equipped`.
- Other players see only the compact read model; client cannot grant or mutate ownership.

## 11. Follow math worked examples

Using the ring formula from section 4.1, with `radius = 4`, `height = 1.5`, local offset `(x, height, z)`:

| n | Slot 1 | Slot 2 | Slot 3 | Slot 4 |
|---|---|---|---|---|
| 3 | (-4, 1.5, 0) | (2, 1.5, -3.46) | (2, 1.5, 3.46) | — |
| 4 | (-4, 1.5, 0) | (0, 1.5, -4) | (4, 1.5, 0) | (0, 1.5, 4) |

The `+π` offset places slot 1 directly behind the owner, keeping pets out of the camera's forward view. For a shoulder pet, use a fixed local offset (for example `(0.8, 1.2, -0.2)` relative to the torso root) and skip slot assignment.

**Smoothing check:** target rate-independent alpha `1 - exp(-lerp * dt)` with `lerp = 8` gives about `0.125` at 60 Hz and `0.234` at 30 Hz. A raw fixed fraction of `0.2` per frame converges faster at 60 Hz than at 30 Hz, which makes the pet trail differently across devices. Test both frame rates and a 150 ms hitch; the pet should close the gap without orbiting or overshooting.

**Formation anti-patterns:**

- Assigning slots by iteration order each frame makes pets swap places when one is hidden by distance. Assign slots on equip and store slot index.
- Recomputing `ownerRoot.CFrame` per pet is fine, but doing it before the root updates lags by a frame; read it in the same update step after the character moves.
- Lerping `CFrame` with a fixed position jump while the owner teleports produces a smear across the map; check distance first and teleport beyond the catch-up threshold.

## 12. Hatch and reveal ceremony

A hatch is a reward moment, not a slot machine with extra steps. It must be skippable, honest, and readable with sound off and reduced motion.

| Time (s) | Beat | What happens | Skip / accessibility |
|---|---|---|---|
| 0.0–0.8 | Anticipation | egg wobbles, seam glows, rising tone, hold input optional | skip button visible from 0.0; reduced motion swaps shake for glow pulse |
| 0.8–1.4 | Build | light bands, particle draw-in, camera push capped at 10–15% FOV or none | captions name the rarity cue; no screen-filling flash |
| 1.4–1.6 | Burst | 0.2 s flash/particle burst, hatched pet silhouette appears | flash ≤ 2 frames; sound layers align to burst |
| 1.6–2.2 | Settle / reveal | pet plays rare/celebrate clip; rarity frame + shape + label + sound; stat/behavior line shown | reveal card remains until dismissed or auto-continues after 1.5 s |
| 2.2+ | Claim | server persists grant before the reveal claims success; duplicate converts per rule | claim button focusable; rerun gives no second grant |

- The result is determined by the server roller before the animation starts; the ceremony must not imply odds, re-roll, or timing that affect the outcome.
- Duplicate conversion is stated before the hatch, persisted with the grant, and shown in the result.
- If the hatch request fails or times out, show a pending/error state with retry that is idempotent by requestId; never display a pet that was not granted.
- Co-op: other players see a compact broadcast (name/rarity cue) or nothing; never replicate full ceremony VFX to everyone.

## 13. Collection UI and scale

| State | What the slot shows | Interaction |
|---|---|---|
| Locked/unknown | silhouette, name placeholder, source hint | inspect only; no equip |
| Owned | icon/preview, name, rarity frame + label, count | select, inspect, equip |
| Equipped | owned state + "Equipped" badge and slot number | unequip or swap |
| Loading | skeleton slot, no flicker on refresh | disabled until page ready |
| Error | retry affordance with reason code | retry |

- A collection of 100–300 pets needs search, rarity/owned filters, and paged or pooled scrolling; do not build 300 `ImageLabel`s at open.
- Use a `ViewportFrame` preview for the selected pet: clone a display-only rig, neutral camera, no scripts, fixed 3/4 angle, and `Pixelated` sampling for voxel art.
- Equip errors (full slots, not owned, stale uid) must surface next to the slot with the reason and a recovery action, not a silent no-op.
- Keyboard/gamepad focus follows grid order; opening a detail panel restores focus to the slot on close.
- Test the full collection state at phone width with 1.5–2× localization expansion; truncated pet names are a layout bug.

## 14. Failure patterns and fixes

| Pattern | Symptom | Real cause | Fix | Test |
|---|---|---|---|---|
| Humanoid swarm | hub frame drops with 10 pets | Humanoid physics/state per cosmetic pet | `AnimationController` or rigid parts; anchored/welded | 10-pet hub frame time |
| Teleport lag | pets drag across map | smooth lerp across large gaps | catch-up teleport threshold | fast travel + respawn |
| Slot blob | pets overlap into one shape | every pet chases same point | slot assignment on equip | 4-pet screenshot |
| Walk-phase sync | all pets pulse in unison | shared start at time 0 | random phase offset per pet | 10 s recording |
| Re-color collection | pets feel cheap | variants only hue-shifted | silhouette/material variant matrix | 64 px lineup |
| Rarity by color | colorblind players cannot read tier | frame shape/label/sound missing | add frame + label + sound | grayscale + muted |
| Double grant on replay | duplicate hatch awards twice | client retry without idempotency | requestId receipt + server roll before ceremony | replay + rejoin |
| Pet lost on rejoin | equipped pets vanish | only client stored equip state | server profile + load reconciliation | rejoin test |
| Particle wall | 10 auras flood screen | two VFX per pet, unpooled | one pooled trail or aura; distance cull | 10-pet combat capture |
| Ceremony spam | players skip every hatch | unskippable, long ceremony | skip from 0.0 s; 1.5–2.2 s default | second-hatch timing |
| Client-trusted equip | exploit equips unowned pets | client read model treated as truth | server ownership check + read-only broadcast | forged remote test |
| Unreadable tiny pet | pet reads as noise | detail below 0.2 studs / head too small | 40–50% head, one silhouette feature | 64 px and 20 studs |

## 15. QA checklist

- [ ] The pet reads at 64 px and at 20 studs in grayscale.
- [ ] Head is 40–50% of height; one silhouette feature.
- [ ] Cosmetic pets use `AnimationController` or rigid parts, not `Humanoid`.
- [ ] Pet parts are anchored or welded; no physics per pet.
- [ ] Formation slots are assigned on equip; pets do not stack on one point.
- [ ] Follow is frame-rate independent and catches up after respawn/teleport.
- [ ] Idle/move loops are phase-offset across pets.
- [ ] One trail or one aura per pet, pooled.
- [ ] Rarity uses color + shape + label + sound.
- [ ] Visible pet cap is enforced and budget math is shown.
- [ ] Equip/hatch are server-authoritative, rate-limited, persisted before ack, and idempotent on replay.
- [ ] Collection UI has empty, loading, locked, error, max-owned, and focused states; 100+ items are searchable/paged.
- [ ] Hatch reveal has anticipation, burst, and settle, with skip from the start and sound-off/reduced-motion paths.
- [ ] Full visible cap tested on the lowest target phone (or marked UNTESTED).

A pet system is a collection, a parade, and a performance test at the same time. Design for all three.
