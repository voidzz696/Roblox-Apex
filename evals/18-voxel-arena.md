# Case 18 — Voxel arena that streams on a phone

**Focus:** Voxel environment, modular kit, greedy meshing, streaming, lighting, VFX, performance.

## Prompt

```text
Use roblox-apex. Design a 160×160 stud voxel arena for a phone-first wave shooter:
a ruined ember fortress with three lanes, two height levels, destructible cover,
and a boss platform. It must look blocky and deliberate, not like a pile of
default parts. Give me the grid, palette, modular kit, part/mesh budget, collision
plan, lighting, destruction VFX, streaming setup, and the lowest-phone test plan.
No 80,000-part builds, no 4-stud terrain voxels as props, and no bloom on every
surface.
```

## Must include

- A **voxel contract**: grid, scope, budget, palette, method, LOD.
- **Grid arithmetic** proving the build is merged/meshed, not one part per voxel.
- A **modular kit** with 5–9 modules and a repeat rhythm.
- A **palette** of 8–16 colors, three value steps, one ember accent.
- **Lane and height metrics** tied to avatar scale and combat ranges.
- **Collision plan**: `Box`/`Hull` for props, precise only for traversal.
- **Lighting**: key time, contrast, emissive reserved for the forge.
- **Destruction VFX**: 8–24 pooled cubes, palette-matched, no per-hit parts.
- **Streaming**: `StreamingEnabled`, `ModelStreamingMode`, radius, boundary test.
- A **lowest-phone test plan** with full effects active.
- Honest note about what needs a Studio or device run.

## Must avoid

- A solid 160×160×N voxel volume built from individual parts.
- Mixing 0.5-stud props with 4-stud terrain cliffs.
- Pure black shadows with no fill.
- Bloom on every emissive-looking surface.
- One `Part` per debris cube at impact.
- Streaming enabled with no boundary or pop test.
- Claiming a frame rate that was not measured.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Level flow | Three lanes, two levels, and a boss platform read from spawn |
| Modeling | Grid arithmetic and kit modules produce a shippable mesh budget |
| Palette | Ember accent is reserved; value steps separate lanes |
| Lighting | Key/fill plan and emissive hierarchy are deliberate |
| VFX | Destruction is pooled, palette-matched, and capped |
| Performance | Streaming, collision, and phone test plan are concrete |
| Specificity | Studs, parts, tris, and radii are numbers |
| Honesty | Separates design from unrun Studio/device tests |

## Pass bar

Apex Score ≥ 85, no hard fails, and the arena plan is buildable at the stated part/mesh budget without per-voxel parts.
