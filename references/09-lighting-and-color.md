# 09 — Lighting and color

Lighting is the cheapest AAA upgrade and the fastest way to expose an amateur scene. Geometry tells the player what a place is; light tells them how to feel about it. This reference is the deep pass that `00` only introduces.

If you remember one rule: **light the path, shadow the threat, and make the focal point the brightest gameplay surface.**

## 1. The lighting contract

Fill this in before touching `Lighting`:

```text
Mood:         one sentence (safe / dread / triumph / melancholy / awe)
Time:         clock time and sun direction
Key:          color temperature, intensity, angle
Fill:         source, color, how much shadow it opens
Rim:          what separates hero from background
Practicals:   in-world light sources and their color
Contrast:     key-to-fill ratio (gameplay / mood)
Path light:   what the player must see to play
Focal:        the one brightest gameplay surface
Budget:       dynamic lights, shadow-casting lights, particles
Mobile:       what is removed or baked
```

A scene with no `Focal` line is lit by accident.

## 2. Roblox lighting technology

| Setting | Use |
|---|---|
| `Technology = Future` | best shadows and light bleed; the default for hero scenes |
| `Technology = ShadowMap` | cheaper than Future; good for large maps and mobile |
| `Technology = Voxel` | legacy; avoid for new work |
| `Technology = Unified` | legacy unified entry in the enum; do not choose it for new work |
| `LightingStyle = Realistic` | physically motivated falloff |
| `LightingStyle = Soft` | flatter, friendlier, stylized |

`Lighting.Technology` is a **place property, not a runtime API**. It is deprecated and marked `RobloxScriptSecurity`, so game code, plugins, and the command bar cannot read or write it reliably. Set it once in Studio's Properties panel, then test on the lowest device. `LightingStyle` is scriptable and can be part of a preset. A look that only works in `Future` on a desktop is not shipped.

## 3. The three lights plus practicals

### 3.1 Key

The key establishes direction, color, and the shape of shadow.

- One key per exterior. In Roblox this is usually the sun (`Lighting.ClockTime`, `GeographicLatitude`).
- Angle: 30–60° above the horizon for readable form; lower for drama, higher for noon flatness.
- Color: warm at dawn/dusk, neutral at noon, cool at night.
- Intensity: `Brightness` 1.5–3 for exterior daylight; lower with strong atmosphere.

### 3.2 Fill

Fill opens the shadow so the player can still read gameplay.

- Use `Lighting.Ambient` and `OutdoorAmbient` first; they are free.
- A cool fill against a warm key is the safest professional split.
- Keep key-to-fill between 3:1 and 5:1 for gameplay; 8:1+ for horror.
- Too much fill flattens form; too little hides ledges.

### 3.3 Rim / kicker

The rim separates the subject from the background.

- Place behind and above the subject, slightly to one side.
- In Roblox, use a `SpotLight`/`PointLight` for hero moments, or a bright edge material for crowds.
- Keep rim intensity below the key; it is a separator, not a second key.

### 3.4 Practicals

Practicals are in-world sources: lamps, torches, screens, neon signs, lava, windows.

- A practical must have a visible source. Light with no fixture reads as a bug.
- Match the practical's color to its emissive material.
- Use `SurfaceLight` for panels/signs, `SpotLight` for cones, `PointLight` for bulbs.
- Shadows on practicals are expensive; enable only for the hero practical.

## 4. Time of day and color temperature

| Time | Clock | Key color | Fill | Mood | Risk |
|---|---|---|---|---|---|
| Dawn | 5.5–6.5 | pale peach | cool blue | hope, quiet | low contrast |
| Morning | 7–9 | warm white | soft blue | energy, clarity | safe but plain |
| Noon | 11–13 | neutral white | sky blue | competition, mobile | flat, harsh |
| Golden hour | 16.5–18 | amber | violet-blue | heroism, nostalgia | warm cast on everything |
| Dusk | 18–19.5 | orange-red | deep blue | tension, transition | muddy midtones |
| Night | 20–4 | cool moon | near-black | mystery, stealth | crushed shadows |
| Overcast | 10–15 | gray-white | gray | melancholy, industrial | dull without composition |

Pick one and commit. "A bit of everything" reads as default.

**Temperature rule:** warm key / cool shadow, or cool key / warm accent. Do not mix three temperatures without a story reason.

## 5. Interior lighting

Interiors fail for three reasons: no bounce, no source, and no threshold.

- **Bounce:** Roblox does not path-trace. Fake bounce with a low-intensity fill `PointLight` near the floor/walls, or raise `EnvironmentDiffuseScale`.
- **Source:** every interior pool of light needs a fixture, window, or emissive surface.
- **Threshold:** transition the exposure/mood at the door. A cave mouth, airlock, or curtain is a lighting cut.
- **Depth:** light the far wall dimly so the room has a back; a single pool in black reads as a void.
- **Guidance:** put a practical at each decision point so the eye follows the path.

Interior recipe (stone hall, warm):

```text
Lighting:   ClockTime 14, Brightness 1.2, Ambient #2A2622, OutdoorAmbient #3A3430
Key:        SpotLight from a high window, #FFD9A0, Brightness 2.5, Range 30, Shadows true
Fill:       PointLight near floor center, #6B7A8F, Brightness 0.6, Range 24, Shadows false
Practical:  wall torches every 12 studs, #FF9A4A, Brightness 1.4, Range 12
Atmosphere: Density 0.25, Haze 0.8, Color #3A2A20
Bloom:      0.35 / size 20 / threshold 2.0
```

## 6. Emissive and neon discipline

`Neon` and high `LightEmission` are not paint. They are light sources.

- Neon surfaces are for accents, signage, energy, and hot cores. Large neon walls destroy value structure.
- Pair every neon color with a `PointLight`/`SurfaceLight` if it should actually illuminate.
- `LightEmission` 0.7–1.0 for cores; 0–0.2 for debris and dust.
- Do not make the floor neon unless the fantasy demands it.
- Bloom threshold should sit just under the neon value so only the hottest pixels glow.
- Neon on mobile is cheap to draw but expensive to overdraw when stacked.

## 7. The post-processing chain

Apply in this order and change one value at a time.

| Effect | Key properties | Safe range | Job |
|---|---|---|---|
| `Atmosphere` | `Density`, `Offset`, `Color`, `Decay`, `Glare`, `Haze` | Density 0.15–0.5 | depth, air, distance |
| `BloomEffect` | `Intensity`, `Size`, `Threshold` | 0.2–0.8, 16–32, 1.5–2.5 | hot cores |
| `ColorCorrectionEffect` | `Brightness`, `Contrast`, `Saturation`, `TintColor` | ±0.05, 0–0.2, ±0.15 | mood, grade |
| `SunRaysEffect` | `Intensity`, `Spread` | 0.02–0.15, 0.5–1.0 | atmosphere, not a light |
| `DepthOfFieldEffect` | `FocusDistance`, `InFocusRadius`, `FarIntensity` | Far 0.1–0.3 | subject separation |
| `BlurEffect` | `Size` | 2–8, menus only | pause/menu, never gameplay |
| `Sky` | skybox, `StarCount`, `SunAngularSize` | — | horizon and time |

**Order matters:** Atmosphere → Sky → Bloom → ColorCorrection → SunRays → DOF. A grade applied before bloom fights the bloom.

### 7.1 Color correction as a color script

- Act 1 (safe): neutral, low contrast, slightly cool.
- Act 2 (pressure): warmer, higher contrast, saturation up 0.05.
- Act 3 (climax): strongest key, deepest shadow, accent saturated.
- Resolution: return toward neutral so the player feels release.

Animate the grade only on scene transitions, not per frame. A constantly shifting grade is nausea.

## 8. Mood recipes

Concrete starting points. Adjust to the fantasy; keep the relationships.

### 8.1 Heroic golden hour

```text
ClockTime 17.4 · Brightness 2.4 · Ambient #6B5A4A · OutdoorAmbient #8A7A6A
ColorShift_Top #FFD9A0 · ColorShift_Bottom #3A2A2A
ExposureCompensation 0.1 · EnvironmentDiffuseScale 0.4 · EnvironmentSpecularScale 0.5
Atmosphere Density 0.3 · Color #F4C9A0 · Decay #6B4A3A · Haze 1.2 · Glare 0.15
Bloom 0.45 / 24 / 1.8 · ColorCorrection Brightness 0.02, Contrast 0.08, Saturation 0.05, Tint #FFF2E0
SunRays 0.08 / 0.8
```

### 8.2 Neon night

```text
ClockTime 0.2 · Brightness 1.1 · Ambient #0A0E18 · OutdoorAmbient #121A2A
ColorShift_Top #3A4A8A · ColorShift_Bottom #0A0A12
Atmosphere Density 0.4 · Color #1B2A4A · Decay #0A0F1A · Haze 0.8 · Glare 0.3
Bloom 0.7 / 32 / 1.6 · ColorCorrection Brightness −0.02, Contrast 0.16, Saturation 0.1, Tint #C8D8FF
```

### 8.3 Overcast industrial

```text
ClockTime 12 · Brightness 1.6 · Ambient #8A8F96 · OutdoorAmbient #A0A6AD
ColorShift_Top #C8CDD4 · ColorShift_Bottom #5A5F66
Atmosphere Density 0.45 · Color #B8BEC6 · Haze 1.6
Bloom 0.2 / 20 / 2.2 · ColorCorrection Contrast 0.04, Saturation −0.08, Tint #E8EEF5
```

### 8.4 Volcanic

```text
ClockTime 19.4 · Brightness 1.4 · Ambient #2A1510 · OutdoorAmbient #3A1A12
ColorShift_Top #FF6A3A · ColorShift_Bottom #1A0806
Atmosphere Density 0.5 · Color #5A2A1A · Decay #1A0806 · Haze 2 · Glare 0.2
Bloom 0.8 / 28 / 1.4 · ColorCorrection Contrast 0.18, Saturation 0.12, Tint #FFD0B0
```

### 8.5 Clean studio (mobile-first)

```text
ClockTime 13 · Brightness 2.5 · Ambient #B8C4D4 · OutdoorAmbient #D0D8E4
ColorShift_Top #FFFFFF · ColorShift_Bottom #A0AAB8
Atmosphere Density 0.15 · Color #DCE6F2 · Haze 0.4 · Glare 0.02
Bloom 0.25 / 20 / 2.0 · ColorCorrection Contrast 0.05, Saturation 0, Tint #FFFFFF
```

### 8.6 Dread (horror)

```text
ClockTime 22 · Brightness 0.6 · Ambient #0A0C10 · OutdoorAmbient #10141A
ColorShift_Top #20304A · ColorShift_Bottom #05060A
Atmosphere Density 0.55 · Color #10141A · Haze 2.4 · Glare 0
Bloom 0.15 / 18 / 2.4 · ColorCorrection Brightness −0.03, Contrast 0.22, Saturation −0.2
```

Horror is mostly **absence**: few lights, long shadow, one cold practical. Do not add fog to hide bad geometry.

## 9. Light budgets

| Metric | Mobile | PC |
|---|---|---|
| Dynamic lights in view | < 8 | < 20 |
| Shadow-casting lights | 1–2 | 2–4 |
| Emissive surfaces on screen | < 12 | < 24 |
| Atmosphere layers | 1 | 1–2 |
| Post effects active | 3–4 | 5–6 |

- Every shadow-casting light costs a shadow map. Use one key and fake the rest.
- `Shadows = false` on transient flashes.
- Lights inside `Apex_FX` are temporary; keep lifetimes short.
- On low-end, bake mood into color/material and cut dynamic lights first.

## 10. Debugging lighting

| Symptom | Cause | Fix |
|---|---|---|
| Scene is flat | no key direction / too much ambient | lower `Ambient`, set `ClockTime` and `GeographicLatitude` |
| Everything is orange | low sun + warm atmosphere + warm grade | neutralize one layer |
| Black holes in shadow | no fill, `GlobalShadows` on, dark ambient | raise `OutdoorAmbient` slightly, add bounce |
| Neon looks like paint | no bloom threshold / no light | set `LightEmission`, add surface light |
| Character is a silhouette | rim missing / subject darker than background | add rim, lift key on hero |
| Fog looks like milk | `Density` too high, `Haze` too high | lower density, use `Offset` |
| Colors shift at distance | atmosphere color too strong | desaturate atmosphere color |
| Mobile is darker | different tone mapping / device brightness | test on device, raise exposure slightly |
| Light leaks through walls | `Future` voxel leak | thicken walls, add hidden blocker, reduce range |
| Shadows crawl | low shadow softness + large map | raise `ShadowSoftness`, reduce shadow-casting lights |

## 11. Lighting QA

- [ ] The path is visible without UI.
- [ ] The focal point is the brightest gameplay surface.
- [ ] The threat is readable, even if shadowed.
- [ ] The key has a direction and a temperature.
- [ ] Key-to-fill is 3:1–5:1 in gameplay spaces.
- [ ] No large pure-black or pure-white surfaces.
- [ ] Every practical has a visible source.
- [ ] Neon is an accent, not a wall.
- [ ] The scene survives grayscale.
- [ ] The scene reads on a phone at low brightness.
- [ ] Shadow-casting lights ≤ 2–4.
- [ ] Post chain order is correct and values are inside safe ranges.
- [ ] The grade changes on transitions, not per frame.
- [ ] Interiors have a source, bounce, and threshold.
- [ ] Lighting does not hide a gameplay bug.
