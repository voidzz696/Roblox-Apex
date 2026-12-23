# 20 — Voxel, blocky, and micro-scale art

Voxel is a constraint, not a finish. The grid decides the silhouette, the palette, the animation, and the part count before you place a single block. Most Roblox "voxel" games fail in one of two ways: they build every block as a `Part` and ship 80,000 parts, or they smooth-shade a mesh, add a pixel texture, and call it voxel.

This reference covers the grid, the palette, the construction methods, blocky rigs, micro-scale readability, voxel VFX, and the budgets that keep a blocky world running on a phone.

## 1. The voxel contract

```text
Grid:        one voxel size in studs (0.25 / 0.5 / 1 / 2 / 4)
Scope:       prop / character / pet / environment / icon
Budget:      parts, triangles, textures, draw calls
Palette:     8–16 colors, 3 value steps, one reserved accent
Silhouette:  the one shape that reads at 40 studs
Method:      parts / greedy mesh / texture atlas / terrain
Rig:         rigid joints / single mesh / none
Animation:   frame count, snap, bob, squash
VFX:         grid-aligned cubes or free particles
LOD:         what merges or disappears at distance
```

Rule: **one voxel size per zone.** A 0.5-stud hero prop next to 2-stud background blocks looks like a scale bug, not a style.

## 2. Roblox terrain is not decorative voxel

`Terrain` voxels are about **4 studs** and exist for landscape, caves, and water. They are not a blocky-prop kit. Do not sculpt a 2-stud pet out of terrain, and do not confuse "voxel" with "low-poly."

Decorative voxel art is a modeled asset with a grid. Terrain is a landscape system with its own materials and collision. Mixing the two is how a map ends up with 4-stud cliffs next to 0.5-stud bricks.

## 3. Grid arithmetic before you build

A solid 32×32×32 block at 1 stud is 32,768 parts. Even a one-cube-thick hollow shell is 5,768 parts; its outer skin is 6,144 faces and the inner cavity adds 5,400 more if both sides are exposed. Neither ships. Do the arithmetic first:

| Asset | Grid | Target | Method |
|---|---|---|---|
| Pet / micro character | 0.25–0.5 stud | 200–1,500 tris, 1 mesh | Mesh |
| Hero prop | 0.5 stud | 500–2,000 tris, 1–2 meshes | Mesh |
| Environment module | 1 stud | 200–1,000 tris, 1 mesh | Greedy mesh |
| Background mass | 2 stud | 100–400 tris | Mesh |
| Terrain-like cliff | 4 stud | Terrain or merged mesh | Terrain |

- **Greedy meshing** merges coplanar faces. A wall that is 16×16 voxels becomes one quad, not 256. Typical reduction is 10–50×.
- **Surface-only shells** are for hero props that need visible inner faces; solid volumes are for distance.
- **One material per mesh object** (verified engine rule). Split by material family or atlas the colors into one texture.
- A 4-stud pet with 0.25-stud voxels is 16 voxels tall; that is enough for a head, body, two feet, and one accent. It is not enough for fingers, teeth, and stitching. Design at the resolution you can afford.

## 4. Palette and value

Voxel art reads as blocks of value. If two adjacent colors sit within about 5% of each other in value, they merge at gameplay distance.

```text
Base:      one mid-value color per material family
Shadow:    one darker step, hue-shifted toward cool
Highlight: one lighter step, hue-shifted toward warm
Accent:    one saturated color, reserved for interaction/threat/reward
Banned:    pure black #000000, pure white #FFFFFF
```

- Use **8–16 colors** for a zone. More than that stops reading as a palette and starts reading as noise.
- Three value steps per family: shadow, base, highlight. A fourth step is usually a texture problem.
- Do not tint every voxel a slightly different color to fake detail. That is the voxel version of random rotation.
- A mesh has no per-voxel vertex color in Roblox: `MeshPart.Color` only tints the whole mesh, and `VertexColor` belongs to legacy `DataModelMesh` objects, not `MeshPart`. Per-voxel color comes from a texture atlas or separate parts.
- Use `ResampleMode = Pixelated` on a `SurfaceAppearance`, `Decal`, or `ImageLabel` when the art is pixel-scale; otherwise the sampler blurs the grid.

### 4.1 A working voxel palette

```text
Stone   #3A3F4B / #565D6B / #7C8494
Moss    #2E4A34 / #4F7A4A / #7FA86A
Wood    #4A3524 / #7A5637 / #A87C4F
Ember   #7A2E1C / #C24A22 / #FFB070   (reserved accent)
Sky     #23344A / #3F5D7A / #9FC4D8
```

The accent is not a fifth material. It is the one color the player is allowed to read as "act here."

## 5. Construction methods

| Method | Use | Cost | Watch |
|---|---|---|---|
| `Part` grid | blockout, < 500 parts, destructible chunks | high part count | draw calls, physics |
| `UnionAsync` / `SubtractAsync` | small static props, carved shapes | moderate | collision, heavy results |
| Greedy mesh | shipping props, environment, characters | low | one material, UV atlas |
| `Terrain` | cliffs, caves, ground | engine-managed | 4-stud voxel, not props |
| `ViewportFrame` | icon/preview of a voxel asset | render cost | clone, camera, lighting |

### 5.1 Union and mesh rules

- `UnionAsync(parts, collisionfidelity, renderFidelity)` and `SubtractAsync` return a new `Instance`; they do not edit in place. Parent the result and destroy the source only after it succeeds.
- A union of 200 parts can produce a heavy collision mesh. Set `CollisionFidelity = Hull` or `Box` for props; reserve `PreciseConvexDecomposition` for traversal surfaces.
- A union is not a LOD. It is one mesh with one draw call, but it still carries every triangle.
- For a shipping voxel asset, export a greedy mesh from Blender or a voxel editor. Use unions for small, static, one-off props.

### 5.2 Texture atlas for voxel color

- Use a 16×16 or 32×32 pixel cell per palette color, or a single small palette strip.
- Point-sample it (`Pixelated`) so edges stay crisp.
- One atlas per material family; one `SurfaceAppearance` per mesh object.
- Do not use a 1024 painted texture on a 2-stud pet. The texels are smaller than the voxels and the grid turns to mush.

## 6. Blocky rigs and animation

A blocky character is a **rigid-part rig**, not a skinned mesh. Fewer joints means the pose has to do more work.

- Use `Motor6D` joints and rigid parts. Do not skin a voxel character unless the style depends on deformation.
- Exaggerate poses **10–20%** beyond a realistic rig. A 2-stud arm cannot show a subtle wrist break.
- Snap into contact in **2–4 frames**, hold the pose, then recover. Blocky animation lives on holds, not smooth easing.
- Squash and stretch on a part changes its collision. Put the visual squash on a non-colliding part or a bone, or accept that the hitbox is the unsquashed shape.
- Walk cycle: 4–6 frames per step at a 1-stud stride. Idle: 0.8–1.6 s bob. Attack: 6–10 frame wind-up, 2–3 frame contact, 6–12 frame recovery.
- Animate the **whole body** at micro scale. A 3-stud pet has no readable fingers; it has a head tilt, a hop, and a tail snap.

## 7. Micro-scale readability

A pet or item at 2–4 studs is a thumbnail in the world. Design it as one.

- Head is **40–50%** of total height. Big head, small body, two or three colors.
- One silhouette feature: a horn, a fin, a crown, a tail shape. Everything else is a block.
- No detail thinner than **0.2 studs** at gameplay distance; it aliases into noise.
- Test the asset at **64 px** as an icon and at **150 px** as a thumbnail. If it becomes a blob with no feature, simplify until the feature survives.
- Shape language: round = friendly, wedge = fast/aggressive, block = heavy/stable. Pick one per family and hold it.
- Value first: the pet must read in grayscale before the accent color is added.

### 7.1 Star and mascot micro models

A star mascot is a silhouette, not a particle effect.

- Use **4–6 chunky points**, not 12 thin spikes. Points thinner than 0.3 studs alias into noise at gameplay distance.
- Put the face on the front plane: two eyes and a mouth read at 64 px; a tiny sparkle does not.
- Two colors plus one accent. The accent goes on the core or the outline, not on every point.
- Float and spin slowly (**0.6–1.2 rad/s**). A fast spin blurs the silhouette and turns the mascot into a flashing icon.
- If the star is a pet, follow the pet contract in `references/21-pets-and-companions.md`: no Humanoid, capped visible count, pooled trail.
- If the star is an item icon, test it at 64 px with the rarity frame; the points must not collide with the frame corners.

## 8. Voxel VFX

- Debris is **cubes**, not sparks. Emit 8–24 small cubes with the palette's shadow/base colors.
- Keep the effect grid-aligned for destruction; free particles are for magic, not masonry.
- Do not spawn one `Part` per voxel at impact. Pool 12–24 cubes or use a pre-fractured mesh. `patterns/VoxelDebris.luau` emits pooled anchored cubes with palette colors and no physics bodies.
- One accent color per effect. A rainbow voxel explosion reads as a bug.
- Trail and aura effects follow the same palette; do not introduce a new hue for polish.

## 9. Performance

- Merge static voxels. The target is **one to four mesh objects per prop**, not one part per block.
- Set decorative parts `CanQuery = false`, `CanTouch = false`, `CastShadow = false`, and `Massless = true` where appropriate.
- Use `ModelStreamingMode` and `StreamingEnabled` for large voxel worlds; test the streamed-out boundary.
- LOD: merge distant chunks, drop inner faces, and replace a cluster with a single flat-color mesh.
- Measure on the lowest target phone with the gameplay camera, not in the editor.

## 10. Worked voxel builds and arithmetic

Do the part/triangle arithmetic on paper before opening Studio or Blender. The grid size and bounding box decide the method.

### 10.1 Shell vs solid vs greedy mesh

| Case | Arithmetic | Result | Verdict |
|---|---|---|---|
| Solid 32×32×32 at 1 stud | 32³ | 32,768 parts | Never as parts |
| One-voxel hollow shell of the same cube | 32³ − 30³ | 5,768 parts; 11,544 faces (23,088 tris unmerged) | Still over the 20k mesh ceiling until faces are greedy-merged |
| 16×12×4 wall at 1 stud, solid parts | 16 × 12 × 4 | 768 parts | Blockout only |
| Same wall, hollow shell parts | 768 − (14 × 10 × 2) | 488 parts | Still too many for a shipping prop |
| Same wall, greedy surface quads | 2 × (16×12 + 16×4 + 12×4) | 608 quads → 1,216 tris | One mesh, ships cleanly |

Greedy meshing collapses adjacent coplanar faces into single quads. A flat 16×16 wall becomes one quad (two triangles), not 256 faces. That is the difference between a prop and a part-count bug.

### 10.2 Micro asset arithmetic

| Asset | Grid | Dimensions | Voxel resolution | Method and budget |
|---|---|---|---|---|
| Pet | 0.25 stud | 4 studs tall | 16 voxels tall | 1 mesh, 200–1,500 tris, 128–256 px atlas |
| Hero prop (chest/lantern) | 0.5 stud | 2 studs tall, 1.5 wide | 4 × 3 voxels | 1–2 meshes, 300–1,200 tris |
| Environment module (wall/floor) | 1 stud | 8×8×1 studs | 8×8×1 | 1 mesh, 150–600 tris; kit repeats |
| Background mass | 2 stud | 16×24×8 studs | 8×12×4 | 1 low-detail mesh, 100–400 tris |

If the voxel resolution at the chosen grid cannot show the feature the design needs (fingers, teeth, chains, lettering), the feature is wrong for the scale—not a reason to shrink below the zone grid.

### 10.3 Atlas math

- 16 palette colors at **16×16 px** per cell fit a 4×4 grid = **64×64 px**.
- The same 16 colors at **32×32 px** per cell fit 4×4 = **128×128 px**.
- Keep `Pixelated` sampling and no mip blur on the atlas; one atlas per material family.
- If a prop needs more than 16 colors, it needs a palette decision, not a larger texture.
- Do not put a painted 1024 texture on a 2-stud pet: its texels are smaller than the voxels and the grid reads as noise.

### 10.4 LOD and streaming plan

| Band | What renders | What drops | Budget check |
|---|---|---|---|
| 0–80 studs | Full mesh, trim, debris-capable chunks | nothing | target-device frame time with 10–20 copies |
| 80–200 studs | Silhouette mesh + large color blocks | small trim, interior faces, tiny voxels | triangle and draw-call count drop |
| 200+ studs | Single coarse silhouette mesh or merged chunk | separate meshes, particles | culling/streaming boundary test |
| Streamed out | nothing | all parts/meshes | cold-join boundary check |

Measure the streamed-in boundary on a cold join; a chunk that pops in late is a design bug, not "streaming being streaming."

## 11. Voxel pipeline and export

1. **Block on the zone grid** with no rotation or scale offsets; keep all dimensions integer multiples of the voxel size.
2. **Prove the silhouette in flat color** at 40 studs and 64 px before adding trim.
3. **Choose the color source** (atlas cell or per-material part) and lock the palette to 8–16 colors with three value steps.
4. **Merge surfaces** into one mesh per material family; remove hidden inner faces; verify the face count against the budget.
5. **UV-map** to the atlas on whole grid cells with no bleed across cell edges; keep padding of at least one palette cell between color tiles.
6. **Set one material per mesh**; do not stack `SurfaceAppearance` with a conflicting material on the same mesh object.
7. **Verify import settings** in Studio: scale, orientation, pivot, `CollisionFidelity`, `RenderFidelity`, and `CanQuery`/`CanTouch`/`CastShadow` flags.
8. **Attach LODs and streaming** and record the asset contract in `assets/templates/voxel-spec.md`.
9. **Test** on the lowest target device with the intended visible count; mark unrun tests UNTESTED.

## 12. Failure patterns and fixes

| Pattern | Symptom | Cause | Fix | Test |
|---|---|---|---|---|
| Part-grid world | 50k+ parts, slow joins | building every voxel as a `Part` | greedy mesh into 1–4 meshes per prop | count parts and frame time |
| Multi-material mesh | import error or flat grey | one material per mesh rule ignored | split by material family or use atlas | Studio import |
| Noise palette | blocks blend together | adjacent colors within ~5% value | widen value steps; reserve accent | grayscale at 40 studs |
| Rainbow explosion | VFX looks noisy | no reserved accent | 2 palette colors + 1 accent; cubes match masonry | 150 px screenshot |
| Smooth-shaded "voxel" | looks like low-poly, not blocky | blurred normals/sampling on pixel grid | flat/faceted normals; `Pixelated` sampling | close-up + 64 px |
| Mixed grids | prop looks like a scale bug | 0.25 and 1 stud grids beside each other | one grid per zone; convert or cut | overlay 5-stud avatar |
| Thin feature alias | points/fingers dissolve | detail below 0.2–0.3 studs at gameplay distance | simplify silhouette; bake detail | 40 stud distance |
| Soft collision from atlas | invisible blockers or snagging | complex mesh collision on decor | blocky proxy or box collision; decor non-query | walk-through test |
| Skinned voxel pet | limbs shear and squash | skinning a rigid grid | `Motor6D` rigid parts; no skinning | 0.25× attack/idle |
| Floating badge/icon | unreadable at 64 px | too many small shapes or pure glow | 4–6 chunky points, face on front plane | 64 px icon test |
| Unsquashed hitbox | attack misses visibly | squash/stretch on colliding part | squash visual part, keep hitbox separate | hit-test during attack |
| Stream pop | background appears late | no `ModelStreamingMode` plan | set streaming modes and test cold join | slow-connection cold join |

## 13. QA checklist

- [ ] One voxel size per zone; no accidental scale mix.
- [ ] Palette is 8–16 colors with three value steps and one reserved accent.
- [ ] No pure black or pure white large surface.
- [ ] Static voxels are merged into 1–4 mesh objects per prop; solid-shape arithmetic checked before building.
- [ ] Each mesh has one material; color comes from an atlas, not per-voxel parts.
- [ ] Atlas cells use point sampling, whole-cell UVs, and padding between color tiles.
- [ ] Union results have deliberate `CollisionFidelity` and `RenderFidelity`.
- [ ] The rig uses rigid joints, not skinning, unless deformation is the style.
- [ ] Contact snaps in 2–4 frames; holds are deliberate.
- [ ] The asset reads at 64 px and at 40 studs in grayscale.
- [ ] Micro silhouette survives the head 40–50% rule and one-feature test.
- [ ] VFX debris is pooled and palette-matched; one accent per effect.
- [ ] LOD bands and streaming boundaries are defined and tested or marked UNTESTED.
- [ ] Decorative parts are non-query, non-touch, and shadowless.
- [ ] Frame time is measured on the lowest target device.

If a voxel asset cannot pass the 64 px test, it is not a micro asset. It is a prop with too much detail.
