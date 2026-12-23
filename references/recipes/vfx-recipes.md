# VFX recipes

Copy-ready starting points. Tune the numbers to the game's scale and pace. All durations are seconds; all sizes are studs.

## How to read a recipe

```text
Layers:   core / body / debris / light / distortion / sound
Emit:     Rate = 0 means burst via Emit(); otherwise particles per second
Life:     Lifetime range
Speed:    initial speed range
Size:     NumberSequence (start → end)
Fade:     Transparency (start → end)
Color:    ColorSequence (start → end)
Budget:   approximate live particles at peak
```

Texture tokens stand for a category, not a specific asset:

- `SPARK` — soft radial spark, 64–128 px.
- `SMOKE` — soft billow, 128–256 px.
- `FLAME` — flame/flipbook, 128–256 px.
- `RING` — thin ring/halo, 128–256 px.
- `SHARD` — sharp triangle/glass shard, 64–128 px.
- `GLOW` — soft dot, 32–64 px.
- `NOISE` — scrolling noise for beams, 128–256 px.
- `FLIPBOOK_*` — a grid sheet (2×2, 4×4, 8×8).

Use `LightInfluence = 0` for magic/energy (unlit), `1` for physical dust/smoke (lit by the world). Use `LightEmission` 0.7–1.0 for cores, 0–0.2 for debris.

## 1. Physical impact

Use for punches, bullets, hammer hits, collisions.

| Layer | Settings |
|---|---|
| Core spark | `SPARK`, `Rate 0`, `Emit 18–24`, `Life 0.20–0.40`, `Speed 18–34`, `SpreadAngle (35,35)`, `Size 0.35 → 0`, `Fade 0 → 1`, `Color white → amber`, `LightEmission 0.8`, `Acceleration (0,-60,0)`, `Drag 2` |
| Dust | `SMOKE`, `Rate 0`, `Emit 6–10`, `Life 0.40–0.70`, `Speed 3–7`, `Size 0.6 → 1.6`, `Fade 0.6 → 1`, `Color warm gray`, `LightInfluence 1` |
| Debris | `SHARD`, `Rate 0`, `Emit 4–8`, `Life 0.35–0.70`, `Speed 12–22`, `Size 0.15–0.35`, `Acceleration (0,-90,0)`, `Drag 1`, `Rotation random`, `RotSpeed ±180` |
| Light | `PointLight`, color amber, `Brightness 4–6`, `Range 12–18`, `Shadows false`, fade 0.15–0.25 |
| Sound | transient crack + body thud; pitch ±5% |

- Total: 0.6–0.9 s. Peak live particles: ~35.
- Add a scorch/crack decal at 0.8–1.4 studs, fade over 6–12 s, for permanent evidence.

## 2. Slash

Use for swords, claws, energy blades.

| Layer | Settings |
|---|---|
| Core arc | `Beam` or mesh arc, 2–3 frames, `Width0 0.6 → Width1 0.05`, `Color white → accent`, `LightEmission 1`, `Transparency 0 → 1` |
| Trail | `Trail` on blade tip + hilt, `Lifetime 0.18–0.25`, `WidthScale 1 → 0`, `Color accent`, `FaceCamera true` |
| Sparks | `SPARK`, `Emit 10–14`, `Life 0.15–0.30`, `Speed 20–30`, `SpreadAngle (20,20)`, `Size 0.2 → 0` |
| Distortion | tiny camera impulse (trauma 0.12–0.18), no FOV kick |
| Sound | sharp whoosh + metallic ring |

- Total: 0.30–0.45 s. Peak: ~14 particles + 1 trail.
- The arc must follow the weapon's actual swing path. If the trail and the blade disagree, the hit reads as fake.

## 3. Explosion

Use for grenades, barrels, boss slams.

| Layer | Settings |
|---|---|
| Flash | mesh sphere, `Scale 1 → 12` over 0.10–0.14 s, `Transparency 0 → 1`, `Color white → yellow`, `LightEmission 1` |
| Fire core | `FLAME`, `Rate 0`, `Emit 36–44`, `Life 0.30–0.60`, `Speed 20–45`, `Size 1.5 → 4`, `Color yellow → orange → dark red`, `LightEmission 1`, `Acceleration (0, 8, 0)` |
| Smoke | `SMOKE`, `Rate 0`, `Emit 14–20`, `Life 1.2–2.2`, `Speed 5–12`, `Size 2 → 6`, `Fade 0.5 → 1`, `Acceleration (0, 4, 0)`, `LightInfluence 1` |
| Debris | `SHARD`, `Emit 18–28`, `Life 0.5–1.0`, `Speed 25–50`, `Acceleration (0,-100,0)`, `Drag 1`, `RotSpeed ±360` |
| Shockwave | `RING` mesh/beam, `Scale 2 → 18` over 0.20–0.30 s, fade out |
| Light | `PointLight`, `Brightness 7–10`, `Range 24–36`, `Shadows false`, fade 0.18–0.25 |
| Camera | trauma 0.55–0.75, falloff by distance |
| Sound | boom + debris tail, delay tail 0.08–0.15 |

- Total: 2.0–2.5 s. Peak: ~90 particles. On mobile, halve the fire/smoke counts.

## 4. Muzzle flash

| Layer | Settings |
|---|---|
| Flash | 1–2 frame mesh/part, `Size 1–2`, `Transparency 0 → 1`, `Color white → orange` |
| Smoke | `SMOKE`, `Emit 2–4`, `Life 0.35–0.60`, `Speed 2–5`, `Size 0.3 → 1.0`, `Fade 0.5 → 1` |
| Sparks | `SPARK`, `Emit 4–6`, `Life 0.10–0.20`, `Speed 12–24`, `SpreadAngle (25,25)` |
| Light | `PointLight`, `Brightness 3–5`, `Range 8–12`, fade 0.05–0.08 |
| Sound | sharp crack + short tail |

- Total: 0.15–0.25 s. Peak: ~10 particles.

## 5. Dash / speed burst

| Layer | Settings |
|---|---|
| Trail | `Trail`, `Lifetime 0.20–0.30`, `WidthScale 1.2 → 0`, `Color accent`, `FaceCamera true` |
| Speed lines | `SPARK`/`GLOW`, `Rate 0`, `Emit 10–14`, `Life 0.20–0.35`, `Speed 25–40`, `Squash 2–4`, `Orientation VelocityParallel`, `Fade 0 → 1` |
| Dust | `SMOKE`, `Emit 8–12` at feet, `Life 0.35–0.6`, `Size 0.5 → 1.4`, `Speed 4–8` |
| Camera | FOV +3–5°, 0.12 s out, 0.25 s back |
| Sound | whoosh + cloth/air |

- Total: 0.35–0.5 s. Peak: ~24 particles.

## 6. Pickup

| Layer | Settings |
|---|---|
| Ring | `RING` mesh/beam, `Scale 0.4 → 2.2`, 0.25–0.35 s, fade out |
| Motes | `GLOW`, `Rate 0`, `Emit 10–14`, `Life 0.55–0.9`, `Speed 3–7`, `SpreadAngle (180,180)`, `Size 0.12 → 0.25`, `Acceleration (0, 5, 0)`, `LightEmission 1` |
| Light | `PointLight`, `Brightness 2`, `Range 8`, fade 0.2 |
| Sound | bright chime, pitch rises with rarity |

- Total: 0.7–1.0 s. Peak: ~14 particles.
- Rarity color language: common white, uncommon green, rare blue, epic purple, legendary gold. Pair with shape/beam so it is not color-only.

## 7. Heal

| Layer | Settings |
|---|---|
| Motes | `GLOW`, `Rate 20–40`, `Life 0.8–1.4`, `Speed 2–5`, `Size 0.10 → 0.25`, `Acceleration (0, 6, 0)`, `Color mint → white`, `LightEmission 0.9` |
| Ring | `RING` at feet, `Scale 0.8 → 3.0`, 0.7–0.9 s, fade out |
| Light | `PointLight`, mint, `Brightness 2–3`, `Range 8–12`, fade 0.8 |
| Sound | soft swell + sparkle |

- Total: 1.0–1.4 s. Peak: ~40 particles.
- Loop while channeling; stop with a final ring pop.

## 8. Aura

| Layer | Settings |
|---|---|
| Body | `GLOW`, `Rate 20–40`, `Life 0.6–1.2`, `Speed 1–3`, `Shape Sphere`, `ShapeStyle Surface`, `ShapePartial 0.2`, `Size 0.10 → 0.30`, `LightEmission 1`, `LockedToPart true`, `VelocityInheritance 0.5` |
| Accent | 1–2 larger motes, `Rate 2–4`, `Life 1.2–2.0`, `Size 0.3 → 0` |
| Light | subtle `PointLight`, `Brightness 1–2`, `Range 8` |
| Sound | quiet loop; stop cleanly |

- Peak: ~35 particles. Use a single emitter with a sphere shape, not dozens of attachments.

## 9. Electricity

| Layer | Settings |
|---|---|
| Bolt | `Beam`, `Width0 0.15–0.3`, `Width1 0.05`, `Segments 16–24`, `Texture NOISE`, `TextureMode Wrap`, `TextureSpeed 2–4`, `Color violet → white`, `LightEmission 1`, 0.08–0.18 s |
| Branches | 2–3 shorter beams at random angles, same material |
| Sparks | `SPARK`, `Emit 12–18`, `Life 0.10–0.25`, `Speed 25–55`, `SpreadAngle (60,60)`, `Size 0.15 → 0` |
| Light | `PointLight`, `Brightness 4–6`, `Range 12–16`, 0.08–0.12 s |
| Sound | zap + crackle, slight delay |

- Total: 0.2–0.35 s. Peak: ~18 particles + 3 beams.
- Flicker the beam width/transparency for 2–3 frames; a constant beam reads as a laser, not electricity.

## 10. Fire

| Layer | Settings |
|---|---|
| Core | `FLAME`, `Rate 30–60`, `Life 0.35–0.60`, `Speed 1–4`, `Size 0.6 → 1.4`, `Color yellow → orange`, `LightEmission 1`, `Acceleration (0, 6, 0)` |
| Flame | `FLAME`, `Rate 20–40`, `Life 0.5–1.0`, `Size 0.8 → 2.0`, `Color orange → dark red`, `LightEmission 0.8` |
| Smoke | `SMOKE`, `Rate 4–8`, `Life 1.5–3.0`, `Speed 2–5`, `Size 1 → 3`, `Fade 0.5 → 1`, `Acceleration (0, 3, 0)` |
| Embers | `SPARK`, `Rate 4–8`, `Life 0.6–1.2`, `Speed 6–14`, `Acceleration (0, 2, 0)`, `Drag 1`, `Size 0.05–0.12` |
| Light | `PointLight`, `Brightness 3–5`, `Range 12–18`, subtle flicker |

- Peak: ~80 particles. Use one emitter per layer, not one per flame.

## 11. Smoke

| Layer | Settings |
|---|---|
| Body | `SMOKE`, `Rate 10–20`, `Life 2–4`, `Speed 1–3`, `Size 1 → 4`, `Fade 0.4 → 1`, `Color dark gray`, `LightInfluence 1`, `Acceleration (0, 2, 0)` |
| Wisps | `SMOKE`, `Rate 4–8`, `Life 1.5–2.5`, `Size 0.5 → 2`, `Rotation random`, `RotSpeed ±20` |

- Peak: ~80 particles. Smoke is about volume and slow motion; do not give it high speed.

## 12. Portal

| Layer | Settings |
|---|---|
| Ring | 2 `RING` meshes rotating opposite directions, 0.8–1.2 s loop, `Color violet/cyan`, `LightEmission 1` |
| Pull | `GLOW`, `Rate 30`, `Life 0.6–1.2`, `Speed 4–8`, `Shape Disc`, `ShapeInOut Inward`, `Size 0.2 → 0.5`, `LightEmission 1` |
| Core | `Beam` or mesh disc, slow rotation, `Transparency 0.2–0.6` |
| Light | `PointLight`, `Brightness 4`, `Range 12` |
| Sound | low hum loop + whoosh on enter |

- Peak: ~40 particles. The portal must read from both sides; test the back face.

## 13. Shockwave

| Layer | Settings |
|---|---|
| Ring | `RING` mesh/beam, `Scale 2 → 20` over 0.25–0.35 s, `Transparency 0 → 1`, `Color white → accent` |
| Dust | `SMOKE`, `Rate 0`, `Emit 16–24`, `Life 0.4–0.8`, `Speed 8–16`, `Size 0.6 → 2.0`, `Fade 0.5 → 1`, `Shape Disc`, `ShapeInOut Outward` |
| Camera | trauma 0.3–0.5, falloff |

- Total: 0.5–0.8 s. Peak: ~24 particles.

## 14. Water splash

| Layer | Settings |
|---|---|
| Droplets | `SPARK`/`GLOW`, `Rate 0`, `Emit 18–24`, `Life 0.30–0.60`, `Speed 18–34`, `SpreadAngle (40,40)`, `Acceleration (0,-80,0)`, `Size 0.15 → 0`, `Color white → cyan` |
| Mist | `SMOKE`, `Emit 6–10`, `Life 0.5–1.0`, `Speed 2–5`, `Size 0.5 → 1.5`, `Fade 0.6 → 1`, `Color pale cyan` |
| Ripple | `RING` decal/mesh on the surface, `Scale 1 → 4`, 0.8–1.2 s, fade |
| Sound | splash + drip tail |

- Total: 1.0–1.4 s. Peak: ~34 particles.

## 15. Rain

| Layer | Settings |
|---|---|
| Rain | `SPARK` stretched, `Rate 200–600`, `Life 0.8–1.4`, `Speed 80–140`, `Squash 2–4`, `Orientation VelocityParallel`, `Transparency 0.4–0.7`, `Size 0.05 → 0.1` |
| Splash | `GLOW`, `Rate 20–40`, `Life 0.15–0.3`, `Speed 1–3`, at ground level |
| Fog | `Atmosphere.Density 0.3–0.45`, `Haze 1–2` |
| Sound | rain loop + occasional thunder (1–3 s delay after flash) |

- Peak: ~400–800 particles. Use a large volume around the camera, not the whole map. Disable on low graphics.

## 16. Snow

| Layer | Settings |
|---|---|
| Snow | `GLOW`, `Rate 20–40`, `Life 6–10`, `Speed 3–8`, `Rotation random`, `RotSpeed ±20`, `Size 0.08 → 0.2`, `Acceleration (0.5, -1, 0)` |
| Drift | `SMOKE`, `Rate 4–8`, `Life 4–8`, `Speed 0.5–1.5`, `Size 1 → 3`, `Fade 0.8 → 1` |

- Peak: ~240–400 particles. Use wind and rotation for life.

## 17. Boss telegraph

| Layer | Settings |
|---|---|
| Ground ring | `RING` mesh, `Scale 0.5 → 6` over 1.2–2.0 s, pulsing transparency, reserved danger color |
| Fill | flat disc, `Transparency 0.7 → 0.2`, same color |
| Particles | `GLOW` rising at the edge, `Rate 10–20`, `Life 0.6–1.0` |
| Sound | rising tone, one per telegraph, not a loop |
| Camera | focus/zoom 5–10% toward the boss, optional |

- The telegraph must be readable from any angle and never use the player's effect color.
- The impact happens exactly when the ring completes. If the ring finishes early, the attack feels unfair.

## 18. Stylized hit (no gore)

For a Roblox-appropriate hit, use:

- White/orange spark burst.
- A short impact ring.
- A few dark motes (not red fluid).
- A damage number.
- A hitstop.

Avoid realistic blood, dismemberment, or gore. Keep the rating and the audience in mind.

## Tuning knobs

- **Scale**: if the effect feels weak, increase size before count.
- **Weight**: increase lifetime and drag; decrease speed.
- **Snap**: decrease lifetime and size, increase speed.
- **Magic**: `LightEmission 1`, `LightInfluence 0`, add a ring/flipbook.
- **Physical**: `LightInfluence 1`, add debris and dust, reduce glow.
- **Readability**: cut the number of layers in half; make one layer do the job.
- **Performance**: halve counts, reduce large transparent particles, disable lights first.
