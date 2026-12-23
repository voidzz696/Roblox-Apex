# 04 — 3D modeling and texturing

A Roblox model is a promise: "this object is this big, made of this, used this way." Break the promise and the whole scene feels wrong, even if the topology is clean.

This reference covers scale, blockout, topology, UVs, PBR, the Blender→Roblox pipeline, CSG, LODs, and QA.

## 1. The model contract

```text
Use:        hero / character / weapon / prop / environment / modular kit
Fantasy:    what it is and what happened to it
Scale:      studs and meters, next to a known reference
Budget:     triangles, materials, texture sizes
Topology:   deforming or static, hard edges, smooth groups
UV:         texel density, atlas, trim sheet, overlap policy
Collision:  fidelity, query/touch flags, mass
LOD:        distance thresholds and what drops
Pivot:      base center, forward -Z, grid-snapped
Naming:     SM_/SK_/FX_ prefix, zone, piece, variant
```

If you cannot place it next to an avatar and defend its size, it is not modeled yet.

## 2. Scale

**1 stud ≈ 0.28 meters.** A default R15 avatar is ~5 studs tall (~1.4 m). Use that as the anchor for every prop.

| Object | Typical size (studs) |
|---|---|
| Avatar | 5 tall |
| Door | 8–10 wide × 10–12 tall |
| Crate | 4 × 4 × 4 |
| Barrel | 3 diameter × 4 tall |
| Sword | 5–7 long |
| Rifle | 4–6 long |
| Street lamp | 14–20 tall |
| Small prop (cup, tool) | 0.5–1.5 |
| Hero statue | 20–60 tall |

Rules:

- Model at **real scale** in Blender, not "I'll scale it in Studio." Scaling a MeshPart non-uniformly distorts normals and texel density.
- Use `Model:ScaleTo` for a uniform scale, then re-check collision and attachments.
- Put the pivot at the **base center** for props and architecture, at the **feet** for characters, at the **grip** for weapons.
- Roblox forward is **-Z**. Verify with `CFrame.LookVector`.
- Keep a 1×1×1 stud cube and a 5-stud avatar in the scene as references while modeling.

## 3. Blockout to final

### 3.1 Blockout

- Build with primitives and boolean-free shapes.
- Focus on silhouette, proportion, and the read at gameplay distance.
- Place it next to the avatar. If it looks wrong in grey, it will look wrong textured.
- Decide the **primary shape**, **secondary shape**, and **detail cluster** now.

### 3.2 High-poly / mid-poly

- Add the forms that change the silhouette.
- Add support loops at joints and hard edges.
- Do not add micro-detail that will be baked or textured.

### 3.3 Low-poly / game mesh

- Retopologize to the target budget.
- Keep quads on deforming surfaces; triangles are fine on static hard-surface.
- Merge hidden faces; delete interior geometry.
- Keep the normals consistent; fix flipped faces before export.

### 3.4 UV and bake

- Unwrap with consistent texel density.
- Pack UV islands with a small margin (2–4 px at 1024).
- Bake normal, ambient occlusion, curvature, and optionally position from high to low.
- Use a trim sheet for repeated architecture; use a unique atlas for hero props.

### 3.5 Texture

- Base color: the story, not the lighting. No baked shadows in base color.
- Roughness: the material's micro-surface. Metal is not always smooth; worn metal is rough.
- Metalness: 0 or 1 for most materials, with a mask for transitions. Avoid "50% metal" everywhere.
- Normal: surface detail, not form. Do not bake lighting into normal.
- Emissive: only the parts that actually emit light. Keep it small and intentional.

### 3.6 Presentation

- Turntable or 3/4 view.
- Three-point lighting: key, fill, rim.
- Neutral background; no busy scene hiding the silhouette.
- Include a scale reference (avatar, hand, door).

## 4. Topology

### 4.1 Deforming meshes

- Quads, edge loops around joints, enough loops to bend without collapsing.
- Elbows, knees, shoulders, hips, neck: 3–5 loops across the joint.
- Avoid triangles at the bend; they pinch.
- Keep the mesh watertight enough for skinning; hidden faces still cost.

### 4.2 Static hard-surface

- Triangles are fine.
- Use bevels/chamfers on hard edges to catch light; a 0.02–0.05 stud bevel reads at gameplay distance.
- Avoid non-manifold geometry and internal faces.
- Use weighted normals or custom split normals for clean shading.

### 4.3 Budgets

| Asset | Triangles (mobile) | Triangles (PC) | Mesh objects | Texture |
|---|---|---|---|---|
| Hero character | 5k–10k | 10k–25k | 3–6 | 1024–2048 |
| Enemy | 3k–8k | 8k–15k | 2–4 | 512–1024 |
| Weapon | 1k–3k | 3k–6k | 1 | 512–1024 |
| Hero prop | 800–2k | 2k–5k | 1 | 512–1024 |
| Small prop | 150–600 | 600–1.5k | 1 | 256–512 |
| Environment module | 200–1k | 1k–3k | 1 | 512 |
| Foliage card | 2–8 tris | 2–8 tris | 1 | 256–512 |

These are ceilings, not targets. A 300-tri prop with a strong silhouette beats a 3,000-tri prop with muddy detail.

**Hard engine limits (verified):** 20,000 triangles per mesh object; 4,000 per rigid accessory; **one material per mesh object**; one UV set inside 0:1; four bone influences per vertex. A character is a set of mesh objects, so split by material family instead of planning “one mesh with four materials.” See `references/18-platform-limits.md` for the full verification table, texel-density arithmetic, and the pre-flight checklist.

## 5. UVs and texel density

- **Texel density** = texture pixels per stud. Keep it consistent across assets in the same scene.
- A 1024 texture on a 4-stud prop is dense; on a 40-stud wall it is wallpaper. Use tiling/trim sheets for large surfaces.
- Verified guidance: 256 px for a 5-stud object, 512 for a 10-stud object, 1024 for a 20-stud object. Standalone images upload up to 4096, but PBR map sets are authored at 1024/512/256; extra pixels rarely survive gameplay distance.
- Pack UVs efficiently; empty space is wasted memory.
- Mirror symmetric parts by overlapping UVs **only** if the texture has no directional text/wear. Otherwise, unique UVs.
- Leave padding between islands to avoid bleeding at lower mips.
- For tiling materials, set `Texture.StudsPerTileU/V` or UV scale so the pattern matches the geometry.

## 6. PBR in Roblox

Use `SurfaceAppearance` on a `MeshPart` for full PBR:

| Map | Property | Notes |
|---|---|---|
| Base color | `ColorMap` | sRGB; no baked lighting |
| Normal | `NormalMap` | tangent-space; Y green channel convention |
| Roughness | `RoughnessMap` | grayscale; white = rough |
| Metalness | `MetalnessMap` | grayscale; white = metal |
| Emissive | `EmissiveMaskContent` | mask + `EmissiveTint`, `EmissiveStrength` |
| Alpha | `AlphaMode` | Default is `Overlay`; use `Transparency` for hard-edged cutouts with `MeshPart.Transparency = 0`; `TintMask` for selective tinting; `Opaque` only with the beta enabled |

- `SurfaceAppearance.Color` tints the base color; keep it white unless you need a variant.
- `ResampleMode` — `Default` for painted, `Pixelated` for pixel art.
- One `SurfaceAppearance` per mesh object. A mesh can only use one material, so split by material family or atlas the maps.
- For opaque props, leave `AlphaMode = Overlay` with a fully opaque color map. `Opaque` only matters when you must ignore an alpha channel, and it requires the MaterialVariant Alpha Mode beta. Transparent surfaces cost sorting and overdraw.
- `MeshPart.DoubleSided` only for cards, cloth, foliage, and thin plates. It doubles the render cost.

If PBR is too heavy for the target, use `MeshPart.TextureID` with a single baked texture and a `Material` fallback. A clean stylized texture beats a broken PBR set.

## 7. The Blender → Roblox pipeline

1. **Set up the scene**: pick one scale and write it down. Either **1 Blender unit = 1 stud** (fastest for Roblox) or **real meters with an import scale of 0.28**. Do not mix. Put the origin at the pivot.
2. **Model** with the avatar reference. Apply all transforms (`Ctrl+A` → All Transforms) before export.
3. **UV unwrap** and bake maps. Export textures as PNG (base color sRGB; normal/roughness/metalness linear).
4. **Triangulate** the final game mesh if the exporter does not; check the triangle count.
5. **Export FBX** with applied modifiers, selected objects, and the correct axis/scale for Roblox. Verify by importing and comparing to the 5-stud avatar.
6. **Import** with the Roblox 3D Importer. Set the scale explicitly; do not trust "auto."
7. **Set up** `MeshPart`: `CollisionFidelity`, `RenderFidelity`, `Anchored`, `CanQuery`, `CanTouch`, `CastShadow`, `Massless`.
8. **Add** `SurfaceAppearance` maps. Check the normal map orientation (flip green if the lighting looks inverted).
9. **Test** at gameplay distance, on mobile, with the actual lighting.

Roblox-specific import notes:

- Roblox is Y-up, forward -Z. Blender is Z-up, forward -Y. The importer handles the conversion, but verify orientation.
- Roblox caps a single mesh at roughly 20,000 triangles. Split hero assets if needed, and stay well under the cap for performance.
- Mesh parts can be scaled, but non-uniform scale distorts. Model at final proportions.
- `MeshPart.MeshContent` is the newer content property; `MeshId` still works. Keep one source of truth and set it through the importer.
- For skinned characters, use the rig/importer path, not a static mesh.

## 8. CSG (solid modeling)

Roblox's `UnionAsync`, `SubtractAsync`, and `IntersectAsync` are useful for:

- Quick blockout cuts, holes, and doors.
- Prototyping hard-surface shapes.
- Simple props where a mesh pipeline is overkill.

They are not a substitute for clean topology:

- Each operation increases triangle count and can create ugly normals.
- `CollisionFidelity` matters: `Default`/`Hull`/`Box` for simple shapes; `PreciseConvexDecomposition` for complex, at a cost.
- Avoid deep nesting (union of unions of unions). Convert to a mesh for the final asset if it will ship.
- `PartOperation.UsePartColor` and `SmoothingAngle` affect the look; set them deliberately.
- Test collision after every boolean. Invisible concave holes are a classic bug.

```lua
local union = partA:UnionAsync({ partB }, Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.RenderFidelity.Precise)
union.Name = "SM_Prop_Wall_Arch"
union.Anchored = true
union.Parent = workspace
```

## 9. LOD and optimization

- `RenderFidelity`:
  - `Precise` for hero assets close to the camera.
  - `Automatic` for most props.
  - `Performance` for distant/small props.
- `CollisionFidelity`:
  - `Box` for crates, walls, simple props.
  - `Hull` for convex-ish props.
  - `PreciseConvexDecomposition` only when the player must walk on/in the shape.
- `CastShadow = false` for small props and anything that does not need to ground itself.
- `CanQuery = false`, `CanTouch = false` for decorative geometry.
- `Massless = true` for welded decor; `Anchored = true` for static.
- Merge small props into a single mesh when they never move and share a material.
- Use `Model:ScaleTo` instead of per-part scaling for a uniform size change.
- Keep unique materials low; each material is a draw call.
- Use texture atlases and trim sheets.
- Delete hidden faces and interior geometry.

## 10. Material storytelling

A material should answer: **what is it made of, how old is it, and what forces acted on it?**

- **Metal**: scratches on edges, grime in crevices, polish where hands touch, rust where water sits.
- **Wood**: grain direction, split ends, darker joints, worn finish on high-touch areas.
- **Stone**: chipped edges, moss on the north side, staining below joints, dust on top.
- **Fabric**: sag, folds, frayed hems, dirt at the bottom, sun-fade on top.
- **Glass**: smudges at hand height, chips at edges, dust in corners, refraction only if needed.

Do not apply the same grunge overlay to every asset. Wear is a story, not a filter.

## 11. Naming and organization

```text
SM_Prop_Crate_Med_A
SM_Env_Wall_12x16_A
SK_Character_Miner
WP_Sword_Rusty_A
FX_Impact_Physical
```

- `SM_` static mesh, `SK_` skeletal, `WP_` weapon, `FX_` effect, `UI_` interface.
- Keep a `Models` folder per zone, a `Materials` folder, and a `Textures` folder.
- Name the `MeshPart` and the `SurfaceAppearance` consistently.
- Keep source files (`.blend`, `.psd`, `.spp`) outside Roblox; Studio is not version control.

## 12. Model QA

- [ ] Scale is correct next to a 5-stud avatar and a door.
- [ ] Silhouette reads in black at gameplay distance.
- [ ] Triangle count is within budget.
- [ ] Normals are consistent; no flipped faces or shading seams.
- [ ] UVs are packed; texel density matches the scene.
- [ ] Normal map direction is correct (no inverted lighting).
- [ ] Materials ≤ 2 for props, ≤ 3 for heroes.
- [ ] Collision matches the shape; no invisible walls or fall-through.
- [ ] `CanQuery`/`CanTouch`/`CastShadow`/`Massless` are set intentionally.
- [ ] Pivot is at the base/grip and grid-snapped.
- [ ] LOD/render fidelity is set.
- [ ] The model holds up at 150 px and on a phone.
- [ ] It still reads with flat lighting (no reliance on bloom).
