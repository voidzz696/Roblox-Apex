# 01 — Animation

Animation is the fastest way to make a Roblox game feel expensive or cheap. A single floaty idle undoes a beautiful map. A single weighty hit makes a grey box feel like a fighting game.

This reference covers 3D character/creature animation, combat timing, procedural layers, 2D sprite animation, and how animation talks to VFX.

## 1. The animation contract

Before keyframing, write:

```text
Clip:        name
Rig:         R15 / R6 / custom / creature
Length:      seconds, frames at 30 fps
Loop:        yes/no, seam frame
Priority:    Idle / Movement / Action / Action2+
Intent:      what the player should feel (weight, speed, danger)
Key poses:   start, anticipation, contact, follow-through, settle
Root motion: none / scripted / baked
Events:      marker names and the exact frame they fire
Cancel:      which frames can be interrupted by which action
```

If you cannot name the contact frame, the animation is not designed.

## 2. Roblox rig reality

### 2.1 R15 vs. R6

- **R15** is the default and the right choice for new work. 15 body parts, `Motor6D` joints, supports facial/animated heads, layered clothing, and IK.
- **R6** is simpler, older, and still used for nostalgia or precise retro looks. It has fewer joints; some modern layering and IK do not apply.
- Do not mix rigs in one game unless it is a deliberate style choice.

Check with `Humanoid.RigType` (`Enum.HumanoidRigType.R15` / `R6`).

### 2.2 The animation chain

```text
Humanoid
└── Animator
    └── AnimationTrack(s)
        └── Animation (asset id)
```

- `Animator:LoadAnimation(animation)` is the modern path. `Humanoid:LoadAnimation` is deprecated.
- Load **player character** animations on the **client** for responsiveness. The player owns their character, so playback replicates.
- Load **NPC, boss, and cutscene** animations on the **server** so every client sees the same state.
- Preload animation assets before combat starts. A first-play hitch reads as a bug.

### 2.3 Priorities

| Priority | Value | Use |
|---|---|---|
| `Idle` | 0 | breathing, stance, ambient |
| `Movement` | 1 | walk, run, jump, fall |
| `Action` | 2 | attacks, abilities, interactions |
| `Action2` | 3 | hit reactions, emotes |
| `Action3` | 4 | finishers, deaths, special states |
| `Action4` | 5 | reserved for the strongest override |
| `Core` | 1000 | engine-level; do not fight it |

Higher priority wins. Use the **lowest priority that solves the problem**. Everything at `Action4` means nothing can override anything.

### 2.4 Blending and layering

- `AnimationTrack:Play(fadeTime, weight, speed)` — fade in seconds, weight 0–1, speed multiplier.
- `AnimationTrack:AdjustWeight(weight, fadeTime)` — blend an existing track.
- `AnimationTrack:AdjustSpeed(speed)` — the `Speed` property is read-only; use this method.
- `AnimationTrack:Stop(fadeTime)` — fade out.
- Tracks blend per joint. If an upper-body track does not key the legs, locomotion continues underneath. This is how you build aim, cast, and upper-body hit reactions without stopping movement.
- Keep **3–5 active tracks** per character. More than that is usually a state-machine bug.

### 2.5 Looping and phase

- `AnimationTrack.Looped = true` for locomotion and idles.
- Match the loop seam: the first and last pose must agree, or add one extra frame of settle.
- `AnimationTrack.TimePosition` can be set for phase-matching (e.g., syncing two characters' walk cycles). It is not replicated, so set it on the side that owns playback.
- Use `AnimationTrack:GetMarkerReachedSignal("Hit")` for gameplay events. Do not use `task.wait` guesses.

## 3. The principles, translated to games

The classic principles still apply, but games add **input, camera, and interruption**.

### 3.1 Anticipation

The wind-up tells the player what is about to happen. It is also the fairness window.

- Light attack: 4–7 frames.
- Heavy attack: 10–18 frames.
- Jump: 3–6 frames.
- Boss telegraph: 18–45 frames, with a clear silhouette and a color/audio cue.

Anticipation must be readable **from the gameplay camera**, not just the front view.

### 3.2 Squash and stretch

Use sparingly and structurally:

- Jump/land: stretch on launch, squash on impact.
- Cartoon characters: more.
- Realistic characters: almost none; use joint compression and spine curvature instead.
- Do not scale the whole character with `Model:ScaleTo` per frame; it breaks attachments and collision. Use bone/joint transforms.

### 3.3 Arcs

Limbs travel in arcs, not straight lines. The hand, weapon tip, and foot are the readable points. Animate the **end of the chain**, then let the body follow.

### 3.4 Follow-through and overlap

Hair, cloth, tails, weapons, and secondary limbs continue after the body stops. In Roblox:

- Bake overlap into the clip for hero animations.
- Use a spring bone or procedural lag for accessories and tails.
- Offset the timing of secondary joints by 1–3 frames.

### 3.5 Weight

Weight is the relationship between **effort, speed, and recovery**:

- Heavy: slow anticipation, fast contact, long recovery, camera shake, deep foot plant.
- Light: quick anticipation, quick contact, short recovery, minimal camera.
- A heavy object should **move the character**, not just the arm.

### 3.6 Appeal

Asymmetry, clear silhouettes, and a memorable top line. A pose should be recognizable as a black shape. Avoid "T-pose with motion."

## 4. Timing tables (30 fps)

Use these as starting points, then tune to the game's speed.

### 4.1 Locomotion

| Clip | Length | Notes |
|---|---|---|
| Idle | 3–5 s loop | breathing, 1–2° spine, subtle head drift |
| Walk | 1.0–1.2 s cycle | 2 steps; heel contact at 0 and 50% |
| Run | 0.6–0.8 s cycle | 2 steps; airborne phase between contacts |
| Sprint | 0.45–0.6 s cycle | forward lean 8–15°, longer stride |
| Crouch walk | 1.2–1.6 s cycle | lower hip, shorter stride, quieter arms |
| Jump | 0.7–1.0 s | anticipation 4–6f, launch 2f, air 12–24f |
| Fall | loop | arms up, legs trailing, cloth lift |
| Land | 0.25–0.45 s | impact 2f, compress 4–6f, recover 8–12f |
| Swim | 1.0–1.4 s cycle | drag, wide arms, trailing legs |

**Foot planting math:** at `WalkSpeed = 16` studs/s, a 1.1 s cycle covers 17.6 studs, so each step is ~8.8 studs. The foot must be planted for the duration it is on the ground, or it slides. If the stride is shorter, reduce `WalkSpeed` or speed up the clip. Do not fix foot slide with particles.

### 4.2 Combat

| Clip | Total | Anticipation | Contact | Recovery | Cancel window |
|---|---|---|---|---|---|
| Light 1 | 18–22f | 4–6f | 2f | 8–10f | last 4–6f |
| Light 2 | 20–24f | 4–6f | 2f | 10–12f | last 4–6f |
| Light 3 / finisher | 28–34f | 6–9f | 2–3f | 14–18f | last 2–4f |
| Heavy | 34–46f | 12–18f | 2–3f | 16–22f | last 6–8f |
| Block | 12–16f | 2f | hold | 4–6f | — |
| Parry | 10–14f | 1–2f | 2f | 6–8f | — |
| Dodge | 18–24f | 2–4f | 2f | 12–16f | — |
| Hit react (light) | 10–14f | — | 2f | 6–8f | — |
| Hit react (heavy) | 18–26f | — | 2–3f | 12–18f | — |
| Death | 30–60f | — | — | — | — |

**Contact frame** is the frame where damage, sound, VFX, hitstop, and camera impulse fire. Put a marker on it and use that marker for everything.

### 4.3 Social / expressive

| Clip | Length | Notes |
|---|---|---|
| Wave | 1.2–1.8 s | anticipation, 2 waves, settle |
| Emote / dance | 2–4 s loop | clear silhouette, loop seam |
| Point | 0.8–1.2 s | hold the final pose for readability |
| Sit / stand | 0.8–1.4 s | weight shift, hand plant |
| Pickup | 0.7–1.1 s | reach, grab, inspect, stow |

## 5. Workflow

### 5.1 Blocking

1. Set the camera to the gameplay view.
2. Key only the **extremes**: start, anticipation, contact, follow-through, settle.
3. Use stepped/constant interpolation while blocking so you see the poses, not the smoothing.
4. Check the silhouette at each extreme.
5. Time the clip with a metronome or count frames. Do not "feel it out" in spline mode.

### 5.2 Splining

1. Add breakdowns only where the arc or weight needs it.
2. Set interpolation to linear/cubic as appropriate. Roblox's default playback interpolates poses; for non-linear timing, bake extra keys or author in Moon Animator/Blender where you have curve control.
3. Offset secondary joints by 1–3 frames.
4. Add overlap to weapons, hair, cloth, tails.
5. Check the contact frame: the weapon tip, fist, or foot must be exactly where the hit registers.

### 5.3 Polish

1. Add a 1–2 frame settle after the contact.
2. Add a small counter-rotation in the hips/spine.
3. Add finger/toe articulation if the rig supports it.
4. Check the loop seam.
5. Check first-person clipping.
6. Play at 0.25× and 2×.

### 5.4 Export

- Publish the animation to Roblox and reference it by asset id.
- For quick local tests, a `KeyframeSequence` can be saved and loaded, but published `Animation` assets are the production path.
- Name assets consistently: `ANIM_Combat_Light_01`, `ANIM_Loco_Run`, `ANIM_Emote_Wave`.
- Keep a source file outside Roblox. Studio is not a version control system.

## 6. Posing

### 6.1 Line of action

Draw an imaginary curve through the body from head to planted foot. A straight line is stiff; an S-curve is alive. Change the line of action between key poses, not just the limb angles.

### 6.2 Contrapposto

Shift weight onto one leg, drop the hip on the free side, counter-rotate the shoulders. This one habit makes idles look professional.

### 6.3 Silhouette

- Separate limbs from the torso.
- Avoid poses where the weapon overlaps the head.
- Give the viewer a clear negative shape.
- Test in pure black at gameplay distance.

### 6.4 Hands and weapon contact

- The hand must actually touch the grip. Offset the weapon attachment to fit the hand, not the other way around.
- Two-handed weapons need both hands planted; use IK or key both arms.
- The weapon tip is the readable point; animate it with an arc and a slight overshoot.

## 7. Combat animation

### 7.1 The readable attack

Every attack needs:

1. **Distinct silhouette** in the first 3 frames.
2. **Clear direction** — the player should know where it will hit.
3. **A contact frame** with a strong pose.
4. **A recovery** that leaves the character vulnerable.
5. **A cancel window** that rewards timing without removing commitment.

If all attacks look like "arm goes forward," the combat is unreadable no matter how many particles you add.

### 7.2 Combo logic

- Buffer input in the last 40–60% of the current attack.
- Cancel into the next attack only in the cancel window.
- Reset the combo after 0.6–1.0 s of no input.
- Each combo step changes direction, height, or rhythm. Do not repeat the same arc three times.

### 7.3 Hit reactions

- Directional: react away from the hit direction, not always backward.
- Light hit: head snap, shoulder turn, 2-frame hold.
- Heavy hit: whole-body stagger, foot slide, longer recovery.
- Use `Action2` or higher so the reaction overrides the attack.
- Do not let the hit reaction cancel the damage; fire damage on the contact frame, then play the reaction.

### 7.4 Block and parry

- Block: compact silhouette, arms in front, weight back, small pushback on impact.
- Parry: a sharp 2–4 frame deflect, bright accent, hitstop, then a counter window.
- The parry pose must be visually distinct from block at a glance.

## 8. Creature animation

- Quadrupeds: front legs and back legs alternate in a 4-beat gait; the spine flexes.
- Flyers: wing downstroke is fast, upstroke is slower; the body bobs opposite the wings.
- Giants: slow anticipation, long recovery, camera shake on each step, debris on footfall.
- Swarms: individual variation, but a shared direction; never perfect synchronization.
- Tentacles/tails: animate the base, let the tip lag; use 2–3 overlapping sine waves.

## 9. First-person animation

- Arms need their own rig and camera; do not reuse the third-person body animation.
- Keep the weapon in the lower-right or lower-center, with a clear view of the crosshair.
- Idle sway is 0.5–1.5°, breathing is slow, walk bob is subtle (0.05–0.15 studs of camera travel; large bob causes motion sickness).
- Reload and inspect animations are where first-person games show personality.
- Check clipping at the screen edges and during sprint/FOV changes.

## 10. Procedural layers

Baked clips handle the main action. Procedural motion handles the infinite variation.

### 10.1 Look-at

Use `IKControl` (`Enum.IKControlType.LookAt`) with the spine/neck as the chain and the head as the end effector. Clamp the angle so the character does not break its neck. Weight by distance and whether the target is in front.

### 10.2 Foot planting

Use `IKControl` (`Position`) on each leg, with a target part at the ground contact. Smooth the target, clamp the knee, and blend weight by speed. Test on slopes and stairs; IK that only works on flat ground is worse than no IK.

### 10.3 Breathing and idle noise

Add a slow sine to the spine/chest and a smaller one to the head, with different periods (e.g., 4.2 s and 6.7 s). Perfectly synchronized cycles read as robotic.

### 10.4 Lean and turn

Lean the body into acceleration and turn the head/chest toward the movement direction before the feet. Use a spring, not a snap. Keep the lean under 12° for third-person readability.

### 10.5 Spring bones

For tails, hair, cables, and cloth, use a damped spring per bone. Stiffness high, damping medium, gravity small. Clamp the maximum angle to avoid explosions.

## 11. 2D sprite animation

### 11.1 Format

- Use a horizontal or grid sprite sheet with power-of-two dimensions.
- Keep each frame the same size; use `ImageRectSize` and `ImageRectOffset`.
- Set `ResampleMode = Enum.ResamplerMode.Pixelated` for pixel art, `Default` for painted art.
- Export at 1× and 2×; test on a phone.

### 11.2 Timing

| Style | Frame rate | Notes |
|---|---|---|
| Pixel art | 8–12 fps | hold frames; let the eye fill in |
| Hand-drawn | 12–24 fps | smears on fast motion |
| UI motion | 30–60 fps | tween, not frame-by-frame |
| VFX flipbook | 16–30 fps | match the effect's arc |

### 11.3 Principles in 2D

- Anticipation: 1–2 frames of opposite motion.
- Smear: 1 frame of stretched/distorted shape on the fastest motion.
- Follow-through: 1–2 frames of overshoot.
- Hold: repeating a frame is not laziness; it is timing.
- Silhouette: the same black-shape test applies.

## 12. Animation and VFX timing

Animation and FX must share one clock. The contact frame is the anchor:

```text
Frame 0        wind-up starts; small charge FX
Frame 4–6      anticipation peak; audio whoosh begins
Frame 8        contact; damage, hitstop, impact FX, camera impulse
Frame 9–12     debris / linger / smoke
Frame 12–18    recovery; FX dissipates
```

If the VFX peaks before or after the contact frame, the hit feels wrong even if both look good in isolation.

## 13. Implementation patterns

### 13.1 Animation controller

```lua
--!strict
-- file: ReplicatedStorage/Shared/AnimationKit.luau
local AnimationKit = {}

export type Clip = {
	animation: Animation,
	priority: Enum.AnimationPriority?,
	looped: boolean?,
	fade: number?,
}

function AnimationKit.load(animator: Animator, clips: { [string]: Clip }): { [string]: AnimationTrack }
	local tracks = {}
	for name, clip in clips do
		local track = animator:LoadAnimation(clip.animation)
		track.Priority = clip.priority or Enum.AnimationPriority.Action
		track.Looped = clip.looped == true
		tracks[name] = track
	end
	return tracks
end

function AnimationKit.play(
	tracks: { [string]: AnimationTrack },
	name: string,
	fade: number?,
	weight: number?,
	speed: number?
): AnimationTrack?
	local track = tracks[name]
	if not track then
		return nil
	end
	track:Play(fade or 0.1, weight or 1, speed or 1)
	return track
end

function AnimationKit.stop(tracks: { [string]: AnimationTrack }, name: string, fade: number?)
	local track = tracks[name]
	if track then
		track:Stop(fade or 0.1)
	end
end

return AnimationKit
```

### 13.2 Combo buffer

```lua
-- file: StarterPlayerScripts/CombatController.client.luau
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local animator = humanoid:WaitForChild("Animator") :: Animator

local ATTACKS = {
	{ id = "rbxassetid://LIGHT_1", next = "LIGHT_2", window = { 0.35, 0.7 } },
	{ id = "rbxassetid://LIGHT_2", next = "LIGHT_3", window = { 0.4, 0.75 } },
	{ id = "rbxassetid://LIGHT_3", next = nil, window = { 0.55, 0.9 } },
}

local tracks = {}
for index, attack in ATTACKS do
	local animation = Instance.new("Animation")
	animation.AnimationId = attack.id
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Action
	tracks[index] = track
end

local combo = 0
local buffered = false
local attacking = false

local function playAttack(index: number)
	attacking = true
	combo = index
	local track = tracks[index]
	track:Play(0.06, 1, 1)
	track:GetMarkerReachedSignal("Hit"):Once(function()
		-- The server validates damage; this is presentation timing only.
		ReplicatedStorage.Remotes.Attack:FireServer()
	end)
	track.Stopped:Once(function()
		attacking = false
		if buffered and ATTACKS[index].next then
			buffered = false
			playAttack(index + 1)
		end
	end)
end

local function requestAttack()
	if attacking then
		local track = tracks[combo]
		local t = track.TimePosition
		local window = ATTACKS[combo].window
		if t >= window[1] and t <= window[2] then
			buffered = true
		end
		return
	end
	playAttack(1)
end

game:GetService("ContextActionService"):BindAction(
	"Attack",
	function(_, state)
		if state == Enum.UserInputState.Begin then
			requestAttack()
		end
		return Enum.ContextActionResult.Pass
	end,
	false,
	Enum.UserInputType.MouseButton1,
	Enum.KeyCode.ButtonR2
)
```

### 13.3 Hitstop (client feel)

Freeze the animation tracks, not the world. Changing `workspace.Gravity` affects every player and physics object; it is almost never what you want in multiplayer.

```lua
-- file: StarterPlayerScripts/Hitstop.client.luau
local function freezeTracks(animator: Animator, seconds: number)
	local tracks = animator:GetPlayingAnimationTracks()
	local speeds = {}
	for _, track in tracks do
		speeds[track] = track.Speed
		track:AdjustSpeed(0)
	end
	task.delay(seconds, function()
		for _, track in tracks do
			track:AdjustSpeed(speeds[track] or 1)
		end
	end)
end
```

If two hits overlap, extend the existing timer instead of starting a second restore; otherwise the first timer releases the freeze early.

### 13.4 Footstep markers

```lua
local function bindFootsteps(track: AnimationTrack, onStep: () -> ())
	track:GetMarkerReachedSignal("FootLeft"):Connect(onStep)
	track:GetMarkerReachedSignal("FootRight"):Connect(onStep)
end
```

Name the markers `FootLeft` / `FootRight` in the animation. Randomize pitch and volume on the client, not the server.

### 13.5 Look-at IK

```lua
local function makeLookAt(character: Model, target: BasePart): IKControl
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local head = character:WaitForChild("Head") :: BasePart
	local upperTorso = character:WaitForChild("UpperTorso") :: BasePart

	local ik = Instance.new("IKControl")
	ik.Type = Enum.IKControlType.LookAt
	ik.ChainRoot = upperTorso
	ik.EndEffector = head
	ik.Target = target
	ik.Weight = 0.65
	ik.SmoothTime = 0.15
	ik.Parent = humanoid
	return ik
end
```

Clamp the target angle and disable the IK when the target is behind the character. IK is a layer, not a replacement for a good base pose.

## 14. Animation QA

- [ ] Silhouette reads in black at gameplay distance.
- [ ] Contact frame matches the damage/VFX/sound frame.
- [ ] No foot sliding at the intended `WalkSpeed`/`RunSpeed`.
- [ ] Loop seam is invisible.
- [ ] Anticipation is readable from the gameplay camera.
- [ ] Recovery leaves a real vulnerability window.
- [ ] Blend in/out has no pop.
- [ ] First-person: no clipping through the camera or weapon.
- [ ] Mobile: no animation that depends on a control the player does not have.
- [ ] 0.25× playback looks deliberate; 2× playback still reads.
- [ ] Secondary motion (hair, cloth, weapon) settles, not snaps.
- [ ] The animation still works when the character is moving, jumping, or ragdolled.
