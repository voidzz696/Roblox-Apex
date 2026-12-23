# Case 21 — Hero relic warhammer model that survives mobile gameplay

**Focus:** 3D hard-surface model spec, scale, topology, UVs, PBR, pivot, attachment, collision, LOD, Blender→Roblox pre-flight.

## Prompt

```text
Use roblox-apex. Spec the 3D model and Roblox import for a hero relic
warhammer carried by a 5-stud R15 character in a phone-first action RPG.
It is seen at 8–14 studs in combat, as a 64 px inventory icon, on a 150 px
store thumbnail, and on a single showcase turntable. The team has Blender
and a phone-first performance ceiling. Give me the model contract, blockout
proportions, triangle/material/texture budgets, hard-surface topology and
bevel rules, UV and texel-density plan, PBR map setup, pivot and grip,
attachment and collision setup, LOD/render-fidelity plan, naming, export and
import steps, and a pre-flight QA checklist. No 20k-triangle prop, no
"auto-scale on import" handwave, and no claim that you imported or tested it
in Studio.
```

## Must include

- A **model contract** covering use, scale, triangle/material/texture budgets, topology, UVs, collision, pivot, LOD, and naming.
- **Scale** in studs next to a 5-stud avatar, including length, head mass, and grip position.
- **Budgets** below the engine caps: a mobile target for triangles, mesh objects, materials, and texture resolution, with headroom for combat and UI use.
- **Topology**: hard-surface triangle use, bevel/chamfer rule, weighted normals or smooth groups, hidden-face removal, no interior geometry.
- **UVs and texel density**: atlas or trim choice, padding, overlap policy, and a texture size that matches prop size.
- **PBR maps** with real names: `SurfaceAppearance`, `ColorMap`, `NormalMap`, `RoughnessMap`, `MetalnessMap`, `EmissiveMaskContent` / `EmissiveStrength`; sRGB vs linear where relevant.
- **Pivot and grip**: grip pivot in studs, forward axis `-Z`, naming with a real prefix such as `WP_`.
- **Attachment and holding**: correct runtime attachment name (for example `RightGripAttachment`), weld/Motor6D ownership, and the scale check in the character's hand.
- **Collision and flags**: collision shape, `CanCollide` / `CanQuery` / `CanTouch` / `CastShadow` / `Massless` set deliberately; triangle mesh collision is not the default for a swinging weapon.
- **LOD/render fidelity**: what changes at distance or on the turntable, and how `RenderFidelity` is set.
- **Pipeline**: Blender scale choice, applied transforms, FBX export, Studio 3D Importer, `SurfaceAppearance`, orientation/scale verification.
- A **QA checklist** covering silhouette, 64 px/150 px read, texel density, collision, grip alignment, and what still requires Studio/device verification.
- An **honest note** that the model was specified, not imported, rendered, or playtested.

## Must avoid

- Treating the 20,000-triangle engine cap as a design target.
- Multiple materials or more than one `SurfaceAppearance` on a single mesh object without splitting the mesh.
- 4K textures on a hand-sized or small hero prop.
- Lighting or ambient occlusion baked into the base-color map.
- Non-uniform scaling at runtime to "fix" import size.
- Using a default plastic look or an adjective-only material such as "ancient and mystical."
- Grip or attachment names invented instead of real R15 attachment names.
- Claiming an FBX import, Studio screenshot, or phone-frame test that did not run.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Silhouette is specific, reads in black and at 64 px, and the head/grip read at gameplay distance |
| Material | Material story is causal (wear, polish, grime) and the PBR maps describe surface, not baked lighting |
| Modeling | Proportions, topology, bevels, texel density, pivot, and collision all agree with the prop's job |
| Performance | Mobile triangle/material/texture targets leave real headroom and match the ref's budget table |
| Specificity | Every size, count, resolution, and pivot value is concrete and reproducible |
| Honesty | Separates what is specified from what must be verified in Blender, Studio, and on a phone |

## Pass bar

Apex Score ≥ 85, no hard fails, and a modeler can take the spec into Blender and the Roblox 3D Importer without making a scale, material-split, pivot, or attachment decision on their own.
