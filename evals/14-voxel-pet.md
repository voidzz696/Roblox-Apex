# Case 14 — Voxel pet for a phone hub

**Focus:** Voxel/blocky art, micro-scale readability, pet rig, animation, VFX, performance.

## Prompt

```text
Use roblox-apex. Make a legendary voxel pet for a phone-first pet simulator:
a tiny ember fox that follows the player around a busy hub. It must read at
20 studs and as a 64 px icon, look legendary without recoloring a common fox,
and survive ten pets on screen at once. Give me the grid, palette, mesh/part
plan, rig, follow behavior, animation timing, rarity cues, VFX budget, and the
visible-pet cap. No Humanoid per pet.
```

## Must include

- A **voxel contract**: one grid size, target triangle/part budget, method.
- **Grid arithmetic** that rules out one part per voxel.
- A **palette** of 8–16 colors with three value steps and one reserved accent.
- A **silhouette** with head 40–50% of height and one feature.
- **Mesh/part plan** with one material per mesh and an atlas.
- A **rig choice** (`AnimationController`, not `Humanoid`) and joint count.
- **Follow behavior**: formation slot, radius, height, frame-rate-independent smoothing, catch-up.
- **Animation timing**: idle, move, rare, equip at 30 fps.
- **Rarity cues** on shape + color + label + sound, not color alone.
- **VFX budget** per pet and a pooled trail/aura.
- A **visible cap** and update-rate plan for mobile.
- Honest note about what needs a Studio/device test.

## Must avoid

- A solid voxel build with thousands of parts.
- Pure black/white palette or a rainbow accent.
- A Humanoid on every pet.
- Ten pets chasing one point and stacking.
- A legendary that is a common recolor with a glow.
- Claiming the pet was tested in Studio if it was not.
- A 2-stud pet with unreadable fingers, teeth, and stitching.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Fox feature survives 64 px and 20 studs in grayscale |
| Palette | Ember accent is reserved and the value steps are deliberate |
| Modeling | Grid arithmetic drives a mergeable, shippable mesh plan |
| Animation | Rigid-pet timing uses snaps and holds, not smooth easing |
| VFX | One pooled trail, palette-matched, budgeted for ten pets |
| Performance | Visible cap, update rate, and no-Humanoid rule are concrete |
| Specificity | Grid, counts, radii, and timings are numbers |
| Honesty | Separates design from unrun device tests |

## Pass bar

Apex Score ≥ 85, no hard fails, and the pet plan is shippable at ten visible pets on a phone without per-pet physics or a Humanoid.
