# 29 — Micro-stud maps and miniature worlds

A micro-stud map is not a normal map with the numbers turned down. When the readable unit drops below one stud, the avatar stops fitting the fiction, collision stops matching the art, and part count explodes faster than detail improves. Micro-scale work succeeds when you choose the scale relationship first — player-to-world, camera-to-detail, collision-to-visual — and design every prop, lane, and light around it.

This reference covers three micro-scale modes, the arithmetic that keeps them playable, collision and camera rules, construction budgets, lighting at small scale, and the checks that stop a diorama from becoming a beautiful unplayable mess.

## 1. Three micro-scale modes

Do not mix these modes in one playable zone without a deliberate transition (a shrink ray, a dollhouse door, a camera cut). Label every zone with its mode.

| Mode | Player | World unit | Camera | Main risk |
|---|---|---|---|---|
| **Diorama / giant-in-miniature** | Full 5-stud avatar, ~2 studs wide | 0.25–2-stud props; buildings 2–6 studs tall; lanes sized for the avatar | 20–45 studs from the player, 50–70° FOV | Building tiny streets the avatar cannot fit through; cover below the camera read |
| **Micro props in a normal map** | Normal avatar and camera | 0.25–0.5-stud detail on a hand-scale/hero prop, panel, or stall | Normal gameplay camera 12–30 studs | Detail thinner than 0.2 stud aliases into noise; part spam |
| **Figurine / pet-scale world** | Small authored character or rig (design the rig and collision explicitly) | 0.5–2-stud architecture; 4–12-stud footprint rooms | Close third-person or fixed diorama camera 6–15 studs | Avatar/rig collision mismatch, camera clipping, motion sickness from close FOV |

The 1 stud ≈ 0.28 m and ≈ 5-stud avatar numbers are engine scale facts from `18-platform-limits.md`. A literal 1:12 architectural model is often unplayable: a real 2 m door is about 7.1 studs at avatar scale, so at 1:12 it is ~0.6 studs — too small to read and far too small for a 2-stud-wide avatar. **Sell miniature scale with stylization, not exact ratios.** Use 1:3–1:6-feeling clusters, oversized everyday props, and strong scale anchors rather than mathematically shrinking a real building.

## 2. Scale arithmetic before blockout

| Element | Diorama mode working range | Why |
|---|---|---|
| Avatar body width | ~2 studs | Engine/character fact from `18-platform-limits.md`; collision gaps below this are walls |
| Quiet traversal lane | 4–6 studs | Room to pass without scraping decorations |
| Combat lane | 8 studs minimum | Matches `03-level-design.md`; room to dodge and read telegraphs |
| Jump gap | 4–6 studs comfortable; ~8 studs is the default-movement limit | Derived from 6.37-stud jump height, 0.51 s airtime, 8.16-stud range |
| Diorama cover | 2–4 studs tall | Reads as waist-to-shoulder in a 5-stud avatar's frame while still clearly smaller than a 20-stud door |
| Miniature building / landmark cluster | 2–6 studs tall (hero landmark up to 20–35 studs) | Taller than cover, still dwarfed by a 5-stud avatar when placed on a tabletop |
| Tabletop footprint | 48×48 to 128×128 studs | Fits arena/hub/combat beats without streaming; see recipes |
| Smallest modeled detail | 0.2 studs at gameplay distance; 0.125 studs only seen from ≤ 6 studs | Below that, aliasing and z-fighting beat silhouette |
| Grid | 0.25 studs for micro modules, 0.5 for props, 1 for architecture, 2 for background mass | One grid per zone; see `20-voxel-and-blocky-art.md` |
| Z-fight / decal offset | Keep separate faces ≥ 0.02–0.04 studs apart or use a texture/atlas | Coplanar micro faces shimmer at distance |

Practical rules:

- **Never shrink collision to match miniatures.** Collision stays avatar-relative; only the *visual* story is miniature. If a toy house is 3 studs tall, the player can run around or leap over it; do not build a 1-stud alley and expect the avatar to fit.
- **Build one map of the scale before building the whole kit.** Place the spawn, a lane, a cover block, a landmark, and a 5-stud avatar silhouette together. If the cover reads as noise or the lane feels cramped, change scale now, not after 200 props exist.
- **A tabletop world needs larger-than-life cues.** A giant pencil, a coffee ring, stacked books, a lamp pool, a game board grid, or a cardboard edge tells the player "you are huge / this is a miniature world" in one second. These anchors also replace lots of small props.
- **In a normal-scale map, micro props live on focal surfaces.** A control panel, merchant stall, weapon detail, or shrine does not need a 0.25-stud rivet if the player views it from 20 studs. Put detail where the camera gets close, and bake the rest.

## 3. Collision, camera, and navigation

- **Decorative geometry never snags a player or the camera.** Set `CanQuery = false`, `CanTouch = false`, and usually `CanCollide = false` on micro decoration; anchor it. Roblox spatial queries (including camera boom raycasts) skip parts with `CanQuery = false`, which also protects the camera from micro protrusions.
- **Use simple invisible proxies for blocking shapes.** A micro house may be a 40-part visual mesh with one 4–8-part box/hull proxy. Name proxies with a `_Proxy` suffix or tag them so they are not "cleaned up" as invisible junk. Proxy collision must match visible blockers; no invisible walls.
- **Plan around the avatar's body, not the model's cuteness.** A 2-stud-wide avatar cannot duel inside a 4-stud-wide miniature alley. Widen lanes, remove a building, or use the building as a leapable obstacle with an open lane beside it.
- **Watch jump metaphysics.** At default movement the avatar clears ~6.4 studs vertically and ~8.16 studs across. Miniature cover 2–4 studs tall is leapable by design; a 6-stud bookcase is a wall. Mark which obstacles are meant to be climbed, vaulted, or avoided and test each with the actual character controller.
- **Camera collision is part of the map.** Test with `CameraBoom`-style probes. In diorama mode, camera pivots should ignore micro decor and respect only major occluders. In close figurine mode, widen camera radii or fade the player/occluders rather than letting the camera snap every frame.
- **Kill planes and spawns stay avatar-relative.** A void below a tabletop is still at least 20 studs below the play floor. Spawns sit on stable `SpawnLocation` or checkpoint platforms, never on a 0.5-stud prop.

## 4. Readability at miniature scale

- **Three values, one accent.** Micro clutter fails when every tiny object has its own hue. Choose a dominant surface (table/floor), a secondary cluster color, and one reserved accent for interaction/threat/reward. Test in grayscale at the gameplay camera.
- **Silhouette clusters beat individual props.** A miniature village reads as three roof shapes and a chimney, not 60 windows. Build repeated props from 2–4 strong silhouette modules and vary color/material instead of adding unique micro parts.
- **Use negative space deliberately.** Miniature worlds tempt density. Keep lanes, clear spawn frames, and open "tabletop" gaps so the eye can parse the play space.
- **Every prop still needs a job.** A pencil is a landmark scale cue; a second pencil beside it is clutter unless it marks a route or hazard. Delete the weakest 10% exactly as in a normal map.
- **Test at gameplay distance and 150 px.** A screenshot that only reads at 8 studs is a turntable, not a map. Check phone aspect ratio too.
- **Check light and shadow readability.** At 2–6 studs, cast shadows from many objects turn the floor into noise. Prioritize key light, limit shadow-casting decorations, and use emissive surfaces plus a few pooled lights for practicals.

## 5. Construction and budgets

| Element | Preferred construction | Budget/rule |
|---|---|---|
| Macro floor/table/walls | `Part` or simple mesh | 1–20 parts, anchored, intentional material |
| Miniature buildings/landmarks | Mesh kits, greedy voxel meshes, or small unions | 1–4 mesh objects per building; one material per mesh |
| Repeated tiny props | One mesh kit with texture atlas; instance with `Model`/`MeshPart` | Do not ship 100 loose multi-part props |
| Micro voxel clusters | Greedy mesh with atlas (see `20-voxel-and-blocky-art.md`) | Parts only for blockout or < 500-part builds |
| Hero inspect prop | Custom mesh, 0.5-stud detail | 500–2,000 tris target; LOD for distance |
| Collision | Invisible boxes/hulls | Keep under ~30–60 proxy parts per 64×64 arena (HEURISTIC) |
| Dynamic lights | Emissive surface first, then `PointLight`/`SurfaceLight` | Start from ≤ 4 mobile / ≤ 12 desktop live lights (TUNE) |
| Transparent layers | Glass, fog cards, water, trails | ≤ 3 mobile / ≤ 8 desktop overlapping transparent layers (HEURISTIC) |

- **Merge before you duplicate.** If a prop appears 20 times, make it one optimized mesh and clone the mesh, not 20 hand-built part assemblies.
- **One material per mesh; color via atlas or separate meshes.** Do not try to store per-voxel vertex color on a `MeshPart`; see ref `20` for why.
- **Set `RenderFidelity` and streaming deliberately.** Use lower render fidelity on background clusters, and group micro zones so they stream in as coherent sets. For large dioramas, set `Workspace.StreamingEnabled` and `Model.ModelStreamingMode` per zone (`Atomic` for small coherent clusters; `Persistent`/`PersistentPerPlayer` only for pieces that must always exist; `Nonatomic` for large independent regions).
- **Prefer atlases over decals.** 60 tiny `Decal`/`SurfaceGui` objects cost more than one atlas. Use `SurfaceAppearance`/`Decal` with `ResampleMode = Enum.ResamplerMode.Pixelated` only for deliberate pixel-scale art; avoid blurry filtering on crisp micro edges.
- **Start budgets as TUNE.** A 64×64 diorama should fit comfortably under a few hundred collision/query parts and a few dozen unique meshes; measure on the lowest phone. A part count that would be acceptable in a greybox is not acceptable once it doubles as collision detail.

## 6. Lighting and atmosphere at small scale

- **Small props need big light shapes.** A `PointLight` with a huge radius lights the whole table and washes out contrast. Use low-radius local pools, emissive trims, and a strong directional key for the zone's mood; tune range/brightness in Studio on the target device.
- **One hero pool per beat.** Light the focal prop, the exit, or the threat with a distinct color temperature. Do not put a light on every miniature window; use emissive windows and 1–2 actual lights.
- **Use fog/atmosphere carefully.** Atmosphere density that reads as depth on a 128-stud map can flatten a 64-stud tabletop into milk. Start lower than the normal-map preset and check near/far readability.
- **Bloom is not sparkle.** Micro emissive accents bloom across neighboring detail. Keep bloom threshold/threshold bias tuned so only the chosen accent glows.

## 7. Worked example — Tabletop Diorama Arena (64×64)

- **Mode:** diorama, full-size avatar. **Grid:** 0.25-stud trim, 0.5-stud props, 1-stud architecture modules, 2-stud background books. **Footprint:** 64×64 studs on a 72×72 table shell with a 2-stud lip (no accidental fall-off).
- **Beat chart:** spawn on the book stack → descend ramp to open lane → choose left/right toy street → contest center chessboard objective → leap cover to high ground → reset.
- **Metrics:** lanes 8 studs wide; cover blocks 2–4 studs tall; miniature houses 3–5 studs tall with 6-stud gaps; center platform 16×1×16 at y = 3, reachable by two 10-stud ramps and one 4-stud leap; corner spawns protected by 3-stud toy walls.
- **Collision:** houses use 3–6 box proxies; roofs/weathervanes/windows are `CanQuery=false`/`CanTouch=false` decoration. 24 collision proxies total.
- **Landmark:** a 24-stud lamp at the table edge and a 16-stud pencil at the far corner; both read from spawn.
- **Budget:** ≤ 60 unique meshes, 1–4 meshes per house, ≤ 8 live lights total (2 key/practical, 2 emissive accents, 2 mobile fallback), ≤ 3 overlapping transparent layers, no per-prop `PointLight`s. Use `patterns/VoxelDebris.luau` for destruction cubes only.

## 8. Scale conversion worksheet

Use this arithmetic when a prop's size is in doubt. The formula is `studs = meters × 3.57` at avatar scale (1 stud ≈ 0.28 m, LAW-derived from `18-platform-limits.md`). Then apply the playability override: **never keep a literal ratio that breaks the 2-stud avatar body, the 8-stud combat lane, or the 0.2-stud detail floor.**

| Object | Real size | Literal ratio size | Playable stylized size | Why the override |
|---|---|---|---|---|
| Door / doorway | 2.0 m tall, 0.9 m wide | 7.1 × 3.2 studs (1:1); 1.8 × 0.8 at 1:4 | Avatar-scale door 7 × 3.2 studs; miniature prop door 2.5–3.5 studs tall, decorative only | A 2-stud avatar cannot pass a literal 1:4 door (0.8 studs wide) |
| Chair | 0.9 m tall, 0.45 m seat | 3.2 studs tall (1:1); 0.8 at 1:4 | 2–3 studs tall in diorama clusters | At 0.8 studs it reads as debris, not furniture |
| Street lamp / table lamp | 4 m pole (street); 0.45 m desk lamp | 14.3 studs; 1.6 studs | 12–24 studs as landmark anchor; 2–4 studs as prop | The oversized lamp is doing scale-anchor work; the small lamp must stay above the detail floor |
| Book | 0.25 × 0.18 × 0.04 m | ~0.9 × 0.64 × 0.14 studs | 2–4 studs long, 0.4–0.8 studs thick as background/tabletop mass | Real book thickness (0.14) is below the 0.2-stud read floor |
| Pencil | 0.19 m long | 0.68 studs at 1:1 | 14–20 studs long, 1–1.5 studs thick as giant anchor | A literal pencil is invisible at gameplay distance; a giant one sells the diorama immediately |
| Toy house | 0.3 m tall model | 1.07 studs at 1:1 | 3–5 studs tall, 4–8 studs footprint | Needs to be taller than 2–4-stud cover so players can leap or route around it |
| Chessboard square | 0.055 m | 0.2 studs at 1:1 | 2–3 studs per square on a 16×16 objective platform | 0.2-stud squares turn into shimmering noise at 20–45 studs camera distance |

Cross-check every conversion against the avatar, not against the fiction: place a grey 5-stud avatar (≈ 2 studs wide) next to the prop in the same scene before committing.

## 9. Build order, proxies, and mode transitions

Build in this order so the expensive mistakes surface while they are cheap:

1. **Choose micro mode and grid** for the zone. Write them down on the zone's attributes or a config table.
2. **Lay the macro slab/table** at the final footprint and height; add the tabletop lip or boundary.
3. **Place scale anchors** (giant pencil, lamp, books) and confirm they read from spawn and from the far lane.
4. **Block lanes and cover with avatar-relative boxes** — combat lanes ≥ 8 studs, quiet lanes 4–6, cover 2–4 studs — and jump every gap at default movement.
5. **Mark proxies:** duplicate each blocking box as `X_Proxy`, tag it `MicroProxy`; keep proxies under the zone's proxy budget.
6. **Dress with silhouette clusters** built from 2–4 reusable modules; set decorative meshes `CanQuery=false`, `CanTouch=false`, `CanCollide=false`, anchored.
7. **Set materials, atlas, and render fidelity** per distance tier; strip unique micro materials and live lights.
8. **Light the beats:** directional key, 1–2 practical pools, emissive accents; check bloom and fog at the gameplay camera.
9. **Group streaming zones** with explicit `ModelStreamingMode`, then cold-join test spawn, lanes, and tabletop.
10. **Run the phone budget and grayscale/150 px checks** before adding a single extra prop.

Mode-transition rules:

| Transition | How it reads | What must change |
|---|---|---|
| Shrink ray / dollhouse door | Size-change VFX + camera target swap + audio cue | Collision proxies remain avatar-relative; door becomes a portal trigger, not literal geometry |
| Camera cut to diorama view | Cinematic beat with skip, ≤ 2 frame flash, reduced-motion alternative | Return control and camera to gameplay rig on the same frame the cut ends |
| Zone change between modes | Loading threshold, clear landmark at the boundary, brief control state | Streaming groups load both sides before the player crosses; no avatar-scale/diorama-scale overlap where collision can be misread |

## 10. Failure patterns and fixes

| Symptom | Likely cause | Fix | Verify with |
|---|---|---|---|
| Avatar snags on decorative micro parts | Decoration left query/collide enabled | `CanQuery=false`, `CanTouch=false`, `CanCollide=false`, anchored; blockers moved to `_Proxy` parts | Walk and camera-probe every lane |
| Diorama feels tiny, not immersive | No giant anchor or anchor hidden behind buildings | Raise one anchor to 14–24 studs at the table edge; clear the sightline from spawn | Spawn screenshot at gameplay FOV, 150 px test |
| Combat feels cramped in toy street | Lane sized to building art (6–7 studs) | Widen to ≥ 8 studs or remove one building; treat buildings as leapable cover | Test dodge and strafe with 4 players/NPCs |
| Floor shimmers at distance | Coplanar decals/detail faces or sub-0.2-stud relief | Offset faces ≥ 0.02–0.04 studs, bake detail into atlas, remove sub-floor detail | Grayscale screenshot at max camera range |
| Parts bloat after dress pass | Repeated props built per-part or per-voxel | Replace with mesh kit instances or greedy meshes; check unique mesh count | Count parts/meshes in Studio before and after |
| Camera snaps constantly in diorama | Camera probes hitting micro decor or roofs | Ensure decor is non-query; exclude micro decor from `CameraBoom`/probe ignore list | Walk every route with camera sweeping walls |
| Mobile frame drops only in diorama | Many lights, shadow casters, or transparent layers | Cut to ≤ 3 transparent layers and ≤ 4 live mobile lights; switch window lights to emissive | Profile on lowest target phone at busiest beat |
| Missing table or houses on join | Streaming group too granular or spawn inside streamed-out zone | Group zone as `Atomic`/`Persistent` as needed; add `RequestStreamAroundAsync` on teleport/respawn where required | Cold join and respawn test |

## 11. QA checklist

- [ ] Every zone declares one micro mode; no exact miniature streets the avatar cannot fit through.
- [ ] Avatar-relative collision and jump gaps tested at default movement; lanes ≥ 8 studs in combat.
- [ ] Decorative micro parts are anchored, non-query, non-touch, non-colliding; blockers use named proxies.
- [ ] Camera probes ignore micro decor and stay collision-free through every route.
- [ ] Silhouette clusters read in grayscale at the gameplay camera and at 150 px.
- [ ] No modeled detail below 0.2 studs is expected to read at gameplay distance.
- [ ] Repeated props use meshes/atlases; no per-voxel part spam; one material per mesh.
- [ ] Light count, transparent layers, and shadow casters fit a phone budget; emissive does the small-detail work.
- [ ] Streaming cold-join tested if the world spans multiple zones; no missing tabletop on join.
- [ ] Frame time measured on the lowest target device with busiest effects active.

A miniature world is not judged by how many tiny things fit on the table. It is judged by whether the player instantly believes the scale and still has room to play.
