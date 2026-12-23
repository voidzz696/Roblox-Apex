# 00 — Art direction: the anti-slop engine

This is the operating system behind every other reference. Read it before you make a visual decision that affects more than one asset.

## 1. Why AI art looks like AI art

It is rarely a technical failure. It is a **decision failure**. Five causes:

1. **The average reflex.** The model reaches for the most common answer: neon, bloom, smooth plastic, a symmetrical arena, a particle burst. Average is the enemy of art.
2. **Detail without hierarchy.** Fifty props at the same contrast. The eye has nowhere to land, so the scene reads as noise.
3. **Inconsistent scale.** A door the size of a hand, a texture stretched across a wall, a prop that ignores the avatar. The brain notices even when the viewer cannot name it.
4. **No material story.** Everything is the same roughness and the same wear. Surfaces do not tell you what they are made of or what happened to them.
5. **No timing.** Effects and animations start and stop at the same instant. Nothing anticipates, nothing settles, nothing has weight.

The fix is not "more detail." It is **fewer, stronger decisions, held consistently.**

## 2. The specificity ladder

Move every asset up this ladder. Stop at the highest rung the schedule allows.

| Rung | Example | Why it is weak/strong |
|---|---|---|
| 0 | "A sword" | No world, no story |
| 1 | "A rusty sword" | One adjective |
| 2 | "A rusted cavalry saber with a bent guard" | Specific object, implied history |
| 3 | "A cavalry saber repurposed as a farm tool; the guard is bent from hauling" | Object + function + history + world |
| 4 | Same, plus a matching wear pattern, repair weld, and faction color | Every surface agrees with the story |

Use rung 3 as the minimum for hero assets. Rung 4 for anything the camera lingers on.

**Naming test:** if the name could describe a thousand assets, it is not a design yet. "Sci-fi crate" fails. "Pressed-steel medkit with a snapped latch and a faded red cross" passes.

## 3. Reference protocol

### 3.1 The board

Collect **three references and one anti-reference**:

- Reference A: the **shape** reference (silhouette, proportion).
- Reference B: the **light/color** reference (mood, palette).
- Reference C: the **material/detail** reference (wear, construction).
- Anti-reference: the generic version you refuse to make.

Do not use three references from the same game. You will copy a surface instead of extracting a rule.

### 3.2 The five-axis read

For each reference, write five lines:

```text
SHAPE:    dominant geometry, edge language, repeated motif
VALUE:    darkest dark, lightest light, where the focal contrast sits
COLOR:    hue family, saturation range, warm/cool split
MATERIAL: roughness bands, wear locations, detail scale
MOTION:   timing, easing, overlap, camera behavior (for animation/FX)
```

Then write one sentence: **"The rule I am stealing is ______."** Example: "Large quiet shapes, one dense detail cluster at the point of interaction." That sentence is the design.

### 3.3 Roblox translation

Every reference must survive the engine:

- Can it be built from parts, meshes, terrain, and decals at the target budget?
- Does it need textures, or can material + color + geometry carry it?
- Does it read on a phone at 720p?
- Does it hold at the gameplay camera distance, not just in the reference photo?

If the answer is no, extract a simpler rule. Do not import a 4K photoreal surface into a 12-part prop.

## 4. Shape language

### 4.1 The three primitives

| Shape | Reads as | Use for |
|---|---|---|
| Circle / capsule | friendly, safe, soft, organic | heroes, pickups, healing, UI affordances |
| Square / rectangle | stable, heavy, industrial, defensive | architecture, cover, machines, blocks |
| Triangle / wedge | threat, speed, direction, danger | enemies, spikes, weapons, navigation arrows |

Most strong designs are **one dominant shape + one contrasting shape**. A friendly hero with a triangular weapon. A brutalist arena with a circular objective. Contrast creates story.

### 4.2 Silhouette rules

- Design in pure black. If you cannot identify the asset from its silhouette, no amount of texture will save it.
- Use **asymmetry** at the hero level. Perfect symmetry reads as a prop, not a character.
- Create **negative space** between limbs, weapons, and body. A silhouette with no gaps is a blob.
- Give each faction/enemy a unique **topline** (the outline of the head/shoulders) so it reads at distance.
- Repeat one motif three times, then stop. Three is a pattern; seven is noise.

### 4.3 Scale language

- Hero assets: 1.5–3× the avatar's height or width, so they dominate.
- Interactive props: readable at 1.5× avatar height.
- Detail props: below knee height; they support, they do not compete.
- Architecture: doors ≥ 8 studs tall, corridors ≥ 8 studs wide, ceilings ≥ 12 studs for combat spaces.

Scale contrast is a compositional tool. A tiny player in a huge doorframe communicates vulnerability before a single line of dialogue.

## 5. Value structure

### 5.1 The three-value rule

Every scene should read in three values:

- **Dark** (20–30% of frame): shadow, mass, grounding.
- **Mid** (50–60%): the world.
- **Light** (10–20%): focal point, sky, highlights.

If the frame is mostly mid, it is flat. If it is mostly light, it is washed out. If it is mostly dark, it is muddy.

### 5.2 Focal hierarchy

One primary focal point, one secondary, everything else subordinate. Create hierarchy with:

- **Contrast** — the focal point has the strongest value or color contrast.
- **Detail density** — the eye goes to the busiest area, so keep the busiest area where you want attention.
- **Motion** — animation and FX beat static detail.
- **Isolation** — negative space around the subject.
- **Lines** — architecture and light lead toward the subject.

### 5.3 The squint test

Squint at the screenshot or blur it. You should still see:

1. The focal point.
2. The path the player should take.
3. The threat.

If the blur turns into mush, the value plan is wrong. Fix values before color.

## 6. Color

### 6.1 Roles, not favorites

Assign every color a job:

| Role | Share | Job |
|---|---|---|
| Dominant | ~60% | world, atmosphere, large surfaces |
| Secondary | ~30% | architecture, props, faction identity |
| Accent | ~10% | interactables, danger, rewards, FX |
| Neutral | as needed | separation, rest, UI |

A palette with five equal colors is not a palette. It is a pile.

### 6.2 Temperature story

Pick a temperature split and hold it:

- Warm key / cool shadow (sunset, firelight, cozy).
- Cool key / warm accent (night, tech, mystery).
- Neutral key / saturated accent (clean, readable, mobile-friendly).

Temperature contrast is more readable than hue contrast at distance and survives colorblindness better.

### 6.3 Saturation discipline

- Large surfaces: low-to-mid saturation (20–55%).
- Focal accents: high saturation (70–95%).
- Shadows: shift hue, do not just darken. A warm light casts cool shadows.
- Never use pure black (`0,0,0`) or pure white (`255,255,255`) on large surfaces. Use near-black/near-white with a temperature.

### 6.4 Ready palettes

Use these as starting points, then adjust to the fantasy.

**Sunset Foundry** — warm industrial, rust, late light
`#F4E3C1` `#C97B4A` `#6B3A2E` `#2A1B18` accent `#7FD1C1`

**Neon Noir** — wet night, electric signage, deep shadow
`#0B0F1A` `#1B2A4A` `#6C4AB6` `#E23E57` accent `#66F2D5`

**Overgrown Concrete** — abandoned, moss, soft daylight
`#D9D4C7` `#8C9A7B` `#4F5D4A` `#2B2F2A` accent `#E0A458`

**Volcanic Ash** — heat, soot, danger
`#1A1514` `#3B2A26` `#8C3B2A` `#D96C3B` accent `#F2C14E`

**Clean Studio** — readable, friendly, mobile-first
`#F2F4F7` `#C9D1DB` `#6B7A8F` `#22303F` accent `#4C9AFF`

**Bone Orchard** — pale, eerie, organic
`#E8E1D3` `#B9AE9A` `#6E6253` `#2F2A25` accent `#8E3B46`

In Roblox:

```lua
local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local PALETTE = {
	dominant = hex("#F4E3C1"),
	secondary = hex("#C97B4A"),
	dark = hex("#2A1B18"),
	accent = hex("#7FD1C1"),
}
```

### 6.5 Colorblind check

- Do not encode "enemy vs. ally" in red vs. green alone.
- Pair color with shape, icon, motion, or value.
- Test with a grayscale screenshot and a deuteranopia simulation.
- Danger should still read as danger in grayscale.

## 7. Material story

### 7.1 Three families per zone

Pick three material families and enforce them. Example for a fishing village:

1. **Weathered wood** — docks, hulls, crates, signs.
2. **Wet stone** — seawall, foundations, paths.
3. **Salt-bleached metal** — nails, rails, tools, lamps.

Anything that is not one of the three needs a story reason. This single constraint does more for cohesion than any texture pack.

### 7.2 Wear logic

Wear must be caused:

- **Edges** wear from handling and impact.
- **Bottoms** wear from ground contact.
- **Crevices** collect grime.
- **Tops** bleach and collect sun/rain.
- **Joints** rust, chip, or loosen.

Random noise is not wear. Wear is a history of forces.

### 7.3 Detail scale

Use three scales:

- **Macro** (1–10 studs): shape, mass, silhouette.
- **Meso** (0.2–1 stud): panels, seams, trim, bolts.
- **Micro** (<0.2 stud): scratches, grain, decals.

If the camera never gets close enough to see micro, do not spend geometry or texture memory on it. Bake it into a texture or omit it.

### 7.4 Roblox material reality

- `SmoothPlastic` is the safest base; it takes lighting and color cleanly.
- `Metal`, `Concrete`, `WoodPlanks`, `Brick`, `Cobblestone` carry strong built-in detail. Use a few, at consistent scale.
- `Neon` is a light source, not a paint. Use it for accents, signage, energy, and hot cores. Large neon surfaces destroy value structure.
- `Glass` needs a reason and a transparency budget. Stacked glass causes sorting artifacts.
- `ForceField` and `MaterialVariant` are special-purpose. Do not use them as generic shine.
- Texture/UV scale must match geometry scale. A brick texture stretched over a 40-stud wall reads as wallpaper.

## 8. Lighting

### 8.1 The three lights

- **Key** — the main light, establishes direction, color, and shadow shape.
- **Fill** — softens shadow, reveals form, usually cooler and dimmer.
- **Rim / kicker** — separates the subject from the background, usually behind and above.

In Roblox, the key is usually `Lighting` sun/moon or a `SpotLight`/`SurfaceLight`. Fill is `Lighting.Ambient`/`OutdoorAmbient` and bounce. Rim is a deliberate `PointLight` or a bright edge material.

### 8.2 Contrast ratio

- Gameplay-critical spaces: 3:1 to 5:1 key-to-fill. Readable, still dimensional.
- Horror/mystery: 8:1 to 20:1. Shapes disappear; use sparingly.
- Mobile-friendly: 2:1 to 4:1. Low dynamic range survives bad screens.

If the player cannot see the platform edge, the lighting is wrong, no matter how cinematic it looks.

### 8.3 Time of day is a design decision

| Time | Use for | Risk |
|---|---|---|
| Dawn | hope, beginning, softness | low contrast, sleepy |
| Noon | clarity, competition, mobile | flat, harsh |
| Golden hour | heroism, nostalgia, beauty | warm cast on everything |
| Dusk | transition, tension | muddy midtones |
| Night | mystery, neon, stealth | readability, crushed shadows |
| Overcast | melancholy, industrial, neutral | dull without composition |

Pick one and commit. A scene that is "a bit of everything" reads as default.

### 8.4 Roblox lighting stack

A complete look is more than `Lighting.Brightness`:

- `Lighting` — `ClockTime`, `Brightness`, `Ambient`, `OutdoorAmbient`, `ColorShift_Top/Bottom`, `EnvironmentDiffuseScale`, `EnvironmentSpecularScale`, `ExposureCompensation`, `GlobalShadows`, `ShadowSoftness`.
- `Atmosphere` — `Density`, `Offset`, `Color`, `Decay`, `Glare`, `Haze`.
- `BloomEffect` — `Intensity`, `Size`, `Threshold`.
- `ColorCorrectionEffect` — `Brightness`, `Contrast`, `Saturation`, `TintColor`.
- `DepthOfFieldEffect` — `FocusDistance`, `InFocusRadius`, `FarIntensity`, `NearIntensity`.
- `SunRaysEffect` — `Intensity`, `Spread`.
- `Sky` — skybox assets, `StarCount`, `SunAngularSize`, `MoonAngularSize`.

Change one variable at a time and screenshot. Lighting is where amateur scenes most often become "AI slop": max bloom, max saturation, no shadow discipline.

## 9. Composition

### 9.1 Framing

- Put the focal point off-center (rule of thirds) unless the genre demands symmetry (boss arena, shrine, menu).
- Use foreground, midground, background. A flat scene has only one plane.
- Frame the subject with architecture, foliage, or negative space.
- Leave room in the direction of motion or gaze.

### 9.2 Leading lines

Paths, rivers, cables, light strips, roof lines, and railings should point toward the objective. If they point at a wall, the player will follow them into a wall.

### 9.3 Landmarks

A map needs one landmark visible from most of the playable space. It answers "where am I?" without a minimap. Make it:

- Unique in silhouette.
- Visible above the local geometry.
- Lit differently from its surroundings.
- Reachable, or clearly a distant goal.

### 9.4 Negative space

Empty space is not unfinished. It is rest. It makes the detailed areas feel detailed. A map with no negative space is a closet.

## 10. Iteration protocol

1. **Three thumbnails** — 2 minutes each, grayscale, different compositions. Pick one.
2. **Two comps** — rough color/value, gameplay camera. Pick one.
3. **One finish** — detail, material, light, FX.
4. **Screenshot at gameplay distance** after each pass. Compare side by side with the reference.
5. **Delete the weakest element** before adding a new one.
6. **Stop at 90%** — the last 10% is polish that usually makes it worse. Spend that time on readability and performance instead.

## 11. The taste checklist

Before you call an art pass done:

- [ ] The silhouette reads in black.
- [ ] The frame reads in grayscale with three values.
- [ ] The focal point is obvious in under one second.
- [ ] The palette has a 60/30/10 split and a temperature story.
- [ ] There are no more than 6 material families in the zone.
- [ ] Wear is caused, not random.
- [ ] The key light has a direction and a color temperature.
- [ ] Shadows are doing compositional work, not just existing.
- [ ] Scale is consistent with the avatar and the architecture.
- [ ] The scene has negative space.
- [ ] One detail cluster draws the eye; the rest supports it.
- [ ] Nothing is pure black or pure white on a large surface.
- [ ] The gameplay path is visible without UI.
- [ ] The style survives a 150 px thumbnail.
- [ ] You can name the anti-reference you avoided.
