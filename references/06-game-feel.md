# 06 — Game feel and juice

Game feel is the difference between "I pressed a button" and "I hit something." It is mostly timing, not assets.

This reference covers the feedback stack, hitstop, camera, sound, UI feedback, and tuning tables.

## 1. The feel contract

```text
Action:      what the player does
Weight:      light / medium / heavy / ultimate
Anticipation: how long before the action commits
Contact:     the exact frame of impact
Feedback:    animation + VFX + sound + camera + UI + hitstop
Recovery:    how long the player is committed
Read:        what the player learns from the result
```

Every action answers: **did it work, how hard, and what happens next?**

## 2. The feedback stack

Layer feedback so the player gets confirmation through multiple channels. Do not rely on one.

| Layer | Latency | Job |
|---|---|---|
| Input response | 0–50 ms | the button did something (animation start, click, muzzle) |
| Contact | 50–150 ms | the action connected (impact, damage number, hitstop) |
| Consequence | 150–500 ms | the result (enemy stagger, object breaks, score) |
| Reward | 0.5–2 s | the payoff (loot, level up, combo rank) |
| Memory | persistent | the story (scorch mark, corpse, high score) |

If the player has to wait for a server round-trip to see that their input registered, fix the local response first.

## 3. Hitstop

Hitstop is a brief freeze on contact. It makes a hit feel like it has mass.

| Hit | Duration | What freezes |
|---|---|---|
| Light | 40–70 ms | attacker + victim animation, small camera impulse |
| Medium | 70–110 ms | animation + a 1–2 frame VFX hold |
| Heavy | 100–160 ms | animation, VFX, camera; optional 1-frame color flash |
| Finisher | 160–260 ms | full scene except UI; slow-motion ease-out |

Implementation rules:

- Freeze **animation tracks** (`AdjustSpeed(0)`), not `workspace.Gravity`. Gravity affects everyone and physics objects; it is a multiplayer bug.
- Freeze the victim and the attacker, not the whole server.
- Do not freeze input; queue the next input.
- Ease out over 2–4 frames for heavy hits; a hard snap back feels cheap.
- On mobile/low-end, shorten hitstop by 30–50%; it eats responsiveness.

```lua
local function hitstop(animator: Animator, seconds: number)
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

## 4. Camera

The camera is the player's body. Move it with intent.

### 4.1 Shake

Use a **trauma** model, not random per-frame offsets. Trauma accumulates in 0..1 and decays; strength is trauma squared, so small hits stay subtle and heavy hits stay rare:

```lua
-- Events add trauma; the frame loop decays it.
local trauma = 0
local decay = 1.7

local function addTrauma(amount: number)
	trauma = math.clamp(trauma + amount, 0, 1)
end

-- In the render step, after the camera update:
trauma = math.max(0, trauma - decay * dt)
local strength = trauma * trauma
local offset = math.noise(t * frequency, seed) * maxOffset * strength
local roll = math.noise(t * frequency, seed + 11.3) * maxRoll * strength
```

Binding rules that prevent the usual bugs:

- Bind at `Enum.RenderPriority.Camera.Value + 1`, so you move the camera **after** the default camera script. `RenderStepped` runs too early and your offset can be overwritten.
- Store the **unshaken** base CFrame and remove only your own offset. Multiplying `camera.CFrame` every frame is fine only while something else rewrites the base each frame; on a static or scripted camera it drifts and never returns.
- `math.noise` already returns roughly −1..1. Do not remap it to hide a bias you did not design.

For the bound, drift-safe, client-side implementation, see [`patterns/CameraShake.luau`](../patterns/CameraShake.luau).

- Light hit: trauma 0.15–0.25.
- Heavy hit: 0.35–0.5.
- Explosion: 0.6–0.85, falloff by distance.
- Death: 1.0, slow decay.
- Do not shake on every UI click. It becomes noise.
- Add a reduced-motion toggle.

### 4.2 FOV and recoil

- FOV kick: 2–6° on heavy actions, 0.1–0.2 s out, 0.2–0.3 s back.
- Recoil: a spring, not a snap. Return to the original aim over 0.2–0.5 s.
- Aim-down-sights: 55–70° FOV for third person, 70–90° for first person; transition 0.15–0.25 s.
- Sprint: +5–10° FOV, subtle.
- Do not change FOV every frame; it causes motion sickness.

### 4.3 Framing

- Third person: camera at shoulder height, 8–14 studs back, slight offset.
- First person: weapon in the lower-right, crosshair at center, head bob 0.05–0.15 studs (2–4 px at a typical viewmodel scale).
- Look-ahead: camera leads the movement direction by 1–2 studs.
- Lock-on: frame the target and the player; do not center the target perfectly.
- Boss: pull back 20–30%, lower the camera, show the scale.

## 5. Sound

Sound is the cheapest, highest-impact polish in Roblox. A good sound layer makes a grey box feel AAA.

### 5.1 Layers

| Layer | Content | Timing |
|---|---|---|
| Transient | click, crack, whoosh, snap | 0 ms |
| Body | thud, boom, crunch, splash | 0–30 ms |
| Tail | debris, ring, reverb, ambience | 40–120 ms |

### 5.2 Variation

- Randomize `PlaybackSpeed` ±5–10% per play. `Pitch` is deprecated; use `PlaybackSpeed`.
- Randomize volume by ±10–15% (roughly 1–2 dB).
- Use 3–5 variants per common action; repetition is the enemy.
- Do not randomize the transient of a critical gameplay cue; the player needs to recognize it.

### 5.3 Spatial audio

```lua
local sound = Instance.new("Sound")
sound.SoundId = "rbxassetid://SOUND_ID"
sound.Volume = 0.6
sound.RollOffMode = Enum.RollOffMode.InverseTapered
sound.RollOffMinDistance = 8
sound.RollOffMaxDistance = 120
sound.Parent = attachment
sound:Play()
```

- 3D sounds must be parented to a `BasePart` or `Attachment` in the world.
- UI sounds: parent to `SoundService`, not the workspace.
- Use `SoundGroup` for master/music/SFX/UI, and duck music during dialogue.
- Keep concurrent sounds under ~16 on mobile.
- Add a mute toggle and a master `SoundGroup` that a settings menu can control.

### 5.4 Music

- One loop per mood, not one track for the whole game.
- Layer intensity: explore → combat → boss.
- Crossfade over 1–2 s, not a hard cut.
- Let silence do work. Constant music is exhausting.

## 6. UI feedback

- Damage numbers: rise 20–40 px, fade over 0.5–0.8 s, scale pop 1.2 → 1.0.
- Health: white lag bar behind the red bar, lerp over 0.25 s.
- Cooldowns: radial fill + number; flash when ready.
- Currency: count-up, not instant; 0.3–0.6 s.
- Buttons: press scale 0.96, release 1.0, 0.08–0.12 s.
- Notifications: slide in 0.2 s, hold 2–3 s, slide out 0.15 s.
- Do not animate the whole HUD on every hit; it becomes unreadable.

## 7. Tuning table

| Feel | Hitstop | Shake | FOV | Sound | VFX |
|---|---|---|---|---|---|
| Light | 40–70 ms | 0.15–0.25 | +1–2° | short transient | small spark |
| Medium | 70–110 ms | 0.25–0.4 | +2–4° | transient + body | burst + debris |
| Heavy | 100–160 ms | 0.35–0.55 | +4–6° | layered boom | hero effect + light |
| Ultimate | 160–260 ms | 0.6–0.85 | +6–10° | full stack + music dip | full-screen moment |
| Death | 200–400 ms | 0.8–1.0 | −4° | tail + silence | desaturate + slow |

These are starting points. Tune to the game's pace: a fast arena wants shorter hitstop; a heavy RPG wants longer.

## 8. Feel by genre

### 8.1 Fighting / brawler

- Hitstop and hit reactions are the core.
- Every attack has a distinct silhouette and a cancel window.
- Camera frames both fighters; shake is short and sharp.
- Block/parry feedback is louder than normal hits.

### 8.2 Shooter

- Muzzle flash, recoil, shell ejection, impact decals, hit markers.
- Audio tells you the surface and the direction.
- TTK (time to kill) is a design decision; do not add juice that hides it.
- Reload and inspect animations sell the weapon.

### 8.3 RPG / ARPG

- Numbers, rarity colors, loot beams, level-up bursts.
- Cooldown and resource feedback must be glanceable.
- Boss telegraphs need a unique color/shape language.
- Do not let VFX hide the hitbox or the health bar.

### 8.4 Obby / platformer

- Jump and land are the core feel.
- Coyote time (0.1–0.15 s), jump buffering (0.1–0.15 s), variable jump height.
- Land squash, dust, and a small camera dip.
- Checkpoint feedback is a full-sensory reward.
- Death is fast and readable; respawn is short.

### 8.5 Horror

- Restraint. Few effects, strong sound, long silences.
- The monster should be rare and readable.
- Footsteps, breathing, and environment creaks carry the dread.
- Jumpscares are a spice, not the meal.

### 8.6 Sim / tycoon

- Number go up must feel good: count-up, chime, particle pop, UI punch.
- Upgrade purchases need a visible transformation, not just a stat change.
- Keep the camera on the plot; do not force a cinematic for every purchase.

## 9. Worked feedback timeline

A medium sword hit at 60 FPS (1 frame = 16.7 ms) with a 150 ms network round trip is a **budget**, not a promise of measured latency:

| Time | Layer | What the player gets |
|---|---|---|
| 0 ms | Input response | swing starts locally, whoosh transient, button press settles |
| 0–50 ms | Commit | wind-up frames play; the client may predict presentation only |
| ~67 ms | Contact | active frame opens; hitstop starts, burst emits, body sound plays, trauma 0.4 is added |
| ~67–157 ms | Hitstop | 90 ms of frozen animation tracks (about 5 frames at 60 FPS, 3 at 30 FPS); input stays live and buffers |
| ~67–200 ms | Consequence | victim reacts, damage number rises, camera shake decays to zero |
| 200–500 ms | Reward | currency tick or hit confirm, health-bar lag settles |
| 0.5–2 s | Memory | debris settles, scorch/decals persist, combo counter updates |

Frame arithmetic that keeps this honest:

- Hitstop is stored and applied in **seconds**, never as a fixed frame count; 90 ms is 5.4 frames at 60 FPS but only 2.7 at 30 FPS. On low-end mobile, scale it to 50–70% (`45–63 ms` for a medium hit).
- One long frame cannot skip contact: the active window is the authority for damage, and presentation (VFX, sound, hitstop, number) triggers from the same contact event, not from wind-up end.
- Overlapping hitstop **clamps** to a global cap per target (for example 180 ms normal, 260 ms finisher) instead of summing; stacking three light hits must not freeze the scene for 300 ms.
- Camera trauma math uses the `CameraShake` defaults (`maxOffset = 0.85`, `maxRoll = 1.1°`, `decay = 1.7/s`). Strength is trauma squared:
  - Light `+0.2`: strength `0.04`, offset up to `0.034` studs, roll up to `0.044°`, decays in `0.12 s`.
  - Heavy `+0.5`: strength `0.25`, offset up to `0.21` studs, roll up to `0.275°`, decays in `0.29 s`.
  - Ultimate `+0.85`: strength `0.72`, offset up to `0.61` studs, roll up to `0.79°`, decays in `0.5 s`.
- A 150 ms ping must not delay the **local** swing, whoosh, or press animation. If the server rejects the hit, cancel or replace the predicted presentation once; never replay it twice.
- Feedback is capped by budgets, not by how much the hit matters: one pooled burst, one shot per layer, one damage number batch, one camera impulse.

Reduced-motion path: skip capture shake and hitstop camera roll, keep the animation freeze and sound, and replace the burst with an opacity-only flash so contact still reads. Colorblind path: light, medium, heavy, and ultimate differ in size, shape, count, and sound, not only color.

## 10. Failure patterns and fixes

| Failure | Why it feels wrong | Fix |
|---|---|---|
| VFX or sound lands 1–2 frames after contact | The eye sees the hit before the feedback, so it reads as lag | Fire every channel from the contact event; pool assets ahead of time |
| Hitstop freezes `workspace.Gravity` or the whole server | Every player and physics prop stutters; looks like a server bug | Freeze only the involved `Animator` tracks and local presentation |
| Camera offset accumulates every frame | Camera drifts and never returns to the authored view | Store base CFrame; apply only a bounded additive offset; restore when zero |
| Shake on every click and hit | Nausea and noise; the heavy hit stops feeling heavy | Reserve trauma for impact and damage; keep decay short; add a toggle |
| Full-screen flash longer than 2 frames | Accessibility hazard and hides the combat read | Keep flashes short, cap to 3/s, respect reduced motion |
| Damage number covers the boss telegraph | Player cannot read the next attack | Offset numbers, anchor to target, cap concurrent entries |
| UI animates on every hit | The HUD becomes unreadable during the exact moment decisions matter | Animate the changed value only; keep the HUD stable |
| Audio waits for the server hit confirmation | On 150 ms ping the sound lags visibly | Play the predicted transient locally; confirm or cancel once |
| One sound plays for every tier | Heavy and light hits become indistinguishable | Layer and pitch by weight; keep the transient recognizable |

## 11. Feel QA

- [ ] Every action has an immediate local response.
- [ ] Contact frame matches damage, VFX, sound, and hitstop.
- [ ] Light/medium/heavy are distinguishable with eyes closed (sound) and muted (visual).
- [ ] Camera shake is short, scaled, and toggleable.
- [ ] No full-screen flash longer than 2 frames.
- [ ] Sounds vary and do not repeat audibly.
- [ ] UI feedback does not cover the gameplay focal point.
- [ ] The game still feels responsive on 150 ms ping.
- [ ] Mobile: touch targets, no hover-dependent feedback, shorter hitstop.
- [ ] The 30-second test: a new player wants to do the action again.
