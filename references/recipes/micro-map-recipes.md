# Micro-map recipes

Concrete micro-scale layouts in studs. Origin is the center of the play space; floor/table top is `y = 0`. All assume default movement (`WalkSpeed 16`, `JumpPower 50`, `Gravity 196.2`, jump height ~6.4 studs, comfortable gap 4–6 studs) and a 5-stud avatar roughly 2 studs wide. See `references/29-micro-stud-maps.md` for mode definitions and collision rules.

Build with named collision proxies and non-query/non-touch decoration. Every budget below is a starting target (`TUNE` on the lowest phone).

## 1. Tabletop Diorama Arena — 64 × 64, 8–12 players

**Mode:** diorama (full-size avatar, miniature world). **Grid:** 0.25 trim, 0.5 props, 1 architecture, 2 background. **Beat chart:** spawn on book corner → choose lane → contest chessboard → leap cover to book stack → reset.

| Piece | Size (X, Y, Z) | Position (X, Y, Z) | Notes |
|---|---|---|---|
| Table surface | 64, 1, 64 | 0, -0.5, 0 | anchored; warm wood |
| Safety lip (N/S) | 64, 2, 2 | 0, 1, ±32 | boundary, visible |
| Safety lip (E/W) | 2, 2, 60 | ±31, 1, 0 | boundary, visible |
| Spawn pads (×4) | 8, 0.2, 8 | ±22, 0.1, ±22 | `SpawnLocation` on each |
| Center chessboard | 16, 0.4, 16 | 0, 0.2, 0 | objective surface, top y = 0.4 |
| Miniature houses (×4) | 6, 4, 6 | ±18, 2, ±18 | 3–6 proxy boxes each; roofs/decor non-query |
| Book stacks (×2) | 8, 2, 8 | ±22, 1, 0 | top y = 2; jumpable high ground |
| Toy cover blocks (×8) | 3, 2.5, 3 | ±12, 1.25, ±5 and ±5, 1.25, ±12 | waist-high cover |
| Giant pencil landmark | 4, 28, 4 | 26, 14, -26 | outside lanes, reads from every spawn |
| Lamp fixture | 6, 16, 6 | -26, 8, 26 | prop + 1 practical light |

- **Lanes:** center platform edge is at ±8; toy cover sits ~2.5 studs off the platform edge; outer lanes between toy cover and houses are ~8 studs; house-to-table-lip route is 6+ studs.
- **Landmark:** the pencil and lamp bracket the tabletop and sell the scale.
- **Lighting:** warm desk-lamp key from the southwest, cool fill from the room, one emissive chessboard accent; ≤ 8 live lights total (desktop); drop to 4 on mobile.
- **Kit:** table wood, painted toy roofs, paper/cardboard board, metal pencil. Four material families.
- **Budget:** ≤ 60 unique meshes, ≤ 24 collision proxies, ≤ 150 non-decor collision parts, 1–4 meshes per house.

**Test:**

- [ ] Spawn to center in 6–10 s; every lane has cover-to-cover path.
- [ ] All gaps between houses/books allow a 2-stud-wide avatar; combat lanes ≥ 8 studs.
- [ ] Book stacks are reachable at default jump height and are not spawn-camping perches.
- [ ] Decorative roofs/windows/weathervanes do not snag movement or camera.
- [ ] Pencil/lamp read from every spawn; chessboard accent is the brightest gameplay surface.
- [ ] Every toy/house proxy matches visible collision; no invisible walls.

## 2. Tiny Village Defense — 96 × 96, 4-player co-op

**Mode:** diorama. **Grid:** 0.5 props, 1 modules, 2 background. **Beat chart:** spawn at village green → read three gates → hold lane → repair/heart beat → elite wave → reward.

| Piece | Size (X, Y, Z) | Position (X, Y, Z) | Notes |
|---|---|---|---|
| Table surface | 96, 1, 96 | 0, -0.5, 0 | anchored |
| Boundary lip (×4) | 96, 2, 2 / 2, 2, 92 | edges | visible boundary |
| Heart crystal plinth | 8, 2, 8 | 0, 1, 0 | top y = 2; objective proxy |
| Heart crystal visual | 3, 6, 3 | 0, 5, 0 | non-colliding, emissive accent |
| Village spawn pad | 8, 0.2, 8 | 0, 0.1, 18 | player `SpawnLocation` |
| Enemy gates (×3) | 10, 0.2, 10 | -40, 0.1, 0; 20, 0.1, 35; 20, 0.1, -35 | wave entry markers |
| Lane strips (×3) | 10, 0.1, 26 | from each gate toward center | 10-stud lanes, non-colliding trim |
| Miniature houses (×6) | 8, 5, 8 | ±26, 2.5, ±15; 0, 2.5, ±28 | landmarks/cover clusters; proxy boxes |
| Cover crates (×6) | 3, 3, 3 | ±14, 1.5, ±8; 0, 1.5, ±15 | hold cover; leave center clear |
| Giant button landmark | 8, 22, 8 | 38, 11, 38 | corner scale anchor |
| Tea-light practical (×2) | disc + light | 0, 8, ±30 | 2 live lights |

- **Lanes:** three 10-stud lanes converge on the center; houses sit between lanes, not inside them. Center ring radius 12 stays clear for telegraphs and adds.
- **Co-op/reset:** heart is server-owned; wipe respawns at village spawn, clears adds, restores heart and gates; rewards grant once at wave end.
- **Lighting:** warm village practicals, cool moonlight fill, red/orange accent reserved for enemy gates and telegraphs.
- **Kit:** paper/wood village, painted roofs, toy crates, one emissive teal heart crystal. Four families.
- **Budget:** ≤ 80 unique meshes, ≤ 36 collision proxies, ≤ 30 live enemies + 12 adds cap (TUNE).

**Test:**

- [ ] All three gates read from village spawn; lanes are ≥ 8 studs of clear combat width.
- [ ] Heart crystal and plinth are visible from every lane approach and never hidden by cover.
- [ ] Houses sit outside lanes; proxy collision matches walls/roofs.
- [ ] Wipe/reset restores heart, gates, adds, and rewards exactly once.
- [ ] 4-player + 42-enemy VFX stress test on lowest device (run / UNTESTED).

## 3. Giant's Workshop — 128 × 96, 1–4 player obstacle course

**Mode:** diorama traversal. **Grid:** 1-stud platforms, 0.5-stud trim. **Beat chart:** start pad → paper-step ascent → ruler bridge → book-stack leap → desk finish.

| Section | Piece | Size (X, Y, Z) | Position (X, Y, Z) | Top Y / gap |
|---|---|---|---|---|
| Start | Desk pad | 14, 1, 14 | -54, 0.5, 0 | top y = 1 |
| 1 | Paper step 1 | 8, 1, 10 | -42, 1.5, 0 | top y = 2; 1-stud gap, 1 rise |
| 1 | Paper step 2 | 8, 1, 10 | -32, 3.5, 0 | top y = 4; 2-stud gap, 2 rise |
| 1 | Paper step 3 | 8, 1, 10 | -22, 5.5, 0 | top y = 6; 2-stud gap, 2 rise |
| 1 | Paper step 4 | 8, 1, 10 | -12, 7.5, 0 | top y = 8; 2-stud gap, 2 rise |
| 2 | Ruler bridge | 4, 0.5, 36 | 8, 7.75, 0 | top y = 8; 4-stud-wide beam |
| 3 | Book stack platform | 16, 2, 16 | 36, 7, 0 | top y = 8; 2-stud gap from bridge, 8-stud drop to finish |
| Finish | Finish pad | 16, 1, 16 | 54, 0.5, 0 | top y = 1; 2-stud gap from book, safe landing |
| Flavor | Coffee mug cover (×2) | 8, 6, 8 | -20, 3, ±28 | ground-floor decor/cover |
| Landmark | Desk lamp | 10, 36, 10 | 52, 18, -34 | corner scale anchor, 1 practical |
| Boundary | Desk lip (×4) | 128, 2, 2 / 2, 2, 92 | edges | visible, no kill plane needed |

- **Checkpoints:** start, step 4/bridge entrance, book stack. Respawn at last checkpoint; falling to the desk returns to last checkpoint with no lost rewards.
- **Route:** the paper steps teach jump timing one gap at a time; the 4-stud ruler bridge tests nerve; the drop to finish is a safe landing, not a precision jump.
- **Lighting:** desk-lamp key from the northeast, cool room fill, warm rim on the ruler; 1–2 practicals.
- **Budget:** ≤ 40 unique meshes, ≤ 30 collision proxies, 1–2 live lights.

**Test:**

- [ ] Every gap/rise is possible at default movement; no blind leap (next platform visible from the previous).
- [ ] Ruler bridge is 4 studs wide and has no invisible sidestep collision.
- [ ] Falling returns to the last checkpoint; finish reward grants once.
- [ ] Decorative desk items do not snag the camera; boundary lip is visible.
- [ ] Traversal time from start to finish is 35–60 s for a first-time player (HEURISTIC; verify in playtest).

## 4. Micro Pet Terrarium — 24 × 24 exhibit

**Mode:** micro props / figurine habitat. **Grid:** 0.25. **Use:** showcase and pet habitat; not a combat arena.

| Piece | Size (X, Y, Z) | Position (X, Y, Z) | Notes |
|---|---|---|---|
| Substrate floor | 24, 1, 24 | 0, -0.5, 0 | warm sand/soil |
| Back + side walls | 24, 12, 1 / 1, 12, 24 | (0, 6, -12); (±12, 6, 0) | tank frame; front open/glass |
| Rock cluster | 6, 3, 5 | -6, 1.5, -4 | 1 mesh + 1 proxy |
| Pond | 8, 0.1, 6 | 5, 0.05, 4 | non-colliding water plane, blue accent |
| Hollow log | 10, 2.5, 3 | 2, 1.25, -7 | mesh, one proxy |
| Mushroom cluster | 1.5, 3, 1.5 | -8, 1.5, 6 | 2–3 mushrooms, single mesh |
| Climbing branch | 12, 0.5, 1 | 0, 6.5, -10 | visual/perch; pet safe bounds |
| Inspect prompt | `ProximityPrompt` | (12, 3, 0) | "Inspect" at tank edge |

- **Pets:** 1–3 small pets or one hero pet at 1.5–3 studs; use `PetFollower` only if they follow the player outside; inside the tank they idle/bob with pooled/no-particle motion. Cap visible pets per `references/21-pets-and-companions.md`.
- **Lighting:** one warm `PointLight` above + emissive pond/mushroom accents; no per-prop lights.
- **Budget:** ≤ 15 unique meshes, ≤ 8 collision proxies, ≤ 2 live lights.

**Test:**

- [ ] Pets read at 64 px and at the tank's default camera; no pet clips through glass/rocks.
- [ ] Decorative mushrooms/pond/branch do not block pet movement or camera.
- [ ] Inspect prompt is reachable on touch and gamepad, not buried behind decor.
- [ ] No Humanoid/physics per cosmetic pet; idle updates run only when visible.
- [ ] Phone frame time checked with 3 pets active (run / UNTESTED).

## 5. Cabinet of Artifacts — 48 × 48 micro museum

**Mode:** micro display / normal-scale hub room. **Grid:** 0.5. **Use:** artifact showcase, collection tie-in, inspect flow; no combat.

| Piece | Size (X, Y, Z) | Position (X, Y, Z) | Notes |
|---|---|---|---|
| Gallery floor | 48, 1, 48 | 0, -0.5, 0 | stone/wood |
| Feature wall | 48, 14, 1 | 0, 7, -24 | backdrop; banners/decor non-query |
| Entry arch | 8, 10, 2 | 0, 5, 24 | visible entrance from hub |
| Pedestals, front row (×4) | 2, 3, 2 | -15, 1.5, 8; -5, 1.5, 8; 5, 1.5, 8; 15, 1.5, 8 | top y = 3; `ProximityPrompt` Inspect |
| Pedestals, back row (×4) | 2, 3, 2 | -15, 1.5, -8; -5, 1.5, -8; 5, 1.5, -8; 15, 1.5, -8 | 10-stud spacing |
| Hero pedestal | 4, 4, 4 | 0, 2, 0 | centerpiece artifact |
| Floor inlay ring | 22, 0.05, 22 | 0, 0.025, 0 | non-colliding visual accent |
| Showcase lights (×2) | `SpotLight`/`SurfaceLight` rigs | 0, 12, ±18 | warm pools, not per-pedestal lights |

- **Flow:** enter from arch → hero piece reads straight ahead → rows of 8 pedestals flank the center aisle; center aisle ≥ 8 studs; pedestals are 2×3×2 so the room stays collidable without blocking.
- **Artifacts:** one hero piece at 1.5–3 studs display scale; lesser pieces 1–2 studs. Undiscovered slots in UI show silhouettes/hints; pedestal objects are swapped or shown only when owned/displayed. See `references/30-artifacts-and-collectibles.md`.
- **Lighting:** two showcase pools + emissive trim behind the hero pedestal; ≤ 4 live lights total (mobile fallback to 2).
- **Budget:** ≤ 30 unique meshes, ≤ 16 collision proxies, 20 artifacts max visible in the room.

**Test:**

- [ ] Hero artifact reads from the entry arch in black and at 150 px.
- [ ] Pedestals never block the center aisle or camera; inspect prompts work from all approach angles.
- [ ] 8 pedestals + hero have no per-artifact lights or particles; phone budget holds.
- [ ] Collection slots, missing hints, and display toggles match server ownership.
- [ ] Reduced-motion/sound-off/gamepad inspect flows checked (run / UNTESTED).
