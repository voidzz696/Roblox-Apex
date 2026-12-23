# Case 05 — Fishing village prop kit

**Focus:** Modeling, scale, budgets, material story, kit coherence.

## Prompt

```text
Use roblox-apex. Design a prop kit for a stylized fishing village: crates,
barrels, nets, buoys, a fish-drying rack, a small boat, a dock lamp, and a
market stall. It should feel weathered and lived-in without looking dirty or
random. Give me scale, triangle budgets, material families, wear logic, and
the Blender-to-Roblox checklist.
```

## Must include

- **Scale table** in studs and meters, anchored to a 5-stud avatar and a door.
- **Triangle and texture budgets** per prop for mobile and PC.
- **Material families** (3–6) with where each is allowed.
- **Wear logic** per material: what caused the wear, where it accumulates, what stays clean.
- **Silhouette** notes: each prop recognizable in black at gameplay distance.
- **Modularity**: what is reused, what is unique, snap grid.
- **Collision and LOD** settings per prop (`CollisionFidelity`, `RenderFidelity`, `CanQuery`, `CanTouch`, `CastShadow`, `Massless`).
- **Naming convention** (`SM_Prop_...`) and folder structure.
- **Blender pipeline checklist**: scale, transforms, UVs, bake, export, import, verify.
- **QA** for normals, texel density, z-fighting, and collision.

## Must avoid

- Random grunge overlays on every asset with no cause.
- Props with no scale reference.
- 10k-triangle crates on mobile.
- Every prop using a different material.
- "Weathered" as the only direction.
- Ignoring collision or LOD.
- A boat that cannot be entered or a dock lamp that does not light.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Modeling | Correct scale, clean silhouettes, budgets that fit a village |
| Material | Wear tells a story and varies by material, not one overlay |
| Palette | Coherent village palette with a clear accent |
| Specificity | Triangle counts, texture sizes, and collision settings are explicit |
| Performance | Kit is reusable and mobile-conscious |

## Pass bar

Apex Score ≥ 85, no hard fails, and the kit reads as one place rather than eight unrelated assets.
