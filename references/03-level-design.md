# 03 — Level design and map building

A Roblox map is not a backdrop. It is the **board** the game is played on. It decides where fights happen, how long traversal takes, what the player can see, and what they will remember.

This reference covers blockout, metrics, composition, gameplay grammar, lighting integration, modular kits, terrain, streaming, and QA.

## 1. The map contract

```text
Fantasy:      why this place exists in the world
Verb:         what the player does most here
Beat chart:   spawn → orientation → decision → fight → reward → exit
Players:      solo / co-op / 8–12 / 20–32
Camera:       first person / third person / top-down
Target time:  session length and loop length
Landmark:     the one thing visible from everywhere
Palette:      dominant / secondary / accent, per zone
Budget:       parts, materials, textures, lights, streaming
```

A map without a beat chart is a decoration. A map without a landmark is a maze.

## 2. Metrics that matter

Roblox units are **studs**. Use them consistently.

### 2.1 Scale

| Thing | Size |
|---|---|
| Avatar height | ~5 studs (R15, default) |
| Avatar width | ~2 studs |
| Eye height | ~4.5 studs |
| Door | 8–10 wide × 10–12 tall |
| Corridor | 8–12 wide (2–3 players) |
| Chokepoint | 6–8 wide |
| Ceiling (combat) | 12–18 |
| Cover (low) | 4–5 tall |
| Cover (full) | 6–8 tall |
| Step / curb | ≤ 1 stud |
| Ledge (climbable) | ≤ 6 studs |
| 1 meter | ~3.57 studs (1 stud ≈ 0.28 m) |

### 2.2 Movement

Defaults: `WalkSpeed = 16` studs/s, `JumpPower = 50`, `Gravity = 196.2`.

- Jump height: `v² / (2g)` = 50² / 392.4 ≈ **6.4 studs**.
- Airtime: `2v / g` ≈ **0.51 s**.
- Horizontal jump at walk speed: ~**8.1 studs**.
- Comfortable gap: **4–6 studs**.
- Expert gap: **7–8 studs**.
- Gap > 8 studs needs a sprint, jump boost, or a visible assist.

If you change `JumpPower`, `Gravity`, or `WalkSpeed`, recompute every gap. A map tuned for default movement breaks the moment someone adds a sprint.

### 2.3 Time

- Spawn → first decision: 3–6 s.
- Spawn → first fight: 8–15 s.
- Traversal loop: 60–90 s.
- Boss run-back: ≤ 30 s, or add a checkpoint.
- Sightline: 80–150 studs for readable combat; longer for vistas, not fights.

## 3. Blockout

### 3.1 Macro

1. Place the spawn.
2. Place the **landmark** and the **exit/goal**.
3. Draw the **critical path** with the fewest turns that still create decisions.
4. Add one **loop** and one **shortcut**.
5. Mark the **arenas**, **chokepoints**, and **reward rooms**.
6. Block the **threat reveal** — the moment the player first sees the enemy/boss.

Use 4-stud grid parts, one neutral material, no detail. If the layout is not fun in grey, art will not save it.

### 3.2 Meso

- Add cover, elevation, and flank routes.
- Add affordances: climbable ledges, breakable walls, ziplines, doors.
- Add negative space: courtyards, plazas, gaps.
- Add the **three lanes**: safe/slow, risky/fast, secret/reward.
- Test every jump at default movement.

### 3.3 Micro

- Trim, panels, seams, decals, props.
- Material families per zone.
- Lighting and atmosphere.
- Set dressing that supports the story, not random clutter.

Micro is last. If you start here, you will polish a bad layout.

## 4. Composition

### 4.1 The spawn frame

The first frame must answer:

- Where am I?
- What is the goal?
- What is the threat?
- What is the tone?

Put the landmark in view, the path under the player's feet, and one strong color accent on the objective. Do not open on a wall, a menu, or a 30-second cinematic.

### 4.2 Landmarks

A landmark is navigation, mood, and memory in one object. It needs:

- A unique silhouette.
- Height above the local geometry.
- A distinct material/color/light.
- A relationship to the path (visible from most of the map).

Examples: a broken clock tower, a giant tree, a crashed ship, a glowing reactor, a statue, a waterfall.

### 4.3 Sightlines

- **Hero vista** — a long, beautiful view at spawn or a checkpoint. No gameplay.
- **Threat reveal** — a sightline that shows the enemy before it can hit.
- **Combat sightline** — 30–80 studs; long enough to aim, short enough to read.
- **Occlusion** — corners, pillars, fog, and elevation to break line of sight.
- **Backline** — a route that lets ranged players contribute without standing in the open.

If every fight happens in a straight hallway, the map has one idea.

### 4.4 Leading lines

Use paths, rails, light strips, water, cables, and roof edges to point at the objective. A strong leading line is worth more than a quest marker.

### 4.5 Negative space

Leave room to breathe. A plaza with one statue reads better than a plaza with twenty crates. Negative space also gives combat room to breathe and makes effects readable.

## 5. Gameplay grammar

### 5.1 Arenas

- 96–128 studs across for 8–12 players.
- 160–200 studs for 20–32.
- 2–3 entrances, not one (unless it is a deliberate chokepoint).
- High ground with a cost (exposed, slow to reach, or contested).
- Cover that creates decisions, not just walls.
- A center feature that anchors the fight.

### 5.2 Lanes

- **Safe lane** — longer, more cover, lower reward.
- **Fast lane** — exposed, high skill, flanking.
- **Secret lane** — hidden, requires a jump/ability, high reward.

Three lanes give players agency. One lane gives them a queue.

### 5.3 Chokepoints

A chokepoint is a deliberate compression of space. Use it to:

- Create a defendable position.
- Force a decision (fight or find a flank).
- Frame a boss entrance.

Do not put the only path through a chokepoint unless the fight is designed around it.

### 5.4 Verticality

- 8–16 studs per layer.
- Every high ground needs a way up and a way down.
- Falling should be a consequence, not a death sentence (unless the fantasy says so).
- Vertical spaces need clear silhouettes from below; do not hide the path on the ceiling.

### 5.5 Affordances

The player should know what is interactable without text:

- **Climbable** — ledge height, trim, color, handhold shapes.
- **Breakable** — cracks, different material, highlight on aim.
- **Dangerous** — spikes, red/black stripes, heat shimmer, edge wear.
- **Interactive** — accent color, `ProximityPrompt`, subtle pulse.
- **Locked** — different material, no prompt until unlocked, clear keyhole/icon.

Affordance consistency is more important than realism. If red means danger, never use red for a friendly button.

## 6. Map archetypes

### 6.1 Arena / battleground

- Symmetrical or mirrored for fairness.
- 3 lanes, center objective, two flank routes.
- Spawns with 2 exits and protection.
- Verticality at the edges, not the center (center should be readable).

### 6.2 Obby

- Every jump is a readable silhouette.
- Introduce one mechanic at a time; combine later.
- Checkpoints every 20–40 s of challenge.
- Forgiving respawn; the fun is the retry, not the walk back.
- Kill zones are clearly marked; no invisible death.

### 6.3 Hub

- The landmark is the social center.
- Services are arranged by frequency of use, not alphabetically.
- Keep walking short; put the most-used vendor closest to spawn.
- Sightlines to every service; no maze.
- Decorations should not block the path or the camera.

### 6.4 Open world

- A ring road or a spine with branches.
- Landmarks as waypoints.
- Content density near the path; emptiness at the edges is fine if it is beautiful.
- Streaming and LOD are mandatory.
- Fast travel or mounts to respect the player's time.

### 6.5 Dungeon

- A critical path with one loop back to the entrance.
- Rooms alternate pressure and rest.
- Treasure visible before it is reachable.
- A shortcut unlocks after the first completion.
- Boss room has a clear entrance, arena, and exit.

### 6.6 Tycoon / simulation

- The plot is the stage; readability of progression is the art.
- Use color and height to show tier upgrades.
- Keep the player's camera on the action; avoid clutter between camera and plot.
- Decorations should not obscure the conveyor/economy flow.

### 6.7 Battle royale

- Drop zones with different risk/reward.
- Named locations with a strong silhouette.
- Rotation paths between zones.
- Final circles need cover, elevation, and a reason to fight.
- Streaming and LOD are non-negotiable.

### 6.8 Horror

- Sightlines are a resource; take them away.
- Sound and light do the work; the monster is rare.
- Safe rooms are legible and consistent.
- Do not rely on jumpscares; build dread with pacing.

## 7. Lighting the map

Lighting is part of level design, not a post-process.

- Light the **path**, shadow the **threat**.
- Use warm light for safety/objectives, cool light for distance/mystery.
- Put a light source at every decision point so the player's eye goes there.
- Keep gameplay-critical edges above the shadow floor. If the player cannot see the ledge, the lighting is wrong.
- Use fog/atmosphere to create depth and hide the map edge, not to hide bad geometry.
- Interiors need a different exposure/mood from exteriors; transition through a threshold (door, cave mouth, tunnel).
- Test on a phone at low brightness. A scene that only reads on a calibrated monitor is not shippable.

## 8. Modular kits

A kit is a set of reusable pieces with a shared grid and language.

### 8.1 Grid

- 4 studs for architecture; 1 stud for props.
- Snap pivots to the grid and to the base.
- Use a standard wall height (12 or 16 studs) and a standard floor thickness (1 or 2).
- Keep a consistent trim depth (0.25–0.5 studs).

### 8.2 Kit contents

- Floors, walls, corners, doorframes, windows.
- Stairs, ramps, railings, ledges.
- Trim pieces, pipes, vents, signage.
- 3–5 hero props and 10–20 small set-dressing props.
- Decals: signs, posters, stains, cracks, arrows.

### 8.3 Naming

```text
SM_Env_Wall_12x16_A
SM_Env_Floor_8x8_A
SM_Env_Stair_4x4
SM_Prop_Crate_Med_A
DEC_Env_Sign_Arrow
```

Prefix by type (`SM_`, `DEC_`, `FX_`, `UI_`), then zone, then piece, then variant. A consistent naming scheme is a love letter to the next developer.

### 8.4 Material families

Pick 3–6 per zone. Example industrial: concrete, rusted metal, painted steel, wet asphalt, safety yellow. Everything else needs a story reason.

## 9. Terrain

Use terrain for:

- Organic ground, cliffs, caves, hills.
- Large-scale water.
- Areas where the player should feel the ground's shape.

Use parts for:

- Architecture, props, anything with a hard edge.
- Gameplay-critical platforms (precise collision).
- Modular kits.

Terrain tips:

- Voxel resolution is ~4 studs; do not expect sharp detail.
- Use `Terrain:FillBlock`, `FillBall`, `FillCylinder`, `FillWedge` for scripted generation.
- `Terrain:ReplaceMaterial` for blending.
- Set `WaterColor`, `WaterTransparency`, `WaterWaveSize`, `WaterWaveSpeed` deliberately.
- Test collision on slopes; terrain can create invisible ledges.
- Terrain is not free; large voxel counts cost memory and load time.

## 10. Streaming

For large maps, enable `Workspace.StreamingEnabled = true`.

- `StreamingTargetRadius`: 512–1024 studs (larger for open world, smaller for dense arenas).
- `StreamingMinRadius`: 64–128 studs.
- `ModelStreamingMode`:
  - `Default` for most models.
  - `Atomic` for models that must arrive together.
  - `Persistent` for models that must always exist (shop, lobby, quest object).
  - `Nonatomic` for large models that can stream piece by piece.
- Set model pivots at the base, not the center, so streaming and placement behave.
- Do not hold references to parts that may stream out; re-find them or use tags.
- Test in Studio with streaming enabled and a simulated slow connection.

## 11. Map QA

- [ ] Spawn frame answers where/goal/threat/tone.
- [ ] One landmark visible from most of the map.
- [ ] Every jump is possible at default movement.
- [ ] No invisible walls or stuck spots.
- [ ] Corridors are at least 8 studs wide where combat happens.
- [ ] Cover creates decisions, not clutter.
- [ ] At least two routes through every major space (unless deliberately linear).
- [ ] High ground has a cost and a counter.
- [ ] The path is readable without UI.
- [ ] Lighting reveals gameplay-critical edges.
- [ ] Materials are limited to 3–6 families per zone.
- [ ] The map holds 60 FPS on the target device.
- [ ] Streaming works; no missing parts on join.
- [ ] A first-time player reaches the first fight in under 15 s without guidance.
- [ ] The weakest 10% of props have been deleted.
