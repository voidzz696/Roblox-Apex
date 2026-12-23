# 26 — Rendering, materials, and fake shaders

Roblox does not expose custom pixel or vertex shaders. Every "shader" you ship is a **composition of engine features, textures, UV motion, geometry, and lighting**. That constraint is not a wall; it is the medium. The artists who make Roblox look expensive are not writing shaders — they are faking them with intent.

This reference covers what the engine actually supports, how to build believable surfaces, the fake-shader recipes that hold up, transparency and overdraw, and the performance rules that keep a stylized scene on a phone.

## 1. The rendering contract

```text
Look:        one sentence (wet stone, dusty sandstone, bioluminescent swamp)
Surface:     material family + texture maps + texel density
Motion:      what scrolls, pulses, or reacts, and at what speed
Light:       what is lit, what is emissive, what is baked into the texture
Fake:        which effect is a trick, and what sells it
Cost:        transparent layers, draw calls, texture memory, lights
Distance:    what drops at 40 / 120 / 300 studs
Device:      what is cut on the lowest phone
```

If you cannot say what a surface is made of and how it responds to light, a texture will not save it.

## 2. What the engine gives you

| Feature | What it is good for | Limit |
|---|---|---|
| `SurfaceAppearance` | PBR color, normal, roughness, metalness, emissive | one per mesh object; one material per mesh |
| `MaterialVariant` | reusing a material with different maps | global service, not per-part |
| `Texture` / `Decal` | flat detail, signs, grime, decals | projection artifacts on curved surfaces |
| `Beam` | energy, ropes, lasers, water jets | segment count and overdraw |
| `Trail` | weapon arcs, motion streaks | one per moving object, short lifetime |
| `ParticleEmitter` | dust, embers, debris, flipbooks | fill rate, sorting, per-particle cost |
| `Highlight` | objective outlines, x-ray | limited count, depth behavior |
| `ViewportFrame` | portraits, previews, fake parallax | render cost per frame, clone cost |
| `Atmosphere` / `Sky` / `Clouds` | depth, scale, time of day | one global stack |
| `EditableImage` | runtime paint, procedural UI | asset/permission flow; niche, test first |

- There is **no custom shader stage**. Do not promise one. If a look requires per-pixel math the engine does not expose, redesign the look around what it does expose.
- `SurfaceAppearance` maps are authored in the texture tool, not generated at runtime.
- `Lighting.Technology` is a Studio-level setting, not a scriptable property. Set it in Studio and document it.

## 3. Texture discipline

### 3.1 Texel density

| Surface | Texel density | Example |
|---|---|---|
| Hero prop | 128–256 px/stud | weapon, interactive device |
| Character | 64–128 px/stud | skin, cloth |
| Environment | 32–64 px/stud | walls, floors |
| Background | 16–32 px/stud | distant mass, cliffs |

- A 1024 texture on a 2-stud prop is 512 px/stud; the texels are smaller than the pixels on screen and the detail turns to noise.
- A 128 texture stretched over a 40-stud wall is 3 px/stud; it will look like a watercolor.
- Put the detail where the camera goes. The player's hands, the door, the loot, the face.

### 3.2 Atlas and trim

- One atlas per material family. Pack props that share a surface into one sheet.
- A trim sheet is a strip of reusable edges, bolts, and seams; UV-map many props into it. It cuts texture memory and makes a kit look coherent.
- Leave **4–8 px padding** between atlas islands to stop bleeding at distance.
- Do not rotate UV islands for no reason; it breaks the light direction baked into the normal map.

### 3.3 UV motion

`Texture` and `Decal` expose `OffsetStudsU`, `OffsetStudsV`, `StudsPerTileU`, `StudsPerTileV`, `UVOffset`, `UVScale`, and `Rotation`.

```lua
--!strict
-- Scrolling water/energy surface. One texture, one property write per frame.
local texture = script.Parent :: Texture
local speed = Vector2.new(0.08, 0.03) -- studs per second
texture.StudsPerTileU = 4
texture.StudsPerTileV = 4

game:GetService("RunService").Heartbeat:Connect(function(dt)
    texture.OffsetStudsU = (texture.OffsetStudsU + speed.X * dt) % texture.StudsPerTileU
    texture.OffsetStudsV = (texture.OffsetStudsV + speed.Y * dt) % texture.StudsPerTileV
end)
```

- Scroll **one layer**, not four. Each transparent scrolling layer is overdraw.
- Match the scroll speed to the object's scale: 0.05–0.15 studs/s for water, 0.5–1.5 for energy.
- Use a seamless tile or the seam will crawl across the surface.
- `Texture` is a projection; on a curved mesh it stretches. Use a mesh UV or a `SurfaceAppearance` there.

## 4. Fake shader recipes

Each recipe names the **trick**, the **tell**, and the **cost**. The tell is what the player reads; if the tell is weak, the trick fails.

### 4.1 Water

| Layer | Setting | Tell |
|---|---|---|
| Base | blue-green, low roughness, slight transparency | depth color |
| Scroll A | normal-ish color texture, 0.05–0.12 studs/s | surface motion |
| Scroll B | second texture, 0.03–0.08 studs/s, opposite direction | interference |
| Foam | white texture at the shoreline, 0.2–0.4 transparency | contact |
| Depth | darker color at depth; lighter at the edge | volume |

- Two scrolling layers plus foam is enough. A third layer is usually invisible and always expensive.
- Foam belongs at the **intersection**, not everywhere. A white noise texture over the whole surface reads as static.
- Do not animate the water mesh vertices on mobile; scroll the texture.

### 4.2 Fog and atmosphere

- Use `Atmosphere` for global depth: `Density` 0.2–0.4, `Haze` 1–3, `Glare` 0–0.5.
- Use **fog cards** (large soft-alpha planes) for local mist, not dozens of particle emitters.
- Fog cards: billboard or camera-facing, 2–4 per scene, 0.15–0.35 transparency, no shadows.
- Layer fog by distance: near = thin and fast, far = thick and slow.
- Do not put fog in front of the crosshair at full opacity; it eats the fight.

### 4.3 Light shafts

- A cone mesh with an additive/transparent material, a soft gradient texture, and `CastShadow = false`.
- One shaft per strong source; three shafts per room maximum.
- Animate opacity slowly (0.2–0.5 Hz); a static shaft is a decal, a fast one is a strobe.
- Cost is fill rate. On mobile, cut the cone and keep the light pool on the floor.

### 4.4 Rim and outline

- **Rim:** a slightly larger inverted-hull mesh with a dark material and `BackFaceCulling` behavior, or a `Highlight` with `OutlineColor` and no fill. Use one, not both.
- **Highlight:** `DepthMode = AlwaysOnTop` for objectives; `Occluded` for diegetic outlines. Limit to a handful of active highlights.
- **Toon edge:** a thin black outline on a mesh is a second mesh, not a shader. Budget it as geometry.

### 4.5 Damage and grime

- Decals are the cheapest story: scorch marks, bullet holes, moss, blood (within Roblox rules), footprints.
- Cap decals per surface (8–16); beyond that they z-fight and cost fill.
- Fade decals over 20–60 s or clear on respawn; a permanent bullet hole is a texture.
- Do not use decals for gameplay-critical information; they are decoration.

### 4.6 Fake reflections

- A mirrored copy of the hero object under a transparent floor is a classic; it doubles the object's cost.
- Use it only for a hero moment (a boss, a shrine), never for a crowd.
- A cubemap-like sky reflection is not available per-object; fake it with a gradient and a highlight.

### 4.7 Emissive and glow

- `SurfaceAppearance` supports an emissive mask (`EmissiveMaskContent`) plus `EmissiveStrength` and `EmissiveTint` in the current API; use it for screens, runes, and energy.
- Reserve bloom for the emissive hero surface. If every surface glows, bloom becomes fog.
- Emissive does not light the room. Add a small `PointLight` only where the glow must cast.
- Test with bloom off: the surface must still read as bright.

### 4.8 Fake glass and crystals

- `Glass` material is expensive on mobile and sorts badly with transparency. Use it for small hero props, not windows in a city.
- For windows, use a transparent `SmoothPlastic` with a subtle gradient and a frame; cheaper and more readable.
- Crystals: opaque faceted mesh + emissive edge + a small light. Do not stack glass and particles.

## 5. Transparency and overdraw

Transparency is the most common cause of a stylized scene that runs badly.

- Every transparent layer is fill rate. Ten overlapping particles at full screen is a full-screen pass ten times.
- Sort order: opaque → alpha-tested → transparent. Keep transparent objects few and small.
- Avoid full-screen transparent UI over 3D; it forces the compositor to blend the whole frame.
- `CanvasGroup` adds an offscreen pass; use it for a panel, not the whole HUD.
- Particle `ZOffset` and `LightEmission` are cheaper than adding a light.
- On mobile, reduce particle `Rate`, not just `Lifetime`; rate is what costs.

## 6. Lighting interplay

- `SurfaceAppearance` roughness decides how much the key light spreads. A rough surface with a strong normal map reads as detail; a smooth surface with the same map reads as plastic.
- Metalness without an environment map reads as dark. Roblox uses the sky/atmosphere as the environment; a black sky makes metal black.
- `SurfaceAppearance` is the standard path for normal/roughness/metalness maps on a mesh. `Texture` and `Decal` also expose normal, roughness, metalness, and emissive maps in the current API, but verify how they behave on your Studio version before building a material around them.
- Emissive surfaces do not cast light. Pair with a point light or a fake pool decal.
- `GlobalShadows` off is a style choice, not a performance switch; it changes the whole image.

## 7. Performance budgets

| Item | Mobile | PC |
|---|---|---|
| Material families per zone | 3–5 | 5–8 |
| Unique textures per zone | 4–8 | 8–16 |
| Max texture size | 512–1024 | 1024–2048 |
| Transparent layers on screen | 3–5 | 6–10 |
| Dynamic lights with shadows | 0–1 | 1–2 |
| Particles (live) | 200–600 | 800–2,000 |
| Draw calls (target) | keep under ~500 | under ~1,500 |

- These are starting targets, not guarantees. Measure on the lowest target device with the gameplay camera.
- A single 2048 texture is not automatically worse than four 512s; memory and sampling both matter.
- Merge static meshes by material. Every unique material is a draw call.
- Cut effects by distance and by screen coverage, not by a global toggle.

## 8. QA checklist

- [ ] Every surface names its material family and texel density.
- [ ] No custom-shader claim; the look is built from engine features.
- [ ] `SurfaceAppearance` maps are authored, not runtime-generated.
- [ ] Emissive surfaces still read with bloom off.
- [ ] Metal reads with the actual sky, not a black background.
- [ ] Water uses 2 scroll layers + foam, not 4.
- [ ] Fog is `Atmosphere` + a few cards, not a particle wall.
- [ ] Light shafts are capped and shadowless.
- [ ] Transparent layers are counted and budgeted.
- [ ] `Glass` is limited to hero props.
- [ ] Decals are capped and fade.
- [ ] Frame time is measured on the lowest phone at the gameplay camera.
- [ ] The scene still composes with post effects off.

If a surface only works with bloom, fog, and a color grade stacked on top, it is not a surface. It is a filter.
