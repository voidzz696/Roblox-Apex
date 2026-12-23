# 24 — 2D animation and sprite motion

2D animation in Roblox is not a downgrade of 3D. It is a different budget: no deformation, no lighting response, no camera parallax. Every gram of weight has to come from **timing, silhouette, and spacing**. A sprite run that looks cheap usually has correct drawings and wrong frame timing.

This reference covers sprite sheets, timing charts, pixel animation, cutout rigs, UI motion, 2D VFX flipbooks, Roblox implementation, export, and the tests that catch a dead cycle before it ships.

## 1. The 2D animation contract

```text
Clip:        name and job (run / attack / hit / idle / UI)
Format:      frame-by-frame / cutout / tween / flipbook
Canvas:      frame size in px, power-of-two sheet
Rate:        fps the clip is authored at, not the display fps
Frames:      count per phase: anticipation / contact / recovery / hold
Loop:        yes/no, seam frame, duplicate first frame?
Pivot:       feet / center / grip, in pixels
Palette:     max colors, outline rule, dither rule
Motion:      the one readable change per frame
Events:      frame numbers that fire sound, damage, or FX
Export:      1x/2x, sheet layout, padding, filter mode
Test:        0.25x, 64 px, silhouette, seam
```

If you cannot name the **contact frame**, the clip is a slideshow.

## 2. Frame rate is a style decision

| Style | Author at | Display at | Why |
|---|---|---|---|
| Pixel art | 8–12 fps | 8–12 fps | Holds are part of the look; smoothing kills it |
| Hand-drawn | 12–24 fps | 24–60 fps | Drawings carry the timing; display can interpolate |
| Cutout / rig | 24–30 fps | 30–60 fps | Tweens fill between poses |
| UI motion | 30–60 fps | 60 fps | Motion is tweened, not drawn |
| VFX flipbook | 16–30 fps | 30–60 fps | The effect's arc decides the rate |

Do not author a pixel run at 60 fps. You will draw 60 nearly identical frames and the result will look like a sliding photograph.

## 3. Timing charts before drawing

A timing chart is a row of marks that says where each drawing sits in time. Fill it in before the art:

```text
Run (8 frames, 12 fps, 0.67 s cycle)
1  contact L      heel down, body low
2  down L         lowest point, weight absorbed
3  pass L         body rising, free leg passes
4  up L           highest point, airborne
5  contact R      mirror of 1
6  down R
7  pass R
8  up R
```

- **Contact → down → pass → up** is the walk/run grammar. Skip "down" and the character floats.
- A run has 2 airborne frames per cycle; a walk has none. If both feet are never off the ground in a run, it is a fast walk.
- The cycle length is a gameplay number: `stride studs / speed studs-per-second = cycle seconds`. A 1-stud stride at 16 studs/s needs a 0.125 s cycle — impossible to draw; use a longer stride or a faster style.
- Hold the contact for **2 frames** in a heavy walk, 1 frame in a light run. The hold is what sells mass.

### 3.1 Frame counts that work

| Clip | Frames | Rate | Notes |
|---|---|---|---|
| Idle | 4–8 | 8–12 | 2-frame breath hold at the top |
| Walk | 8 | 12 | 2 contacts, 2 downs, 2 passes, 2 ups |
| Run | 8 | 12–16 | 2 airborne frames |
| Jump | 3–5 | 12 | crouch, launch, rise |
| Land | 2–4 | 12–16 | impact, settle |
| Light attack | 6–9 | 12–16 | 2 anticipation, 1–2 contact, 3–5 recovery |
| Heavy attack | 10–14 | 12 | 4 wind-up, 2 contact, 6 recovery |
| Hit reaction | 3–5 | 12–16 | snap back, hold, return |
| Death | 6–10 | 12 | collapse, bounce, settle |
| UI pop | tween | 60 | 0.12–0.2 s, not drawn frames |

## 4. The eight principles at sprite scale

| Principle | Sprite translation | Failure it prevents |
|---|---|---|
| Squash and stretch | 1–2 px vertical squash on contact; 1 px stretch on launch | Stiff, weightless impact |
| Anticipation | 1–2 frames of opposite pose before the action | Surprise with no wind-up |
| Staging | One clear silhouette per frame; no overlapping limbs | Muddy read at 64 px |
| Straight ahead / pose to pose | Pose-to-pose for combat; straight ahead for FX | Loose attacks, mushy loops |
| Follow-through | Hair, cape, tail 1–2 frames behind the body | Dead stops |
| Slow in / slow out | More drawings near the extremes, fewer in the middle | Robotic constant motion |
| Arcs | Move the hand in a curve, not a straight line | Mechanical swings |
| Exaggeration | 10–20% beyond realistic; 1 px offset reads at 64 px | Timid, generic motion |

At 32 px tall, a 1 px change is roughly a 3% proportion change. That is the smallest unit you have. Design within it.

## 5. Silhouette and spacing

- **Spacing** is the distance between the same feature on consecutive frames. Wide spacing = fast; narrow = slow. Most amateur cycles have even spacing on every frame, which reads as constant speed.
- **Silhouette** is the black shape. Flip the sprite to solid black every pass and check that the action still reads.
- Avoid limbs that merge into the torso at the same value. A 1 px outline or a value step separates them.
- The weapon or tool must extend the silhouette, not hide inside it.
- At 64 px, a face needs two eyes and a mouth; eyelashes, irises, and blush are noise unless the style is portrait-scale.

## 6. Pixel animation rules

| Rule | Value |
|---|---|
| Canvas | 32, 48, 64, or 96 px tall for characters |
| Palette | 8–16 colors per sprite, shared across the set |
| Outline | 1 px, darker than the fill; selective outline allowed |
| Anti-aliasing | off; pixel art is hard-edged |
| Sub-pixel motion | not allowed inside a sprite; move the whole sprite by integer pixels |
| Dithering | only for gradients and only at 2–3 px scale |
| Rotation | avoid; redraw the pose instead |
| Scaling | integer multiples only (1x, 2x, 3x) |

- Keep the pivot at the feet for ground characters. A centered pivot makes the sprite bob when it should plant.
- Draw at final display size or at an integer multiple. A 48 px sprite scaled to 1.37× is mush.
- Use `ResampleMode = Enum.ResamplerMode.Pixelated` on the `ImageLabel`; the default sampler blurs pixel art.

## 7. Cutout rigs and tweened 2D

Not every 2D character needs frame-by-frame art. A cutout rig (head, torso, upper arm, forearm, thigh, shin as separate images) trades drawing time for joint seams.

- Build the rig at **2× display size**, then scale down; seams are less visible.
- Overlap joints by 2–4 px so rotation does not open a gap.
- Pivot each part at the joint, not the center: shoulder, elbow, hip, knee.
- Parent parts in a hierarchy (torso → upper arm → forearm) so a shoulder rotation carries the chain.
- Animate with `TweenService` on `Rotation` and `Position`; do not redraw every frame.
- Limit rotation to **±60°** per joint before the seam shows; beyond that, swap to a drawn pose.
- Cutout is right for UI mascots, shopkeepers, and idle NPCs. It is wrong for a fast combat cycle with strong foreshortening.

## 8. UI motion is 2D animation too

- Duration: **0.08–0.2 s** for state changes, **0.2–0.35 s** for panel transitions. Longer feels sluggish on a phone.
- Easing: `Quad`/`Cubic` out for entrances, `Quad` in for exits. Avoid bounce on controls; reserve overshoot for rewards.
- Stagger lists by **20–40 ms** per item, cap the total at 0.3 s.
- Animate `Position`, `Size`, `BackgroundTransparency`, `ImageTransparency`, `Rotation`, and `UIScale.Scale`. Do not animate layout properties every frame if a `UIListLayout` owns them.
- Scale from the anchor, not the center, when a panel grows from a button.
- Respect reduced motion: replace movement with a 0.1 s fade, keep the state change.
- One motion per action. A button that slides, scales, flashes, and spins is a slot machine.

## 9. 2D VFX flipbooks

Roblox `ParticleEmitter` supports flipbook sheets through `FlipbookLayout` (`Grid2x2`, `Grid4x4`, `Grid8x8`, `Custom`), `FlipbookMode` (`Loop`, `OneShot`, `PingPong`, `Random`), `FlipbookFramerate`, and `FlipbookStartRandom`.

- Author flipbooks at **16–30 fps**; the emitter's `FlipbookFramerate` is a `NumberRange`.
- Match the sheet to the effect arc: anticipation frames, 1–2 impact frames, 4–8 dissipation frames.
- Use `OneShot` for impacts, `Loop` for ambient fire/energy, `Random` for variety across particles.
- Keep the sheet power-of-two and each cell square; non-square cells stretch.
- One flipbook per effect layer. Three flipbooks stacked is a particle soup with extra steps.
- A flipbook is not a substitute for timing: a 4-frame impact at 30 fps still needs a 3-frame hold on the contact.

## 10. Roblox implementation

### 10.1 Sprite sheets on an ImageLabel

```lua
--!strict
local RunService = game:GetService("RunService")
local label = script.Parent :: ImageLabel
local FRAME = Vector2.new(48, 48)
local COLUMNS = 8
local ROWS = 1
local FPS = 12

local elapsed = 0
local frame = 0
label.ImageRectSize = FRAME
label.ImageRectOffset = Vector2.zero
label.ResampleMode = Enum.ResamplerMode.Pixelated

RunService.Heartbeat:Connect(function(dt)
    elapsed += dt
    local step = 1 / FPS
    while elapsed >= step do
        elapsed -= step
        frame = (frame + 1) % (COLUMNS * ROWS)
        label.ImageRectOffset = Vector2.new(
            (frame % COLUMNS) * FRAME.X,
            math.floor(frame / COLUMNS) * FRAME.Y
        )
    end
end)
```

- `ImageRectOffset` and `ImageRectSize` are in **pixels of the source image**, not screen pixels.
- Use a `while` loop for the accumulator so a long frame drop does not slow the animation permanently.
- Wrap the frame index; an out-of-range offset shows empty space.
- `SpriteAnimator.luau` in `patterns/` packages this with loop, one-shot, ping-pong, and frame events.

### 10.2 Sheet layout

```text
sheet:     8 columns × 8 rows, 384×384 source for 48 px frames
frame:     48×48, no padding, no margin
order:     left → right, top → bottom
clip:      start frame + count; keep one clip per row when possible
bleed:     0 px for pixel art; 1–2 px transparent gutter for painted art
```

- A 1–2 px gutter stops neighboring frames bleeding in when the sampler is not pixelated.
- Keep every frame the same size. A variable-size frame means a variable pivot and a jittering sprite.
- Name the sheet by clip set, not by character: `chr_knight_run_8x1.png`.

### 10.3 2D in the 3D world

| Approach | Use | Watch |
|---|---|---|
| `BillboardGui` + `ImageLabel` | health bars, nameplates, damage numbers | max distance, `AlwaysOnTop`, overdraw |
| `SurfaceGui` | posters, signs, screens in the world | `PixelsPerStud`, lighting influence |
| `Decal` / `Texture` | flat art on geometry | texel density, `ResampleMode` |
| `ViewportFrame` | rotating item preview, pet portrait | render cost per frame, clone cost |
| `VideoFrame` | baked cinematics or complex 2D | file size, load, no per-pixel control |

- A world-space sprite must be tested at the **gameplay camera distance**, not in the editor at 5 studs.
- `AlwaysOnTop` fixes occlusion but breaks depth; use it for UI, not for diegetic signs.
- `MaxDistance` on a `BillboardGui` is a performance and readability tool, not a suggestion.

## 11. Export and import

| Field | Rule |
|---|---|
| Format | PNG, transparent, no matte |
| Sheet size | power-of-two, ≤ 2048 px per side |
| Frame size | integer, consistent |
| Color | sRGB, no color profile |
| Scales | 1x for pixel art, 1x + 2x for painted |
| Compression | lossless; never JPEG a sprite |
| Naming | `chr_` / `ui_` / `fx_` + clip + frames |
| Filter | pixel art: Pixelated; painted: Default |

- Do not bake shadows into a sprite that will sit on a variable background; use a separate shadow sprite or a UI shadow.
- Do not bake UI text into a sprite if it needs localization.
- Test the sheet at 100% zoom and at the in-game display size. Detail that only exists at 400% is not detail.

## 12. QA checklist

- [ ] The contact frame is named and held for the right number of frames.
- [ ] Cycle length matches stride and movement speed.
- [ ] Spacing is uneven: slow at extremes, fast through the middle.
- [ ] The action reads as a black silhouette at 64 px.
- [ ] Frame rate matches the style; pixel art is not smoothed to 60 fps.
- [ ] The pivot is at the feet (ground) or grip (held item).
- [ ] No sub-pixel movement inside a pixel sprite.
- [ ] Cutout joints overlap and stay under ±60°.
- [ ] UI motion is 0.08–0.2 s and has a reduced-motion path.
- [ ] Flipbook cells are square and the sheet is power-of-two.
- [ ] `ImageRectOffset` wraps inside the sheet.
- [ ] The sprite reads at gameplay distance, not just in the editor.
- [ ] Export is lossless PNG with a transparent background.

If the run looks wrong, fix the timing chart before redrawing a single frame. Most "bad art" in 2D is bad spacing.
