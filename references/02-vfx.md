# 02 — VFX

VFX is not decoration. It is **interface**. It tells the player what happened, where, how hard, and what to do next — usually in under 100 ms.

Bad VFX is easy to spot: a single particle burst, max brightness, no timing, no direction, screen-filling bloom, and a sound that arrives late. Good VFX is mostly restraint.

## 1. The readability contract

Before building an effect, answer:

```text
Job:        damage / heal / buff / movement / environment / UI
Read:       what the player must understand in 100 ms
Direction:  where it came from and where it is going
Scale:      relative to the avatar (small / medium / hero)
Color:      damage type or faction, plus a shape backup
Duration:   total, and the contact frame
Budget:     live particles, lights, transparent layers, sound
LOD:        what is removed at 80 / 150 / 300 studs
```

If the effect cannot be understood with the sound off, it is not readable. If it cannot be understood in grayscale, it relies too much on color.

## 2. The six-beat arc

Every impact effect has an arc. Even a 0.2 s spark has all six beats compressed.

| Beat | Typical duration | What it does |
|---|---|---|
| Anticipation | 0.08–0.30 s | telegraph, charge, wind-up; tells the player to react |
| Flash | 0.03–0.08 s | one bright frame; sells the energy release |
| Core | 0.05–0.15 s | the main shape: slash, burst, beam, shockwave |
| Debris | 0.15–0.60 s | chunks, sparks, droplets; sells material and force |
| Linger | 0.20–1.00 s | smoke, embers, dust, residue; gives the eye time to read |
| Consequence | persistent | scorch decal, crack, puddle, floating damage number |

A single `ParticleEmitter:Emit(20)` is only the flash. It is not an effect.

**Timing rule:** the peak of the effect must land on the animation's contact frame. If the animation hits on frame 8, the flash is frame 8, not frame 6 or 10.

## 3. Layering

Build effects in layers, from the inside out. Not every effect needs every layer.

### 3.1 Core

The brightest, shortest layer. A mesh, a beam, a flipbook, or a high-speed particle burst. It defines the shape.

- 1–3 frames at full brightness.
- Small number of large particles, not many small ones.
- Additive-looking color (white-hot center, saturated edge).

### 3.2 Body

The volume: smoke, fire, dust, energy. Slower, larger, lower contrast.

- 0.2–0.8 s lifetime.
- 10–30 particles.
- Transparency fades from 0.1 to 1.
- Use `Size` growth over life.

### 3.3 Debris

Physical evidence: sparks, rocks, glass, water, leaves, metal fragments.

- Gravity (`Acceleration = Vector3.new(0, -80, 0)`).
- Drag (`Drag = 1–4`) so they slow.
- Random rotation.
- Short lifetime (0.3–0.8 s).
- Collide with the world? ParticleEmitters do not collide; use small anchored parts or raycast-driven debris for hero moments.

### 3.4 Light

One short `PointLight` or `SpotLight` flash. This is what makes an effect feel like it is in the world.

- `Brightness` 3–8, `Range` 12–24, `Shadows = false` for cheap flashes.
- Lifetime 0.08–0.25 s.
- Color matches the core.
- More than 2 dynamic lights per effect is usually wasteful.

### 3.5 Distortion / camera

Use sparingly: camera impulse, FOV kick, brief color correction, depth-of-field punch. This is the "felt" layer.

- Screen shake: 0.08–0.25 s, amplitude scaled by distance and damage.
- FOV kick: 2–6° for heavy hits, 0 for light.
- Flash: a `ColorCorrectionEffect.Brightness` pulse of 0.05–0.15 for 0.05 s. Never full-screen white for more than 2 frames; it is an accessibility problem.

### 3.6 Sound

Three layers maximum:

1. **Attack/transient** — the sharp start (whoosh, crack, click).
2. **Body** — the impact (boom, crunch, splash).
3. **Tail** — the space (reverb, debris, ring).

Delay the tail by 40–120 ms to sell scale. Use `Sound.PlaybackSpeed` for pitch variation; `Pitch` is deprecated.

## 4. Roblox primitives

### 4.1 ParticleEmitter

The workhorse. Key properties:

| Property | Use |
|---|---|
| `Texture` | soft spark, smoke, flame, ring, star, flipbook |
| `Rate` | continuous emission per second |
| `Lifetime` | `NumberRange`; particle life in seconds |
| `Speed` | `NumberRange`; initial velocity |
| `SpreadAngle` | `Vector2`; cone width (x = horizontal, y = vertical) |
| `Acceleration` | gravity, wind, upward drift |
| `Drag` | slows particles over time |
| `Size` | `NumberSequence`; grow/shrink over life |
| `Transparency` | `NumberSequence`; fade in/out |
| `Color` | `ColorSequence`; color over life |
| `Rotation` / `RotSpeed` | spin; random rotation breaks repetition |
| `LightEmission` | 0–1; how much the particle glows |
| `LightInfluence` | 0–1; 0 = unlit (good for magic), 1 = lit by world |
| `ZOffset` | avoid z-fighting with surfaces |
| `Orientation` | `FacingCamera`, `VelocityParallel`, `VelocityPerpendicular` |
| `Shape` / `ShapeStyle` / `ShapeInOut` / `ShapePartial` | box/sphere/cylinder/disc emission volumes |
| `Squash` | `NumberSequence`; stretch along velocity; great for rain, sparks, speed lines |
| `VelocityInheritance` | particles inherit emitter movement; use for trails on moving parts |
| `LockedToPart` | particles move with the emitter; use for auras |
| `WindAffectsDrag` | environment wind |
| `FlipbookLayout` / `FlipbookMode` / `FlipbookFramerate` | animated particle textures |
| `FlipbookBlendFrames` | smooth between frames |
| `FlipbookStartRandom` | desync repeated flipbooks |

Burst emission:

```lua
local emitter = attachment:FindFirstChildOfClass("ParticleEmitter")
if emitter then
	emitter:Emit(24) -- one burst, ignores Rate
end
```

`Rate = 0` + `Emit()` is the cleanest way to make a one-shot. Use `Rate` only for continuous effects (fire, rain, aura, smoke).

**Emission direction on an `Attachment`:** when an emitter is parented to an `Attachment`, the attachment's orientation sets the emission direction; `EmissionDirection` applies when the emitter is parented directly to a `BasePart`. For a surface-aligned burst, point the parent part's `LookVector` along the surface normal (as the impact example below does) and keep the attachment at identity, or rotate the attachment itself.

**Live particle math:** `Rate × Lifetime = live particles`. A rate of 100 with a 2 s lifetime is 200 live particles from one emitter. Multiply by the number of emitters and concurrent effects. That is your budget.

### 4.2 Beam

A ribbon between two `Attachment`s. Use for lasers, energy arcs, chains, grapples, water jets, and UI-to-world links.

| Property | Use |
|---|---|
| `Attachment0` / `Attachment1` | endpoints; both must exist and be parented |
| `Width0` / `Width1` | start/end width in studs |
| `Color` | `ColorSequence` |
| `Transparency` | `NumberSequence`; fade at the ends |
| `Texture` | scrolling energy, noise, gradient |
| `TextureLength` | world units per texture repeat |
| `TextureMode` | `Wrap` for scrolling, `Stretch` for a single gradient |
| `TextureSpeed` | scroll speed; negative reverses |
| `CurveSize0` / `CurveSize1` | bow the beam; gives it life |
| `Segments` | 10–30; more = smoother, more expensive |
| `FaceCamera` | ribbon always faces camera |
| `LightEmission` | glow |

**Why a beam is invisible:** missing attachment, both attachments at the same position, `Width0/1 = 0`, `Transparency = 1`, or `Enabled = false`. Check these first.

### 4.3 Trail

A ribbon behind a moving object. Use for weapons, dashes, projectiles, speed lines.

| Property | Use |
|---|---|
| `Attachment0` / `Attachment1` | two points on the moving part |
| `Lifetime` | how long the ribbon persists (0.15–0.5 s typical) |
| `MinLength` / `MaxLength` | clamp the ribbon length |
| `WidthScale` | `NumberSequence`; taper the ends |
| `Color` / `Transparency` | color and fade |
| `TextureMode` / `TextureLength` | stretch or repeat |
| `FaceCamera` | ribbon orientation |

A trail on a stationary part is invisible. It needs motion. Attach it to the weapon tip and the hilt for a wide ribbon, or two points along the blade for a thin one. Call `Trail:Clear()` on teleport/respawn to avoid a giant streak across the map.

### 4.4 Highlight

An outline/fill around a model. Use for interaction, objectives, enemy elites, and selection. Do not use it on every enemy; it destroys the value hierarchy.

```lua
local highlight = Instance.new("Highlight")
highlight.Adornee = model
highlight.FillColor = Color3.fromHex("#7FD1C1")
highlight.FillTransparency = 0.85
highlight.OutlineColor = Color3.fromHex("#F4E3C1")
highlight.OutlineTransparency = 0
highlight.DepthMode = Enum.HighlightDepthMode.Occluded
highlight.Parent = model
```

### 4.5 Lights

- `PointLight` — omni glow, muzzle flash, embers, magic orb.
- `SpotLight` — cone, flashlight, stage light, searchlight.
- `SurfaceLight` — panel, screen, sign, neon strip.

Use `Shadows = false` for transient flashes. Use `Shadows = true` only for persistent, important lights. Every shadow-casting light costs.

### 4.6 Explosion

`Explosion` is a physics event, not an art tool. It applies force, breaks joints, and is hard to control. For gameplay damage, use a server-side overlap/raycast and spawn your own VFX. Reserve `Explosion` for actual physics destruction, and even then, test it.

### 4.7 Post-processing

- `BloomEffect` — `Threshold` 1.5–2.5, `Intensity` 0.3–0.8, `Size` 16–32. High threshold keeps only the hottest pixels.
- `ColorCorrectionEffect` — `Contrast` 0.05–0.2, `Saturation` -0.2–0.2, `TintColor` subtle. Use for mood and hit flashes.
- `DepthOfFieldEffect` — focus on the subject; `FarIntensity` 0.1–0.4. Do not blur the gameplay path.
- `SunRaysEffect` — `Intensity` 0.05–0.2, `Spread` 0.5–1.0. Atmospheric, not a light source.
- `Atmosphere` — the main tool for depth. `Density` 0.2–0.45, `Haze` 0–2, `Glare` 0–0.5, `Offset` 0–0.5.

## 5. Color and shape language

Color alone is not enough. Pair every color code with a shape.

| Damage / role | Core color | Shape | Sound |
|---|---|---|---|
| Physical | warm white / amber | sharp shard, ring | crack, thud |
| Fire | orange / yellow | flame, ember, smoke | roar, crackle |
| Ice | cyan / pale blue | crystal, shard, mist | glass, crack |
| Lightning | violet / white | jagged beam, fork | zap, snap |
| Poison | green / yellow-green | bubble, drip, cloud | hiss, squelch |
| Void | deep purple / black | pull, ring, distortion | low hum, implosion |
| Holy | gold / white | pillar, halo, feathers | choir hit, chime |
| Healing | mint / soft green | rising motes, ring | soft swell |

Rules:

- Player effects and enemy effects must be distinguishable at a glance. Do not use the same color for "my fire" and "their fire" unless team color is the differentiator.
- Enemy telegraphs use a **reserved** color and shape (e.g., red ring + rising triangles). Never reuse that language for rewards.
- Interactables use the accent color consistently across the whole game.
- Use the darkest value in the scene as the background for the brightest effect; contrast is the effect.

## 6. Environment FX

### 6.1 Dust motes

- `Rate` 20–60, `Lifetime` 4–8, `Speed` 0.1–0.4, `Size` 0.05–0.2.
- Large box shape around the camera, not the whole map.
- Low `LightEmission`, high `LightInfluence`.
- Disable on low graphics.

### 6.2 Rain

- Emitter above the camera, `Rate` 200–600, `Speed` 80–140, `Lifetime` 0.8–1.4.
- `Squash` is a `NumberSequence` (a constant 2–4 is typical) along velocity; set `Orientation = VelocityParallel`.
- `Transparency` 0.4–0.7; thin streaks, not blobs.
- Add splash emitters at ground level (rate 20–40) and a wet `Reflectance` on surfaces.
- Sound: looped rain + occasional thunder with a 1–3 s delay after the flash.

### 6.3 Snow

- `Speed` 4–12, `Lifetime` 6–12, `Rotation` random, `RotSpeed` ±20.
- `Acceleration` slight downward + wind.
- `Size` 0.1–0.3, soft texture.
- Use a large volume, low rate; snow is about density over time, not burst count.

### 6.4 Fire

Three layers:

1. Core: small, bright, fast, `LightEmission = 1`, `Rate` 30–60, `Lifetime` 0.3–0.6.
2. Flame: medium, orange, `Rate` 20–40, `Lifetime` 0.5–1.0.
3. Smoke: large, dark, slow, `Rate` 5–15, `Lifetime` 2–4, `Acceleration` up.

Add one `PointLight` with a subtle flicker (not a rave). Add embers (rate 5–15) with gravity and drag.

### 6.5 Water splash

- Core: white/cyan droplets, `Speed` 20–40, `Acceleration` down, `Lifetime` 0.3–0.6.
- Ring: a flat mesh or a `Beam` ring, scales up and fades over 0.3 s.
- Mist: slow, low-opacity, 0.5–1.0 s.
- Decal: ripple texture on the water surface, fade over 1 s.

### 6.6 Lightning

- Beam or mesh bolt with 2–4 branches; `Segments` 16–24.
- 2-frame white flash (`ColorCorrectionEffect.Brightness` 0.3) then fade.
- Thunder delayed by distance / 343 m/s (or stylized 1–3 s).
- Do not flash more than 3 times per second; photosensitivity.

## 7. Flipbook particles

Use flipbooks for fire, smoke, explosions, magic, and stylized impacts. They look expensive and cost one texture.

```lua
local emitter = Instance.new("ParticleEmitter")
emitter.Texture = "rbxassetid://FLIPBOOK_TEXTURE"
emitter.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
emitter.FlipbookFramerate = NumberRange.new(24, 24)
emitter.FlipbookBlendFrames = true
emitter.FlipbookStartRandom = true
emitter.Lifetime = NumberRange.new(0.5, 0.7)
emitter.Rate = 0
emitter.Size = NumberSequence.new(4)
emitter.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.8, 0),
	NumberSequenceKeypoint.new(1, 1),
})
```

Rules:

- The texture must be a grid with equal cells (2×2, 4×4, 8×8, or custom).
- Match `Lifetime` to the flipbook duration so the last frame is not cut off.
- Use `OneShot` for impacts; `Loop` for fire/aura; `PingPong` for pulsing energy.
- `FlipbookStartRandom` desynchronizes repeated emitters. Without it, every torch flickers in unison.

## 8. Budget and performance

Roblox does not expose a simple "draw call" number, so use proxies and the MicroProfiler.

| Proxy | Mobile target | PC target |
|---|---|---|
| Live particles on screen | < 800 | < 2,000 |
| Transparent layers overlapping | < 4 | < 8 |
| Dynamic lights visible | < 8 | < 20 |
| Concurrent sounds | < 16 | < 32 |
| Unique particle textures in a scene | < 8 | < 16 |
| Hero effect total duration | < 1.2 s | < 2.0 s |

Overdraw is the silent killer: ten large transparent particles stacked on the camera can cost more than a thousand small ones. Keep big soft particles away from the camera. Fade or disable emitters within 1–2 studs of the camera if they fill the screen.

Culling:

```lua
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local MAX_DISTANCE = 150
local roots = CollectionService:GetTagged("FXRoot")
local accumulator = 0

RunService.Heartbeat:Connect(function(dt)
	accumulator += dt
	if accumulator < 0.25 then
		return
	end
	accumulator = 0

	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position

	for _, root in roots do
		if root:IsA("BasePart") then
			local enabled = (root.Position - eye).Magnitude < MAX_DISTANCE
			for _, fx in root:GetDescendants() do
				if fx:IsA("ParticleEmitter") or fx:IsA("Beam") or fx:IsA("Trail") or fx:IsA("Light") then
					fx.Enabled = enabled
				end
			end
		end
	end
end)
```

Do not run this over the entire workspace every frame. Tag effect roots with `CollectionService` and iterate only those; update the list with `GetInstanceAddedSignal` / `GetInstanceRemovedSignal`.

## 9. Effect module pattern

```lua
--!strict
-- file: ReplicatedStorage/Shared/Effects.luau
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Effects = {}

local function makeAttachment(parent: BasePart, name: string, cframe: CFrame): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.CFrame = cframe
	attachment.Parent = parent
	return attachment
end

local function makeEmitter(parent: Instance, texture: string, rate: number, lifetime: NumberRange): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	emitter.Rate = rate
	emitter.Lifetime = lifetime
	emitter.Parent = parent
	return emitter
end

function Effects.impact(position: Vector3, normal: Vector3, color: Color3)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = CFrame.lookAt(position, position + normal)
	part.Parent = workspace

	local attachment = makeAttachment(part, "Impact", CFrame.new())

	local spark = makeEmitter(attachment, "rbxasset://textures/particles/sparkles_main.dds", 0, NumberRange.new(0.2, 0.45))
	spark.Speed = NumberRange.new(18, 34)
	spark.SpreadAngle = Vector2.new(35, 35)
	spark.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 0),
	})
	spark.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	spark.Color = ColorSequence.new(color)
	spark.LightEmission = 0.8
	spark.Acceleration = Vector3.new(0, -60, 0)
	spark.Drag = 2
	spark:Emit(18)

	local flash = Instance.new("PointLight")
	flash.Color = color
	flash.Brightness = 5
	flash.Range = 14
	flash.Shadows = false
	flash.Parent = part
	TweenService:Create(flash, TweenInfo.new(0.18), { Brightness = 0 }):Play()

	Debris:AddItem(part, 1.2)
end

return Effects
```

This is a starting point. A real impact adds a core mesh, debris, a decal, and a sound. The point is the pattern: one temporary anchored part, attachments, emitters, a light, and a hard cleanup time. The part's `LookVector` is aimed along the surface normal and the attachment is at identity, so the spark cone emits outward along the normal rather than in a fixed world direction.

For the pooled, client-side version of this pattern, see [`patterns/ImpactFX.luau`](../patterns/ImpactFX.luau).

## 10. VFX QA

- [ ] The effect reads in 100 ms, with sound off.
- [ ] The effect reads in grayscale (shape/direction, not just color).
- [ ] The peak lands on the contact frame.
- [ ] It has an anticipation / impact / linger arc, not just a burst.
- [ ] It does not cover the hitbox or the player's crosshair.
- [ ] It does not fill more than ~15% of the screen for more than 2 frames.
- [ ] There is no rapid full-screen flashing (photosensitivity).
- [ ] It is culled or simplified at distance.
- [ ] It cleans up; no orphaned parts, lights, or sounds.
- [ ] It holds 60 FPS with 10–20 concurrent copies on the target device.
- [ ] It uses the game's color language, not a random palette.
- [ ] It is not the same effect for every damage type.
