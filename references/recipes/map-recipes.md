# Map recipes

Concrete blockouts you can build in minutes. Coordinates are in studs, origin at the center of the play space, floor top at `y = 0`. Rotate the whole layout if the sun or the spawn direction demands it.

Every recipe assumes default movement: `WalkSpeed 16`, `JumpPower 50`, `Gravity 196.2`, jump height ~6.4 studs, comfortable gap 4–6.

## 1. Arena — 128 × 128, 8–12 players

**Beat chart:** spawn → choose lane → center fight → high ground → reset.

| Piece | Size (X, Y, Z) | Position (X, Y, Z) | Notes |
|---|---|---|---|
| Floor | 128, 1, 128 | 0, -0.5, 0 | anchored, concrete |
| Outer walls (×4) | 128, 24, 4 | 0, 12, ±64 / ±64, 12, 0 | dark metal |
| Corner spawns (×4) | 16, 1, 16 | ±48, 0.5, ±48 | one `SpawnLocation` each |
| Center platform | 32, 1, 32 | 0, 8, 0 | hero objective |
| Ramps (×4) | 12, 1, 24 | 0, 4, ±20 / ±20, 4, 0 | 4-stud rise over 24 |
| Cover blocks (×8) | 6, 4, 6 | ring at radius 28 | 4 tall = low cover; use 6–8 for full |
| Side high ground (×2) | 24, 1, 24 | ±40, 10, 0 | stairs on the back side |
| Lane markers (×2) | 12, 0.2, 40 | ±28, 0.1, 0 | accent trim, not collision |

**Lanes:** left lane between the west cover and the west high ground; right lane mirrored; center lane straight to the platform. Each lane has one piece of cover and one sightline break.

**Lighting:** golden hour from the west, `Atmosphere.Density 0.3`, a warm key and a cool fill. The center platform should be the brightest gameplay surface.

**Kit:** concrete floor, dark metal walls, painted steel cover, one accent color for the objective. 4 material families.

**Test:**

- [ ] Spawn to center in 6–10 s.
- [ ] Every lane has a cover-to-cover path.
- [ ] High ground is exposed from at least two angles.
- [ ] No spawn can see the enemy spawn directly.
- [ ] The center platform reads from every spawn.

## 2. Obby — 6 sections

**Beat chart:** learn jump → learn timing → learn moving platform → learn wall jump → learn memory → finish.

| Section | Pieces | Dimensions | Gap / timing |
|---|---|---|---|
| Start | platform | 24 × 1 × 24 | spawn |
| 1. Basic jumps | 5 platforms | 8 × 1 × 8 | 5-stud gaps |
| 2. Moving platform | 1 platform | 8 × 1 × 8 | travels 16 studs, 3 s cycle |
| 3. Wall jumps | 3 walls | 4 × 12 × 1 | 6-stud vertical gaps |
| 4. Disappearing | 6 platforms | 6 × 1 × 6 | 1.5 s on / 1.5 s off |
| 5. Beams | 3 beams | 2 × 1 × 16 | 6-stud gaps |
| 6. Finish | platform | 24 × 1 × 24 | checkpoint + reward |

- Checkpoint after each section; respawn at the last checkpoint.
- Kill zone at `y = -20` with a clear visual (void, lava, water).
- Introduce one mechanic per section. Never combine a new mechanic with a precision jump.
- The moving platform must be visible from the previous platform; its path should be readable before the player commits.
- Disappearing platforms need a 0.5 s warning before they vanish.

**Lighting:** bright, high-key, minimal fog. Readability beats mood in an obby.

**Test:**

- [ ] Every gap is possible at default movement.
- [ ] No jump requires a blind leap.
- [ ] Checkpoints are visible and unambiguous.
- [ ] The moving platform cannot crush or trap the player.
- [ ] The finish is visible from the last section.

## 3. Hub — 96 × 96

**Beat chart:** spawn → landmark → choose service → return.

| Piece | Size | Position | Notes |
|---|---|---|---|
| Plaza | 96 × 1 × 96 | 0, -0.5, 0 | stone |
| Landmark | 16 × 40 × 16 | 0, 0, 0 | statue/tower, visible everywhere |
| Spawn | 12 × 1 × 12 | 0, 0.5, 36 | facing the landmark |
| Shop | 16 × 10 × 12 | -30, 0, 10 | closest to spawn |
| Quest board | 8 × 8 × 2 | 20, 0, 24 | second closest |
| Portal | 10 × 14 × 2 | 30, 0, -10 | accent light |
| Leaderboard | 12 × 8 × 2 | -28, 0, -18 | readable from spawn |
| Seating / rest | 8 × 1 × 8 (×4) | ring at radius 24 | negative space |

- Put the most-used service closest to spawn. Do not make the player walk a maze to spend currency.
- Paths are 12 studs wide and lead to the landmark; the landmark is the wayfinding.
- Keep the center clear for social play and cosmetics.
- Decorations must not block the camera or the path.

**Lighting:** warm, soft, welcoming. One strong key, low fog, a bright landmark.

**Test:**

- [ ] Every service is visible from spawn or one turn away.
- [ ] The landmark is visible from every corner.
- [ ] No service is behind another service.
- [ ] The player can reach the shop in under 8 s.
- [ ] The center is not cluttered.

## 4. Dungeon — 4 rooms + boss

**Beat chart:** entrance → pressure room → rest → treasure → pressure → boss.

| Space | Size | Connection | Purpose |
|---|---|---|---|
| Entrance | 24 × 12 × 24 | corridor 10 × 12 | orient, no enemies |
| Room A | 32 × 14 × 32 | two doors | first fight, teach mechanic |
| Corridor | 10 × 12 × 24 | one bend | tension, sound |
| Room B | 32 × 14 × 32 | two doors + loop | puzzle/elite |
| Rest alcove | 16 × 10 × 16 | side door | heal, save, story |
| Treasure | 20 × 12 × 20 | locked door | reward, visible early |
| Room C | 40 × 16 × 40 | two doors | combined mechanic |
| Boss | 80 × 20 × 80 | one entrance | climax |

- Alternate pressure and rest. A dungeon that only pressures is exhausting.
- Show the treasure before it is reachable; the lock is the motivation.
- Add a shortcut from Room C back to the entrance after the first clear.
- Keep the critical path legible; use light and sound to pull the player.
- Boss room: clear center, cover at the edges, entrance at the south, no spawn-camping.

**Lighting:** dark but readable. Torches/emissive accents at decision points. The path is lit; the threat is shadowed.

**Test:**

- [ ] The player can always see the next door.
- [ ] The rest alcove is findable but not mandatory.
- [ ] The treasure is visible before it is reachable.
- [ ] The boss room has no safe corner that trivializes the fight.
- [ ] The loop/shortcut is clear after the first clear.

## 5. Boss arena — 96 × 96

**Beat chart:** enter → telegraph → dodge → punish → phase change → finish.

| Piece | Size | Position | Notes |
|---|---|---|---|
| Floor | 96 × 1 × 96 | 0, -0.5, 0 | octagon or circle |
| Outer wall | 96 × 24 × 4 (×4) | edges | arena boundary |
| Entrance | 12 × 14 × 4 | 0, 7, 48 | south |
| Pillars (×4) | 6 × 20 × 6 | ±30, 10, ±30 | break line of sight, not block camera |
| Edge cover (×4) | 8 × 5 × 4 | ±36, 2.5, 0 / 0, 2.5, ±36 | punish overuse |
| Center | clear | 0, 0, 0 | telegraph space |

- The center is for telegraphs; keep it clear.
- Cover at the edges, not the middle. The player should move, not camp.
- Every attack has a readable ground indicator and a safe zone.
- Phase change: clear the arena, reset position, change lighting/color.
- The entrance must not be a safe pocket.

**Lighting:** dramatic key, strong rim on the boss, dark edges. The ground telegraphs must be brighter than the floor.

**Test:**

- [ ] Every telegraph is readable from every angle.
- [ ] There is always a safe zone.
- [ ] The camera can frame the boss and the player.
- [ ] The arena boundary is clear; no invisible walls.
- [ ] Phase change does not disorient.

## 6. Battle royale POI — 160 × 160

**Beat chart:** drop → loot → rotate → fight → leave.

| Piece | Size | Position | Purpose |
|---|---|---|---|
| Ground | 160 × 1 × 160 | 0, -0.5, 0 | terrain/parts |
| Main building | 32 × 24 × 24 | 0, 0, 0 | landmark, 3 floors |
| Warehouse | 24 × 12 × 40 | -50, 0, 20 | loot, long sightline |
| Houses (×4) | 12 × 10 × 12 | ring at radius 45 | loot, cover |
| Water tower | 10 × 30 × 10 | 45, 0, -35 | landmark, high ground |
| Rotation paths | 12 wide | cross the POI | connect to the map |
| Cover clusters | 4 × 4 × 4 (×12) | paths and open areas | break sightlines |

- Three named sub-locations with distinct silhouettes.
- Loot density: high in the main building, medium in the warehouse, low in the houses.
- At least two rotation paths out, one exposed and one covered.
- High ground has a cost (ladder, open stairs, or a long climb).
- The POI must read from the air at 300+ studs.

**Lighting:** time of day consistent with the map. The POI should be recognizable by silhouette, not just color.

**Test:**

- [ ] The POI reads from the air.
- [ ] Every building has two exits.
- [ ] There is no single dominant camping spot.
- [ ] Rotation paths are clear.
- [ ] Streaming works at the map scale.

## 7. Tycoon plot — 48 × 48

**Beat chart:** buy dropper → conveyor → collector → upgrade → repeat.

| Piece | Size | Position | Notes |
|---|---|---|---|
| Plot | 48 × 1 × 48 | 0, -0.5, 0 | owned by one player |
| Dropper | 4 × 8 × 4 | 0, 4, -18 | visual source |
| Conveyor | 4 × 0.5 × 24 | 0, 1, 0 | direction clear |
| Collector | 8 × 4 × 8 | 0, 2, 18 | feedback, count-up |
| Upgrade pads (×6) | 6 × 1 × 6 | grid at the side | cost + effect |
| Walls | 48 × 8 × 2 | edges | ownership |
| Sign | 8 × 4 × 1 | entrance | player name |

- The loop must be readable from the spawn: source → path → reward → upgrade.
- Upgrades should visibly change the plot (height, color, new props), not just numbers.
- Keep the conveyor clear of decorations.
- The camera should frame the plot, not the neighbor's.

**Lighting:** bright, cheerful, readable. One accent per upgrade tier.

**Test:**

- [ ] The player understands the loop in under 10 s.
- [ ] Every upgrade has a visible change.
- [ ] The conveyor is never blocked.
- [ ] The plot reads from the hub.
- [ ] The sign is legible at 20 studs.

## 8. Horror house — 24 × 24 rooms

**Beat chart:** safe room → corridor → scare → puzzle → chase → exit.

| Space | Size | Notes |
|---|---|---|
| Safe room | 16 × 10 × 16 | save, heal, clear exit |
| Corridor | 6–8 wide × 24 long | one turn, one light |
| Room A | 24 × 10 × 24 | first scare, false exit |
| Room B | 24 × 10 × 24 | puzzle, sound cue |
| Chase corridor | 8 wide × 40 long | no dead ends |
| Exit | 16 × 10 × 16 | visible goal |

- Darkness is a tool, but the path must remain readable. Use pools of light, not uniform black.
- Sound does the heavy lifting: footsteps, creaks, breathing.
- One scare per room, max. Overlapping scares cancel each other.
- Safe rooms are consistent and legible; the player must recognize safety.
- No unfair instant deaths; telegraph the threat.

**Lighting:** low key, high contrast, warm safe rooms, cold corridors.

**Test:**

- [ ] The player can always find the next door.
- [ ] The safe room is unmistakable.
- [ ] The chase has no dead end.
- [ ] Scares are spaced, not stacked.
- [ ] The exit is visible before the final chase.
