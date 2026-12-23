# Voxel Spec — [Asset Name]

## Identity

| Field | Value |
|---|---|
| Use | pet / prop / character / environment module / icon |
| Fantasy | one sentence |
| Grid | one voxel size in studs |
| Method | parts / greedy mesh / texture atlas / terrain |
| Rig | rigid joints / single mesh / none |
| Source | Blender / voxel editor / Studio |

## Grid arithmetic

| Metric | Value |
|---|---|
| Voxel size (studs) | |
| Bounding box (voxels) | X ___ × Y ___ × Z ___ |
| Solid voxel count | |
| Surface voxel count | |
| Target triangles | |
| Target mesh objects | 1–4 per prop |
| Parts if built as `Part` | (must be justified) |

- Rule: one grid size per zone.
- Terrain voxels are ~4 studs and are not decorative props.

## Palette

| Role | Hex | Value step |
|---|---|---|
| Shadow | | |
| Base | | |
| Highlight | | |
| Accent | | reserved for |

- Color count: 8–16
- Pure black/white avoided: yes / no
- Atlas: ___ × ___ px, point-sampled

## Shape and read

- Primary shape:
- One silhouette feature:
- Head share (pets/characters): 40–50%
- Reads at 40 studs:
- Reads at 64 px:
- Grayscale read:
- Thinnest detail (studs): ≥ 0.2

## Construction

| Field | Value |
|---|---|
| Greedy meshing | yes / no |
| Union used | yes / no, why |
| CollisionFidelity | Box / Hull / PreciseConvexDecomposition |
| RenderFidelity | Automatic / Precise |
| Material count | 1 per mesh |
| Texture | atlas / trim / vertex tint |

## Rig and animation

| Field | Value |
|---|---|
| Joints | |
| Motor6D / AnimationController | |
| Skinning | none / yes |
| Contact snap | 2–4 frames |
| Holds | |
| Idle / move / attack / rare | |

## VFX

| Effect | Type | Count | Pooled |
|---|---|---|---|
| Debris | cubes | 8–24 | yes |
| Trail / aura | | | |
| Impact | | | |

## Performance

| Metric | Mobile | PC |
|---|---|---|
| Triangles | | |
| Mesh objects | | |
| Texture | | |
| Visible instances | | |
| Streaming mode | | |

## QA

- [ ] One grid size per zone.
- [ ] Grid arithmetic rules out one part per voxel.
- [ ] Palette is 8–16 colors with three value steps and one accent.
- [ ] Static voxels merge into 1–4 mesh objects.
- [ ] One material per mesh; color from atlas.
- [ ] Collision and render fidelity are deliberate.
- [ ] Rigid joints, no skinning unless deformation is the style.
- [ ] Reads at 64 px and 40 studs in grayscale.
- [ ] Debris is pooled and palette-matched.
- [ ] Decorative parts are non-query, non-touch, shadowless.
- [ ] Frame time measured on the lowest target phone.

## Notes / iteration log

| Date | Change | Why |
|---|---|---|
| | | |
