# 12 — Environment art and terrain

Environment art is where the player spends the most time and where "generic Roblox" is most obvious. A map is not a pile of parts; it is a composition of land, path, landmark, and mood.

This reference covers terrain, biomes, foliage, water, weather, decals, modular kits, set dressing, and world-scale performance.

## 1. The environment contract

```text
Biome:       what this place is (one sentence)
Ground:      terrain / parts / hybrid
Palette:     ground, rock, foliage, accent, sky
Landmark:    the shape visible from everywhere
Path:        how the player reads movement
Weather:     none / rain / snow / ash / fog
Time:        lighting mood
Scale:       studs per zone, walk time
Budget:      terrain voxels, parts, foliage, textures, lights
Streaming:   radius, persistent models
```

## 2. Terrain fundamentals

Roblox terrain is voxel-based at roughly **4 studs per voxel**. That sets the detail ceiling.

### 2.1 When to use terrain

Use terrain for:

- Organic ground, hills, cliffs, caves, riverbeds.
- Large water bodies.
- Ground the player should feel the shape of.

Use parts for:

- Architecture, props, hard edges.
- Gameplay-critical platforms (precise collision).
- Modular kits and anything that must align to a grid.

Hybrid is normal: terrain ground, part architecture, terrain caves. Keep the seam intentional.

### 2.2 Terrain API

| Function | Use |
|---|---|
| `Terrain:FillBlock(cframe, size, material)` | boxes, platforms, blockouts |
| `Terrain:FillBall(center, radius, material)` | hills, boulders |
| `Terrain:FillCylinder(cframe, height, radius, material)` | pillars, tubes |
| `Terrain:FillWedge(cframe, size, material)` | ramps, cliffs |
| `Terrain:ReplaceMaterial(region, resolution, from, to)` | blending, reskinning |
| `Terrain:ReadVoxels(region, resolution)` | analysis, procedural edits |
| `Terrain:WriteVoxels(region, resolution, materials, occupancy)` | procedural generation |
| `Terrain:Clear()` | wipe (destructive; never in a shipping tool without a waypoint) |
| `Terrain:SetMaterialColor(material, color)` | per-material tint |

Set `Terrain.Decoration = true` and `GrassLength` for ground cover. Test grass on mobile; it is not free.

### 2.3 Terrain sculpting workflow

1. **Macro:** block the landmass with `FillBlock`/`FillWedge` at 4-stud scale.
2. **Meso:** carve paths, bowls, and cliffs. Keep slopes walkable (≤ 45° unless the fantasy demands cliffs).
3. **Micro:** blend materials at transitions; add rocks, grass, and decals.
4. **Test:** walk every path at default movement; check for invisible ledges and stuck spots.
5. **Optimize:** remove hidden voxels, lower resolution far from the path.

Never sculpt detail the camera cannot see. Terrain memory is real.

## 3. Biomes and transitions

A biome is a palette + material + shape + weather + sound. Transitions are where maps feel designed or random.

- Transition with a **threshold**: a ridge, river, tunnel, gate, or fog bank.
- Change 2–3 variables at once (material, foliage, light), not one.
- Keep a shared motif (a rock type, a color accent) so the world feels connected.
- Do not hard-cut between biomes in open space; use a gradient of props and ground.
- Each biome needs one landmark silhouette.

Example transitions:

| From → To | Threshold | Shared motif |
|---|---|---|
| Forest → swamp | fallen logs, water line | moss |
| Town → ruins | broken wall, ash | brick |
| Snow → cave | rock mouth, warm glow | dark stone |
| Desert → oasis | dune ridge, palms | warm sand |

## 4. Foliage

- Grass: terrain decoration for ground cover; meshes for hero tufts.
- Trees: 2–3 species max; vary scale and rotation, not species.
- Bushes/ferns: cluster at path edges and under trees; keep paths clear.
- Impostors: use low-poly cards for distant foliage; swap at 60–120 studs.
- Wind: animate foliage with a shader or a gentle tween; do not animate every leaf.
- Density: thick at the edges of the play space, thin on the path, none where the camera clips.

**Foliage budget:** a forest can spend more than a dungeon. Count triangles per screen, not per asset.

## 5. Water

- Use terrain water for large bodies; use parts/planes for stylized or gameplay water.
- `WaterColor`, `WaterTransparency`, `WaterWaveSize`, `WaterWaveSpeed`, `WaterReflectance` are the knobs.
- Shallow water needs a visible bottom; deep water needs a clear edge.
- Add foam/ripples at shorelines with decals or particles.
- Water is a gameplay surface: test swimming, buoyancy, and camera underwater.
- Do not put critical pickups under opaque water.

## 6. Weather

| Weather | Build | Cost | Notes |
|---|---|---|---|
| Rain | stretched particles, splash, wet sheen | medium | disable on low graphics |
| Snow | slow particles, wind drift, white ground | medium | accumulation is fake |
| Ash | slow dark motes, ember accents | low | pairs with volcanic |
| Fog | `Atmosphere.Density`/`Haze` | low | hides the map edge, not bad geometry |
| Sandstorm | fast particles, reduced visibility | high | gameplay-affecting; telegraph it |

Weather must change gameplay or mood, not just decorate. If it only costs frames, cut it.

## 7. Decals and trim

- Decals tell history: stains, cracks, posters, arrows, scorch marks.
- Keep a decal language: same grunge scale, same wear logic.
- Use `SurfaceGui` for readable signs and screens.
- Use trim sheets for repeated architecture; a 512 trim sheet can dress a whole kit.
- Do not stretch a decal across a curved surface without testing.
- Fade decals at distance; they are transparent overdraw.

## 8. Modular kits

A kit is a set of reusable pieces on a shared grid.

- Grid: 4 studs for architecture, 1 stud for props.
- Standard wall height (12 or 16), floor thickness (1 or 2).
- Consistent trim depth (0.25–0.5 studs).
- Pieces: floors, walls, corners, doorframes, windows, stairs, ramps, rails, ledges, trim, pipes, vents, signs.
- 3–5 hero props + 10–20 set-dressing props per zone.
- Snap pivots to the grid and the base.
- Test assembled rooms, not individual pieces.

A kit with 40 pieces used well beats 400 unique props used randomly.

## 9. Set dressing rules

- Dress the path edges and interaction points; leave travel lanes clear.
- Cluster detail where the player looks; empty space where they move.
- Every prop has a story reason: who put it there, why, how long ago.
- Repeat a motif three times, then stop.
- Vary scale and rotation, not just position.
- Remove props that block the camera, the path, or the read of the threat.
- The weakest 10% of props should be deleted.

## 10. World scale and streaming

- A zone should be walkable in 60–90 s for an action game; hubs can be smaller.
- Sightlines: 30–80 studs for combat, 80–150 for vistas.
- Enable `Workspace.StreamingEnabled` for large maps.
- `StreamingTargetRadius` 512–1024; `StreamingMinRadius` 64–128.
- `ModelStreamingMode` per model: `Default`, `Atomic`, `Persistent`, `Nonatomic`.
- Set pivots at the base so streaming and placement behave.
- Do not hold references to parts that may stream out; re-find or tag them.
- Test on a cold join with a simulated slow connection.

## 11. Environment performance

| Metric | Mobile | PC |
|---|---|---|
| Parts in view | < 5,000 | < 20,000 |
| Terrain voxels in view | budget by region | larger |
| Foliage instances | < 300 | < 1,000 |
| Unique materials | < 12 | < 24 |
| Decals on screen | < 40 | < 120 |
| Dynamic lights | < 8 | < 20 |

- Merge static props that share a material.
- Use `CanQuery = false`, `CanTouch = false`, `CastShadow = false` on decor.
- Cull foliage and props at distance with tagged LOD.
- Profile with the MicroProfiler; terrain and foliage spikes hide in averages.

## 12. Terrain and streaming arithmetic

Use arithmetic to catch map budgets before sculpting:

- A 240 × 240 stud zone covers `57,600` square studs. At 1 set-dressing prop per 64 square studs that is `900` props for the zone, before terrain, architecture, foliage, or gameplay objects. If several zones are visible at once, the 5,000-part mobile budget disappears quickly.
- At 4 studs per terrain voxel, a 200-stud-wide arena is `50 × 50 = 2,500` voxel columns. Reshaping a 40 × 40 stud patch by hand touches `10 × 10 = 100` columns; a region-wide material pass at finer resolutions multiplies that cost fast. Sculpt macro shapes first, then detail only along the path.
- At default `WalkSpeed = 16`, crossing a 240-stud zone takes `240 / 16 = 15 s` on a straight line. A 60–90 s zone needs 4–6 such legs or vertical/loop routing, not a larger flat plane.
- Streaming radii are in studs: `StreamingTargetRadius = 512–1024`, `StreamingMinRadius = 64–128`. A player moving 16 studs/s crosses 512 studs in 32 s and 1024 in 64 s. Keep the target ahead of travel and test a **cold join at slow network speed**, not just an empty playground.
- With `Static` geometry merged and decorative parts set `CanQuery = false`, `CanTouch = false`, `CastShadow = false`, the visible part count matters more than the stored count. Count what is in the camera frustum, then multiply by anticipated streaming overlap.

Budget check table for a zone slice:

| Item | Worked target | Measurement |
|---|---|---|
| Zone footprint | 240 × 240 studs | baseplate/terrain dimensions |
| Traversal time | 60–90 s with loops and encounters | walk the path at default speed |
| Visible parts | under 5,000 mobile, under 20,000 PC | MicroProfiler/Stats on device |
| Unique materials | 12 or fewer mobile | material inventory |
| Decals in view | 40 or fewer mobile | count decals in frustum |
| Dynamic lights | 8 or fewer mobile | count enabled lights near camera |
| Foliage instances | 300 or fewer mobile | tree/grass/fern count in view |
| Streaming | cold join under simulated latency | join with cleared cache |

## 13. Worked biome transition slice

A 96-stud crossing from pine forest to peat swamp:

1. **0–24 studs (forest edge):** maintain the forest palette and tree spacing, then introduce first fallen logs and thinning canopy. This is the anticipation side of the threshold; path width drops from 12 to 8 studs.
2. **24–48 studs (seam):** place the physical threshold: a shallow stream, raised roots, or a broken fence line, with ground material blending from forest soil to dark peat. Change two variables at once (ground + canopy/light), keep one shared motif (moss) continuous.
3. **48–72 studs (swamp arrival):** water puddles begin at the path edge, cypress-like trunks replace pines, fog density rises slightly, and one landmark silhouette (a drowned arch/tree) becomes visible. Do not block the combat sightline with canopy.
4. **72–96 studs (swamp interior):** full biome palette, thicker edge foliage, drier/walkable path center, and 2–3 hero props that tell a story (sunken cart, rope bridge, abandoned lantern).
5. **Test:** walk the whole slice in under 20 s, confirm every puddle edge is walkable or clearly non-walkable, check the camera at both heights, and count visible instances/decals at the midpoint. If the transition only changes a color tint, add the physical threshold and the shared motif.

## 14. Environment failure patterns and fixes

| Failure | Symptom | Fix |
|---|---|---|
| Props float or sink on terrain | Art looks unfinished; collision mismatches visuals | Snap bases to terrain/ground probes; test assembled areas, not isolated pieces |
| Slopes above walkable limit | Players stick or slide on the main path | Keep paths ≤ 45° unless traversal is intentionally special; test at default movement |
| Terrain/part seam gap or z-fighting | Visible crack or shimmer along architecture | Deliberate overlap of 0.25–0.5 studs, or sink terrain under foundations; keep seams covered by trim |
| Foliage blocks camera or path | Combat and navigation become frustrating | Keep canopy/foliage off the sightline and lane; use collision-free grass and trim near camera |
| Decals sprayed everywhere | Overdraw, visual noise, mobile frame cost | Limit decals in view; share wear logic; fade at distance; use trim sheets |
| Too many unique materials | Draw calls and memory rise; palette feels random | Cap at 8–12 mobile styles; batch/merge static geometry |
| Parts used for huge ground planes | Collision complexity and streaming cost | Use terrain or large simple meshes with `CanQuery=false` decor |
| Referencing a streamed part | Script errors after walking away and back | Re-find by tag/name or keep persistent models; test cold join and rejoin |
| Hard biome cut in open space | World feels stitched together | Build a 24–48 stud seam with threshold, blend, and shared motif |
| Weather costs frames without changing play/mood | Visual noise with no game value | Cut or lower density; make weather affect sight/cover or remove it |
| Grid mismatch (`4` vs `1` vs freeform) | Gaps and obvious kit seams | Define grid per zone up front; snap pivots; test a 3-room assembly |
| Weak 10% of props left in | Clutter hides reads and landmarks | Delete them; repeat hero motifs instead |

## 15. Environment QA

- [ ] The path is readable without UI.
- [ ] One landmark is visible from most of the play space.
- [ ] Every jump is possible at default movement.
- [ ] No invisible walls, stuck spots, or fall-through.
- [ ] Biome transitions have thresholds and a shared motif.
- [ ] Foliage does not block the camera or the path.
- [ ] Water is tested for swimming and camera.
- [ ] Weather changes gameplay or mood and can be disabled.
- [ ] Decals follow a wear logic and fade at distance.
- [ ] The kit assembles on the grid without gaps.
- [ ] The weakest 10% of props were deleted.
- [ ] Streaming works on a cold join.
- [ ] 60 FPS on the target device with effects active.
- [ ] The environment reads in grayscale and at 150 px.
