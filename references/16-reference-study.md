# 16 — Reference study and teardowns

Taste is trained, not innate. The fastest way to improve is to study great work **structurally** — not to copy its surface, but to extract the rule that made it work and translate that rule into Roblox constraints.

This reference covers how to study references, how to run a teardown, and concrete style recipes for common Roblox aesthetics.

## 1. The study protocol

For any reference, write five lines:

```text
SHAPE:    dominant geometry, edge language, repeated motif
VALUE:    darkest dark, lightest light, where focal contrast sits
COLOR:    hue family, saturation range, warm/cool split
MATERIAL: roughness bands, wear locations, detail scale
MOTION:   timing, easing, overlap, camera behavior
```

Then one sentence: **"The rule I am stealing is ______."**

Examples:

- "Large quiet shapes, one dense detail cluster at the point of interaction."
- "Every surface is one value darker than the background, except the eyes."
- "Motion is slow, then one fast accent; nothing moves at medium speed."

If you cannot write the rule, you are copying, not studying.

## 2. What to study, by discipline

| Discipline | Study | Extract |
|---|---|---|
| Animation | film fights, sports, dance, animal motion | timing, weight, arcs, overlap |
| VFX | fire, water, explosions, magic in games/film | arc, color, secondary motion |
| Level design | theme parks, cities, hiking trails | path, landmark, threshold, reveal |
| Modeling | industrial design, architecture, props | silhouette, construction, wear |
| 2D/UI | posters, signage, editorial, game HUDs | hierarchy, grid, type, contrast |
| Lighting | film, photography, stage | key, fill, rim, color script |
| Game feel | action games, fighting games | hitstop, camera, sound, feedback |

Do not study only games. The best Roblox art borrows from outside the medium.

## 3. The teardown

A teardown answers **why** a piece works, in numbers.

### 3.1 Teardown template

```text
Subject:      the work
Fantasy:      what it makes the player feel
Silhouette:   the shape that reads at distance
Value plan:   % dark / mid / light, focal contrast
Palette:      3–5 colors, temperature split
Materials:    families, wear, scale
Composition:  focal point, leading lines, negative space
Motion:       timing, easing, overlap
Translation:  how to build it in Roblox at budget
Anti-rule:    what not to copy (surface, gore, IP)
```

### 3.2 Translation, not imitation

- Keep the **rule**, change the **surface**.
- A 4K photoreal texture does not survive a 512 mobile texture; extract the value and color, not the detail.
- A film shot has no gameplay camera; re-stage the composition for third-person.
- A painting has no physics; decide what moves.

## 4. Style recipes

Concrete starting points for common Roblox aesthetics. Adjust palette and shape to the fantasy.

### 4.1 Painterly stylized

- Shape: broad, rounded, readable; few hard edges.
- Value: compressed midtones, strong focal light.
- Color: warm key, cool shadow, one saturated accent.
- Material: `SmoothPlastic` base, hand-painted textures, no PBR metal unless it is a hero.
- Motion: 12–24 fps-feel animation, smears on fast motion.
- Reference rule: "Big shapes, soft light, one hot accent."

### 4.2 Anime cel

- Shape: sharp silhouettes, angular hair/weapons, clear topline.
- Value: 2–3 flat values, hard shadow terminator.
- Color: saturated, high contrast, rim light.
- Material: unlit or low-roughness, outline via `Highlight` or inverted-hull mesh.
- Motion: snappy anticipation, held key poses, speed lines.
- Reference rule: "Read the pose in black; light is a graphic, not physics."

### 4.3 Gritty realistic

- Shape: layered, weathered, asymmetric.
- Value: deep shadow, low-key, strong rim.
- Color: desaturated base, one danger accent.
- Material: PBR, roughness variation, grime in crevices.
- Motion: weighty, slow anticipation, long recovery.
- Reference rule: "Every surface has a history of forces."

### 4.4 Toy / plastic

- Shape: chunky, rounded, exaggerated proportion.
- Value: bright, even, soft shadow.
- Color: high saturation, few hues, clean.
- Material: `SmoothPlastic`, glossy, minimal wear.
- Motion: bouncy, squash and stretch, fast settle.
- Reference rule: "Everything is a toy; weight is optional but charm is not."

### 4.5 Horror

- Shape: negative space, long corridors, threat off-frame.
- Value: 80% dark, one cold practical.
- Color: desaturated, sickly green/blue, red reserved for danger.
- Material: wet, stained, rough; sound does the work.
- Motion: slow, then sudden; camera restraint.
- Reference rule: "Show less; let the player's mind fill the dark."

### 4.6 Sci-fi industrial

- Shape: hard edges, greebles, warning stripes, repeated modules.
- Value: mid-gray base, emissive accents, strong shadow.
- Color: cool base, warm hazard, cyan/amber accents.
- Material: metal, glass, emissive strips, decals.
- Motion: mechanical, precise, pneumatic.
- Reference rule: "Function is visible; every panel has a reason."

### 4.7 Cozy / wholesome

- Shape: rounded, clustered, handmade.
- Value: soft, warm, low contrast.
- Color: pastel, warm, one gentle accent.
- Material: wood, fabric, ceramic; matte.
- Motion: gentle, slow, breathing.
- Reference rule: "Nothing is sharp; the world hugs the player."

### 4.8 Stylized tabletop / diorama

- Shape: chunky, readable at small screen size; rounded bases and clear silhouette tiers.
- Value: one warm key, cool ambient fill, deliberate dark base or table edge framing the play area.
- Color: limited 8–12 color world palette; one saturated accent reserved for interactables and danger.
- Material: matte wood, painted resin, felt, and stone; glossy only for water/glass/hero pieces.
- Motion: small stepped or snappy idle loops, gentle sway, nothing that fights readability at 200 px.
- Roblox translation: keep micro detail in textures or proxy-free meshes; playable collision stays avatar-scale.
- Reference rule: "The world is a toy you can read from across the room; key light and base silhouette sell the scale."

### 4.9 Graphic noir / high-contrast stylized

- Shape: strong silhouettes, sharp wedges, heavy negative space, selective detail clusters.
- Value: two or three values, deep shadow shapes doing compositional work.
- Color: restricted duotone or triad; one warm or neon accent as information, never decoration.
- Material: matte surfaces, hard specular only on hero props; avoid noisy grunge.
- Motion: fast snaps, held poses, hard cuts, little ease-in.
- Roblox translation: use `Highlight` or rim lighting against cool shadow; keep shadow-casting lights to 1–2; bake contrast into materials where dynamic lights are costly.
- Reference rule: "Read the frame in black first; light is a knife, not a wash."

## 5. Moodboards

- 6–12 images max; more is noise.
- Include one anti-reference.
- Annotate each image with the rule, not the vibe.
- Group by shape, value, color, material, motion.
- Delete images you cannot explain.

A moodboard is a set of decisions, not a collage.

### 5.1 Moodboard-to-contract workflow

| Step | Action | Output |
|---|---|---|
| 1. Frame | Lock gameplay camera, platform, read distance, hero moment | One-line target |
| 2. Gather | Collect 6–12 candidate images from multiple media | Raw board |
| 3. Decompose | Five-axis note per image; mark which claims are observed vs recalled | Annotation table |
| 4. Trim | Delete anything that cannot yield a rule; keep 3 references + 1 anti-reference | Trimmed board |
| 5. Extract | One transferable rule per reference; translate to Roblox budget | Transfer pack |
| 6. Test | Build a 20-part blockout or palette strip to falsify the rule | Screenshot verdict |
| 7. Hand off | Give the pack to `apex-director` and the owning specialist | Art Direction Contract inputs |

Common moodboard failures: mixing cinematic concept art with phone gameplay shots without saying which is which; collecting ten images of the same cliché; letting a saturated color moodboard bypass the value plan; saving images with no source/title; treating concept art detail that cannot survive 512 px textures as a target.

## 6. The anti-reference

The anti-reference is the generic version you refuse to make. It is not a strawman; it is the default the model would reach for.

Write it as a sentence:

```text
Anti-reference: a neon cyberpunk alley with purple fog, bloom on everything,
and no focal point — the version every AI generates.
```

Then name the opposite decision. The anti-reference is a guardrail, not a muse.

### 6.1 Anti-reference bank

| If the brief says... | The lazy default | A more intentional anti-reference |
|---|---|---|
| "Cozy game" | beige low-poly island, default Roblox sky, pastel buttons | cluttered pastel clutter with no focal prop or warm key light |
| "Dark fantasy" | purple fog, black armor, red glow everywhere | monochrome-grey dungeon with spike silhouettes and no readable value plan |
| "Cyberpunk" | neon pink/cyan tubes over default plastic | every surface emissive, illegible midground, no shadow hierarchy |
| "Anime action" | generic cel-shaded hero with unreadable effects | effects covering the contact frame and no held key pose |
| "Voxel game" | thousands of individual parts or noise-colored cubes | shader-smooth mesh called "voxel" or rainbow block explosion |
| "Horror" | dark room with jump-scare loud sound and nothing visible | pitch-black corridor with no safe readable line or sound-off cue |
| "Clean UI" | default white rounded rectangles with no hierarchy | neon gradient buttons where every action is equally loud |

## 7. Ethical and legal limits

- Do not copy assets, characters, logos, or layouts from a shipped game.
- Do not recreate a copyrighted scene; extract the rule and build your own.
- Do not use another game's UI 1:1; study hierarchy, not pixels.
- Roblox policy: no misleading thumbnails, no fake gameplay, no gore that breaks audience rules.
- Credit inspiration when it is direct; be original when it is not.

## 8. Study drills

Use these to train taste quickly:

1. **Value drill:** take a screenshot, reduce to 3 values, redraw the focal point in 60 seconds.
2. **Silhouette drill:** black out an asset; can you name it?
3. **Palette drill:** extract 5 colors from a film still; assign roles.
4. **Timing drill:** watch a fight clip at 0.25×; count anticipation, contact, recovery frames.
5. **Translation drill:** take a film shot and rebuild its composition with 20 parts at Roblox scale.
6. **Delete drill:** remove the weakest element from a scene; repeat until it stops improving.

### 8.1 Worked teardown (illustrative)

> **Tier note:** this is an illustrative decomposition written from a described scene, not a pixel measurement of a specific artwork. Treat every value as HEURISTIC until checked against an actual inspected frame.

```text
Subject:       "Dusk fishing village with a bell tower" (composite reference)
Fantasy:       quiet work under a fading sky; the village feels lived-in and a little wary
Silhouette:    crooked bell tower breaks the horizon; roofs step down toward the dock
Value plan:    ~55% dark/mid roofs and water, ~30% warm sky/pier, ~15% light accents (lanterns, windows) — HEURISTIC
Palette:       slate blue-teal (#2E3F4A), weathered wood (#6B4E36), warm rope (#C79A5E),
               lantern amber (#FFB45A accent); cool shadows, one warm light family
Materials:     wet wood, salt-stained stone, canvas awnings; wear collects at waterline and door thresholds
Composition:   dock leads to tower; negative sky frames the spire; one lit window at the focal third
Motion:        slow water drift, bell sway on gusts, lantern flicker; no motion on architecture
Translation:   tower as 3-mesh kit (base, shaft, belfry); 4-5 roof silhouettes reused with damage variants;
               lantern glow via emissive material + 2 pooled PointLights, not a light per window;
               wetness via darker roughness and reflective trim sheet, not extra geometry
Anti-rule:     do not copy the source's exact buildings, props, or layout; do not bake text into signs
```

**Teardown to Roblox decision table:**

| Study finding | Roblox constraint | Design response |
|---|---|---|
| many tiny roof shingles in the reference | 20k-triangle mesh ceiling, phone draw calls | silhouette roof planes + 2-3 shingle strips at trim scale |
| warm windows everywhere | dynamic light limits | emissive window panes + 2–4 pooled practicals |
| complex foliage silhouette | prop count and transparency | fewer, larger leaf cards or mesh clusters with LOD swaps |
| long cinematic lens | third-person gameplay camera sees wider | re-stage focal tower for 60–70° FOV and 20+ stud read |

### 8.2 30-minute study routine

1. **Pick one discipline** (shape, value, color, material, motion). Do not study "everything".
2. **Choose three sources** from different media; write their titles before analyzing.
3. **Run the five-axis protocol** for each; one rule sentence per source.
4. **Write one Roblox translation** per rule, with a budget or metric attached.
5. **Build a 20-part blockout or palette strip** that applies the rules; screenshot from gameplay camera.
6. **Compare the screenshot** to the rule; keep, adjust, or discard it. Record the discard reason.

## 9. Reference failure patterns

| Pattern | Symptom | Cause | Fix | Test |
|---|---|---|---|---|
| Vibe board | pretty images, no decisions | no five-axis decomposition | write one rule per image or delete it | explain each image in a sentence |
| Surface copy | looks like another game | copying layout/characters/details | extract rule; change subject and surface | side-by-side is clearly original |
| Cinematic-only study | looks great in stills, unreadable in play | ignored gameplay camera | re-stage for camera FOV and distance | gameplay-camera capture |
| Palette-only study | color looks right, values mud | never checked grayscale | plan 3 values before hue | desaturate screenshot |
| Texel mismatch | detailed reference detail turns to noise | copying density at 512 px | set texel density and trim scale | close-up + 64 px/150 px checks |
| Too many references | team argues about mood | no trimmed board or anti-reference | cap at 3 + 1 anti-reference | contract fields are single-valued |
| Recalled-source claim | invented study facts | citing a work not inspected | label memory-based claims; re-inspect or drop | evidence list matches sources |
| Ruleless quote | "dark and moody" | adjective substitution | rewrite as instruction with nouns and values | builder can act without asking |

## 10. Reference handoff contract

```text
TARGET:        camera / platform / read distance / hero shot
REFERENCES:    3 works with title, medium, and whether inspected or recalled
DECOMPOSITION: shape / value / color / material / motion per work
RULE:          one transferable sentence per work
TRANSFER:      shapes, palette roles with hex, value plan, material families, light key
ANTI-REFERENCE: concrete default + banned decision
UNTESTED:      what was not inspected at full resolution or in motion
```

A reference pack is done when the director can fill the Art Direction Contract without asking another aesthetic question.

## 11. Reference QA

- [ ] Three references and one anti-reference named.
- [ ] Each reference decomposed on five axes.
- [ ] One rule sentence per reference.
- [ ] The rule is translated to Roblox constraints with a budget or metric.
- [ ] The reference pack distinguishes inspected evidence from recalled analysis.
- [ ] No surface copying, IP, or asset reuse.
- [ ] Moodboard annotated and trimmed.
- [ ] The anti-reference is specific, not a strawman.
- [ ] The work can be explained without naming the reference.
