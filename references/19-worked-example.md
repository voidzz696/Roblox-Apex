# 19 — Worked example: Emberfall boss arena

One brief, carried through every discipline. This is the reference you read when you understand the rules but still need to see the order of decisions, the numbers, and the trade-offs.

> This is a **worked design walkthrough**, not a claim of a live playtest. The numbers are arithmetic from the constraints, the timings, and the budgets. The test section is a plan with pass criteria, not a report of results. Where a real project would have measurements, this document says so.

## 1. The brief

```text
Game:        Emberfall, a stylized third-person action RPG
Slice:       3-minute boss encounter, 1–4 players
Platform:    phone-first, then PC and console
Camera:      third-person, 12–18 studs behind, 15° down, FOV 70
Fantasy:     hold the line in a dying forge
Hero moment: the furnace heart cracks open and the ash geyser backlights the party
Ceiling:     60 fps on a mid-range phone; 30 fps floor
Team:        one artist, one animator, one programmer, 6 weeks
```

The team cannot build a second boss, a phase-three escalation, or a full cutscene. The slice must prove the fantasy with one arena, one boss, one parry, and one hero moment.

## 2. Frame

- **10-second verb:** dodge the slam, close distance, punish the heart.
- **Hero moment:** the heart crack + geyser. Everything else exists to make that frame readable.
- **Performance ceiling:** 60 fps on a mid phone with 4 players and 10 concurrent effects. That rules out real-time volumetric fog, many shadow-casting lights, and a 30k boss.
- **Camera:** third-person, 14 studs behind the player, 15° down, FOV 70. The arena must read from that height, not from a cinematic drone.
- **Constraint that changes the architecture:** 4-player co-op means the boss telegraph must be readable from four camera angles, and the heart must not be blocked by other players.

## 3. Art Direction Contract

```text
FANTASY:        Hold the line in a dying forge; warmth is safety, white is danger.
CAMERA:         14 studs behind, 15° down, FOV 70; boss fills 35–55% of frame height.
READ:           (1) the heart weak point, (2) safe ground, (3) the next attack direction.
PALETTE:        charcoal 60 / ember 30 / furnace-white 10; banned: pure cyan #00FFFF.
SHAPE:          hero = vertical anvil; threat = low wide wedge; environment = broken rings.
LIGHT:          low warm key from the forge, cool fill from the collapsed roof, 4:1.
MATERIAL:       basalt, oxidized iron, ash cloth; nothing else.
HERO MOMENT:    heart crack + ash geyser backlight; party reads as silhouettes.
ANTI-REFERENCE: the generic Roblox lava obby — red point lights, stock fire particles, no value plan.
```

Every later decision is tested against this card. If a choice does not serve “hold the line in a dying forge,” it is cut.

## 4. Evidence: three references and one anti-reference

| Reference | Extract the rule, not the surface |
|---|---|
| *Hades* (Supergiant) | Telegraphs are shape + color + timing, and the safe answer is visible before the attack lands. |
| *Shadow of the Colossus* (Team Ico) | Scale comes from negative space and a low camera, not from more detail on the boss. |
| *Dark Souls III* — bonfire rooms | Warm key against cool shadow gives safety a temperature; the exit is a light shape. |
| Anti-reference: generic lava obby | Red lights everywhere, no focal hierarchy, particles used as decoration. |

The extracted rules:

1. **One reserved threat color** (ember-orange) and one reserved weak-point color (furnace-white). Never use them for rewards.
2. **The safe answer is a shape on the floor**, not a UI arrow.
3. **Scale is composed**: low camera, wide arena, narrow boss waist, large negative space above.
4. **Warm = safety, cool = exposure.** The entrance is warm; the outer ring is cold.

## 5. Blockout

### 5.1 Metrics

| Element | Value | Reason |
|---|---|---|
| Arena | 64 × 64 studs | Fits 4 players and a 18-stud boss without camera clipping |
| Boss height | 18 studs | 3.6× the 5-stud avatar; reads as a giant without hiding the heart |
| Safe ring | 7 studs wide | Enough to circle-strafe; narrow enough to feel pressure |
| Cover | 7 studs high, 6 wide | Blocks line of sight; not vaultable at JumpPower 50 (≈6.4 studs) |
| Lanes | 12 studs | Two players can pass; one boss arm cannot |
| Camera distance | 14 studs | Boss fills 35–55% of frame height at FOV 70 |
| Entrance sightline | boss heart + exit | The player sees the goal and the weak point on spawn |

### 5.2 Beat chart

```text
0:00  Enter → see boss silhouette, heart, and exit
0:10  Phase 1: slam → sweep → ground pound, one at a time
0:45  First furnace vent: safe ring heats, forcing movement
1:15  Phase 2: arena contracts, cover becomes scarce
1:45  Heart exposed: 12-second punish window
2:15  Phase 2 repeat with one new combination
2:45  Heart crack → ash geyser → finish
```

The beat chart is a sequence of **decisions**, not a list of props. Each beat changes where the player stands or what they can punish.

## 6. Pass 1 — Silhouette

Build the ugliest playable version at correct scale. No textures, no particles.

- Boss silhouette: a vertical anvil torso on a narrow waist, two low wedge arms, a circular hole at the chest. The hole is the only bright shape.
- Player silhouette: R15 + one shoulder mantle, so the player reads against the boss.
- Arena silhouette: broken rings, not a flat circle. The rings give the eye distance and cover.
- Check in pure black at 40 studs. The heart hole must read as a hole, not a dark spot.

**Result:** the boss reads, but the arms disappear against the torso at 40 studs. Fix: widen the arm wedges by 1.5 studs and add a 0.4-stud gap at the shoulder. The gap is the silhouette, not a detail.

## 7. Pass 2 — Value

Three values, no color:

| Surface | Value | Job |
|---|---|---|
| Floor | 22–28% | Grounds the fight; never pure black |
| Walls / cover | 40–48% | Frames the arena; recedes |
| Boss body | 12–18% | Dominant mass |
| Heart | 100% | The only white shape |
| Safe ring | 30% + emissive edge | Reads without UI |

Check in grayscale and at 150 px. The heart is the brightest gameplay surface; the exits are the second brightest. If the floor is brighter than the heart, the value plan is inverted.

## 8. Pass 3 — Color

```text
Charcoal  #1A1512  60%  floor, walls, boss body
Ember     #C24A22  30%  forge light, threat telegraph, damage
Furnace   #FFD9A0  10%  heart, safe-ring edge, hero moment
Cool fill #4A6A8A  fill only, never a large surface
Banned    #00FFFF  never; it steals the threat language
```

- Threat telegraphs use ember-orange **and** a rising wedge shape. Color alone is not enough.
- The heart uses white **and** a slow pulse **and** a hole silhouette. A colorblind player still sees the shape and motion.
- Warm/cool split: warm key on the inner ring, cool fill on the outer ring. The temperature tells the player where safety is.
- No large surface is pure black or pure white. The heart is small and hot, not a white wall.

## 9. Pass 4 — Material

Three families, each with a story:

| Family | Look | Wear logic | Texel density |
|---|---|---|---|
| Basalt | Dark, rough, chipped | Chips on edges, dust on top, moss in the cold ring | 64 px/stud |
| Oxidized iron | Warm dark metal, rough | Scratches at hand height, rust where water sits, polish at the heart rim | 128 px/stud on hero |
| Ash cloth | Matte, soft, faded | Frayed hems, dirt at the bottom, sun-fade on top | 64 px/stud |

- The boss is 4 mesh objects: body 6,200 tris, armor 1,800, heart 900, chains 700. Total 9,600. Each has one material and one 1024 map set.
- Arena kit: 8 modules, 400–900 tris each, one 512 texture, one material.
- Do not apply the same grunge overlay to basalt, iron, and cloth. Wear is a story, not a filter.
- The heart rim is the only polished metal. Polish marks where the player should hit.

## 10. Pass 5 — Light

```text
ClockTime            18.2
Brightness           2.0
Ambient              #241A16
OutdoorAmbient       #3A2A22
ColorShift_Top       #FFB070
ColorShift_Bottom    #2A1A16
ExposureCompensation 0.05
EnvironmentDiffuse   0.35
EnvironmentSpecular  0.45
Atmosphere           Density 0.35, Color #3A2418, Decay #1A0E0A, Haze 1.2, Glare 0.1
Bloom                0.40 / 24 / 1.8
ColorCorrection      Brightness 0.02, Contrast 0.10, Saturation 0.05, Tint #FFF0E0
SunRays              0.04 / 0.6
```

- Key: low warm forge light from camera-left. Fill: cool blue from the collapsed roof. Rim: a furnace-white practical behind the heart.
- Key-to-fill ≈4:1 on the boss; 3:1 on the safe ring so the player can read footing.
- Practicals: four forge vents, one heart brazier. Every pool of light has a fixture.
- Shadow-casting lights: 1 (the key). The rest are non-shadow fill and emissive.
- Technology: set `Future` manually in Studio. It is not scriptable, so it cannot be part of the preset code.
- Check: the path is visible without UI; the heart is the brightest gameplay surface; the threat is readable in shadow.

## 11. Pass 6 — FX

Six effects, each with a job:

| Effect | Job | Arc | Budget |
|---|---|---|---|
| Forge idle | ambience | 2.4 s loop: ember rise → drift → fade | 1 emitter, 40 particles |
| Slam telegraph | danger | 0.8 s ring fills, wedge rises, 3 pulse ticks | 1 beam ring, 1 emitter |
| Slam impact | impact | 0.05 s core → 0.25 s debris → 0.55 s dust | 1 light, 14 parts, 3 emitters |
| Heart crack | reward | 0.1 s flash → 0.4 s crack → 1.2 s geyser | 2 emitters, 1 light, 1 beam |
| Phase transition | state change | 1.5 s vent flare, screen-edge heat | 4 emitters, 2 lights |
| Player parry | feedback | 0.08 s spark → 0.15 s ring | 1 emitter, 1 light |

- Peak live particles: 420 on mobile (budget < 800). Transparent layers: 3 (budget < 4).
- The slam ring is a **shape on the floor**, not a UI arrow. The inner edge is the safe line.
- The heart crack uses the reserved furnace-white; it never appears on a normal hit.
- The geyser is backlit by the heart, so the party reads as silhouettes. That is the hero moment, not a particle count.
- Cleanup: pooled parts, 0.55 s hard lifetime, no part created at the moment of impact.

## 12. Pass 7 — Animation

At 30 fps:

| Clip | Frames | Timing | Notes |
|---|---|---|---|
| Boss slam | 46 | windup 24, active 6, recovery 16 | Contact on frame 24, not frame 30 |
| Boss sweep | 38 | windup 18, active 5, recovery 15 | Low, wide, readable from four cameras |
| Player dodge | 22 | i-frames 4–14, recovery 15–22 | 0.33 s of invulnerability |
| Player parry | 18 | active 3–8, recovery 9–18 | Rewards timing, not spam |
| Hit reaction | 12 | snap 2, hold 4, recover 6 | Directional; no full-body flop |
| Death | 40 | collapse 12, settle 16, hold 12 | Cut if time is short |

- Anticipation is 1–2 frames of opposite motion. The slam raises the arm 2 frames before the downswing.
- Contact frame = damage frame = VFX frame = sound frame = camera-shake frame. One frame, five systems.
- Hitstop: 3 frames (0.1 s) on heavy hits, 1 frame on light hits.
- Camera trauma: 0.35 on slam, 0.15 on parry, 0 on movement.
- Foot plant: WalkSpeed 16, 1.1 s cycle, ~8.8 studs per step. The foot is planted for the full contact phase.
- Test at 0.25× playback and in first person; the boss arm must not clip the camera.

## 13. Pass 8 — Juice

- Hitstop before the damage number, not after.
- Camera shake decays with trauma²; no shake on every action.
- Sound: transient at 0 ms, body at 20 ms, tail at 80 ms. The tail carries the size.
- UI: boss bar chips in 0.15 s; damage numbers rise 24 px and fade in 0.4 s; parry prompt is a 48 px icon, not a sentence.
- Reward: the heart crack gets the only full-screen flash and the only furnace-white burst.
- Accessibility: critical cues are shape + motion + sound; color is never the only channel.

## 14. Asset specs

### Boss

```text
Role:        boss / furnace golem
Rig:         custom, 26 bones, R15-compatible proportions
Height:      18 studs (3.6× avatar)
Silhouette:  vertical anvil + narrow waist + circular heart hole
Palette:     basalt #1A1512, iron #3A2A22, ember #C24A22, heart #FFD9A0
Materials:   basalt, oxidized iron, ash cloth
Skinning:    4 influences max, 3–5 loops at shoulders/elbows/hips
Attachments: Heart_Att, RightGrip_Att (for the slam VFX), Head_Att
Face:        none (committed mask)
Budget:      9,600 tris across 4 mesh objects; 1024 PBR each
LOD:         chains drop at 60 studs; heart emissive stays
```

### Arena kit

```text
Modules:     8 (floor ring, wall, broken column, forge vent, cover, stair, gate, rubble)
Grid:        4 studs
Metrics:     ring 64×64, cover 7×6, lane 12, safe ring 7
Materials:   basalt, iron, ash
Textures:    512 per module, 64 px/stud
Budget:      400–900 tris per module; 18 props in view
```

### UI

```text
Boss bar:    480×28 px, top-center, CoreUISafeInsets
Party:       3 × 64×64 px, bottom-left
Damage:      18 px, 0.4 s rise/fade, max 12 live
Parry:       48 px icon + 0.15 s ring, never a paragraph
Contrast:    4.5:1 body, 3:1 large text/icons
Tap:         dodge ≥ 64 px; pause ≥ 48 px
```

### Audio

```text
Slam:        transient 0 ms, body 20 ms, tail 80 ms, total 0.9 s
Heart crack: glass crack + sub boom + choir air, 1.6 s
Music:       32 s loop, 3 stems (explore / combat / boss)
Ambience:    forge rumble + ash wind, crossfade at the gate
Mix:         Master / Music / SFX / UI; gameplay cues duck music 3 dB
Budget:      < 16 concurrent mobile; < 8 3D loops
```

## 15. Slop audit

Score 0–10 per category. The average is the Apex Score. Do not round up.

| Category | Blockout | After passes | Reason |
|---|---:|---:|---|
| Readability | 4 | 9 | Heart, safe ring, and threat read in grayscale at 40 studs |
| Palette | 3 | 8 | 60/30/10 holds; one banned color; threat color reserved |
| Lighting | 4 | 9 | Key/fill/rim with a temperature story; one shadow light |
| Material | 3 | 8 | Three families; wear logic; no shared grunge |
| Modeling | 4 | 8 | Silhouette-first; 9.6k boss; clean split by material |
| Animation | 4 | 9 | Contact on frame 24; hitstop; directional reactions |
| VFX | 3 | 8 | Six effects with jobs; peak 420 particles; pooled |
| Level flow | 5 | 8 | Beat chart, sightlines, cover; lacks a second traversal idea |
| UI/2D | 4 | 8 | Boss bar, party, prompt; mobile safe area; no states for shop |
| Performance | 5 | 8 | Budgets set; not measured on device yet |
| **Apex Score** | **3.9** | **8.3** | Strong, not portfolio. Two honest gaps below. |

Why it is not 92+: the boss silhouette is a recognizable golem archetype, and the arena has one traversal idea (circle-strafe) rather than two. A portfolio version would add a vertical layer and a second weak point that changes the path.

## 16. Test plan (not a claim of results)

| Test | Method | Pass criteria |
|---|---|---|
| Frame time | MicroProfiler on the lowest target phone, 4 players, 10 impacts | ≤ 16.6 ms average, no > 33 ms spike |
| Readability | Grayscale screenshot at 150 px and at gameplay camera | Heart + safe ring + threat read in < 1 s |
| Colorblind | Deuteranopia/protanopia simulation | Threat and reward still distinguishable by shape/motion |
| Foot slide | 0.25× playback, WalkSpeed 16 | No visible slide during contact phase |
| Combat fairness | 150 ms simulated ping, 20 parries | Parry window feels consistent; no client-authoritative hits |
| Mobile UI | 360×640, topbar visible, thumb input | No critical control under notch/topbar; ≥ 48 px targets |
| Audio | Phone speaker, 16 concurrent sounds | Telegraph audible over music; no clipping |
| Memory | 10-minute soak, 4 players | No monotonic climb; texture memory within budget |
| Streaming | Slow network, streamed-out arena | No fall-through; no references to streamed-out parts |

What is **not** tested here: real device thermals, a live 4-player network session, loudness on a actual phone speaker, and colorblind players. Those require a build and a device. Do not claim them.

## 17. Cut list and ship spec

**Cut in this order if time slips:**

1. Phase 3 escalation.
2. Second boss / variant.
3. Destructible pillars.
4. Custom death animation (use a shared one).
5. Voiced barks (use text + stingers).

**Never cut:** the heart crack, the ash geyser, the parry, the contact-frame sync, or the safe-ring read. Those are the fantasy.

**Ship spec:**

```text
Arena:       64×64 studs, 7-stud safe ring, 7×6 cover, 12-stud lanes
Boss:        18 studs, 9,600 tris, 4 mesh objects, 1024 PBR, 26 bones
VFX:         6 effects, 420 peak particles, 3 transparent layers, 1 shadow light
Animation:   46-frame slam, contact frame 24, 3-frame hitstop, trauma 0.35
Audio:       0.9 s slam (0/20/80 ms layers), 32 s music loop, 3 stems
UI:          480×28 boss bar, 48 px parry prompt, CoreUISafeInsets
Performance: 60 fps target, 30 floor, < 16 concurrent sounds mobile
```

## 18. What a specialist would still catch

- The boss arm’s silhouette gap may read as a modeling error at 40 studs if the gap is too clean. Break it with a chain.
- The heart’s white may blow out on OLED phones. Clamp `LightEmission` and check bloom threshold.
- The ash geyser may occlude the boss’s next telegraph. Time it after the punish window, not during.
- The forge key may tint the player’s skin orange. Add a neutral rim on the player or reduce key saturation.
- The parry prompt may become wallpaper after 20 parries. Fade it after mastery, keep the sound.
- The safe ring may be too safe. Add a heat tick that forces movement without becoming a timer.

That list is the difference between “looks good” and “plays well.” A specialist does not stop at the screenshot.

## 19. Reusable rules

1. **Write the hero moment before the asset list.** It decides what gets detail and what gets cut.
2. **Compose scale with negative space.** A bigger boss is not more triangles; it is a lower camera and a smaller player.
3. **One reserved color per meaning.** Threat, reward, and safety each get one channel; never reuse them.
4. **Blockout the beat chart before the kit.** A beautiful arena with no decisions is a diorama.
5. **Sync the contact frame across five systems.** Damage, VFX, sound, camera, and hitstop on the same frame.
6. **Budget the whole character, then split by material.** The per-mesh cap is not a per-character budget.
7. **Measure or say “unmeasured.”** A performance claim without a device is a guess.
8. **Cut in a fixed order.** A cut list decided under pressure is a project failure.
