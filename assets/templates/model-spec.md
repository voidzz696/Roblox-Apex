# Model Spec — [Asset Name]

## Identity

| Field | Value |
|---|---|
| Use | hero / character / weapon / prop / environment / modular kit |
| Fantasy | what it is and what happened to it |
| Source file | `.blend` / `.fbx` / `.obj` |
| Roblox asset id | |
| Naming | `SM_` / `SK_` / `WP_` / `FX_` |

## Scale

| Metric | Value |
|---|---|
| Size (studs) | X ___ × Y ___ × Z ___ |
| Size (meters) | X ___ × Y ___ × Z ___ |
| Reference | avatar / door / hand / other |
| Pivot | base center / grip / feet |
| Forward | -Z |

## Budget

| Metric | Value |
|---|---|
| Triangles | |
| Vertices | |
| Materials | |
| Texture size | |
| Texture maps | base / normal / roughness / metalness / emissive |
| Collision triangles | |

## Shape

- Primary shape:
- Secondary shape:
- Detail cluster:
- Silhouette test (black):
- Reads at gameplay distance:
- Reads at 150 px:

## Topology

- Deforming / static:
- Quads/tris:
- Hard edges / bevels:
- Smooth groups:
- Hidden faces removed:

## UV

- Texel density:
- Atlas / trim sheet:
- Overlap policy:
- Padding:
- Tiling:

## Materials

| Family | Used for | Roughness | Metalness | Wear |
|---|---|---|---|---|
| | | | | |
| | | | | |

## Collision

- `CollisionFidelity`:
- `CanQuery`:
- `CanTouch`:
- `CastShadow`:
- `Massless`:
- `Anchored`:
- Collision test:

## LOD

| Distance | RenderFidelity | What drops |
|---|---|---|
| 0–40 | | |
| 40–120 | | |
| 120+ | | |

## Import checklist

- [ ] Transforms applied in Blender.
- [ ] Scale verified against 5-stud avatar.
- [ ] Orientation verified (forward -Z).
- [ ] Normals consistent.
- [ ] UVs baked and packed.
- [ ] Textures exported (sRGB/linear correct).
- [ ] `SurfaceAppearance` maps assigned.
- [ ] Collision set and tested.
- [ ] Pivot at base/grip.
- [ ] Named and parented.

## QA

- [ ] Silhouette reads in black.
- [ ] Triangle count within budget.
- [ ] No shading seams/flipped normals.
- [ ] Texel density matches the scene.
- [ ] Each mesh uses one material; the asset stays within 2–3 material families.
- [ ] Collision has no invisible walls.
- [ ] LOD/render fidelity set.
- [ ] Reads at gameplay distance and 150 px.
- [ ] Holds up on mobile.

## Notes / iteration log

| Date | Change | Why |
|---|---|---|
| | | |
