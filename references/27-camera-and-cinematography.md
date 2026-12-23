# 27 — Camera and cinematography

The camera is not a viewer. It is the player's body, the editor's cut, and the first thing a screenshot test judges. A great map shot through a bad camera looks like a bad map. A cheap animation framed with intent looks expensive.

This reference covers camera modes, third-person math, framing, combat camera, cutscenes, first-person, collision, sensitivity, accessibility, and the implementation contract.

## 1. The camera contract

```text
Mode:        first / third / top-down / fixed / scriptable cutscene
FOV:         gameplay, aim, sprint, cinematic (degrees)
Rig:         pivot height, distance, shoulder offset, look-ahead
Collision:   probe shape, margin, pull-in speed
Smoothing:   position and rotation response, in 1/s
Framing:     what occupies the center, the thirds, the negative space
Shake:       max translation, rotation, decay, toggle
Input:       mouse, touch, gamepad sensitivity, invert Y
Cuts:        when the camera cuts, when it moves, when it never moves
Test:        gameplay framing, 150 px read, motion sickness, occlusion
```

If you cannot answer "what is in the center of the screen during the core verb?", the camera is undirected.

## 2. Camera modes

| Mode | Use | Watch |
|---|---|---|
| Third person (custom) | action, RPG, platformer | occlusion, shoulder offset, look-ahead |
| First person | shooters, horror, immersion | viewmodel, FOV, motion sickness |
| Top-down / isometric | tactics, sims, twin-stick | readability of height, shadows, cursor |
| Fixed / room-based | horror, adventure, diorama | player losing sight of self |
| Scriptable / rail | cutscenes, intros, finishers | restoration after the cut |
| Orbital / showcase | menus, pet preview, shop | input conflicts |

- Do not switch modes mid-combat without a fade or a clear beat. The player builds a mental map from the camera: changing it changes the map.
- A cosmetic pet preview, an item icon, and a boss intro are all "camera work" even if they happen in a `ViewportFrame`. Framing rules still apply.

## 3. Third-person camera

### 3.1 The rig

```text
pivot        = root.Position + Vector3.new(0, 3.5–4.5, 0)   -- head height
yaw, pitch   = orbit angles; clamp pitch to -65° … +55°
desired      = pivot + offset(yaw, pitch) * (distance + shoulder)
distance     = 8–14 studs (action 10–13, exploration 12–16)
shoulder     = 1.5–3 studs to the right
look-ahead   = 1–2 studs in the movement direction, smoothed
```

- Clamp pitch. A camera that can look straight down or straight up loses the horizon and disorients on touch.
- The shoulder offset keeps the character off-center so the reticle area is clear. It also means the camera can clip the right wall more easily; test both shoulders.
- Look-ahead leads movement; it should never fight the player's manual rotation. Add it to the pivot, not to the input yaw.

### 3.2 Spring smoothing

Frame-rate-independent response:

```lua
local alpha = 1 - math.exp(-response * dt)
current = current:Lerp(target, alpha)
```

| Component | Response (1/s) |
|---|---|
| Position follow | 10–18 |
| Rotation follow (gamepad) | 8–14 |
| Rotation (mouse) | 30+ or direct |
| Look-ahead | 4–8 |
| Collision pull-in | 20–30 |
| Collision release | 4–8 |

- Mouse aim should feel direct; smoothing is for analog stick, touch drag, and follow motion. Smoothing a mouse creates lag the player will call "heavy".
- Pull in fast, release slow. A camera that snaps back out the instant a pillar clears will jitter.

### 3.3 Collision and occlusion

- Probe from the pivot to the desired camera position every frame (or every other frame on low-end devices).
- Use a fan of 3–5 rays or `Camera:GetPartsObscuringTarget` for thickness; a single center ray slips through door frames.
- Pull the camera to the nearest hit minus a **0.5–1 stud** margin. Never let geometry sit between the camera and the character's head.
- Ignore the character, cosmetic pets, particles, and decorative non-colliding parts in the probe.
- If the camera is forced very close, fade the character to a silhouette (or hide the head) rather than clipping inside it.
- Do not let collision change the camera's **yaw**; only the boom length. Changing yaw makes the player lose their aim.

```lua
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = { character }

local function solveBoom(pivot, desired, margin)
    local direction = desired - pivot
    local distance = direction.Magnitude
    if distance < 0.01 then
        return desired
    end
    local result = workspace:Raycast(pivot, direction.Unit * distance, params)
    if result ~= nil then
        -- Never exceed the hit distance. A fixed minimum would push the
        -- camera through a wall that is closer than that minimum.
        local safe = math.clamp(result.Distance - (margin or 0.75), 0.05, distance)
        return pivot + direction.Unit * safe
    end
    return desired
end
```

- If the solved distance drops below roughly **1.5 studs**, fade the character and/or pull the near plane in. Do **not** enforce a fixed minimum distance by pushing the camera past the hit point; that puts the camera inside the wall.
- Run the probe on the **client** that owns the camera; never replicate a camera rig.

`patterns/CameraBoom.luau` packages the fan probe: one reusable `RaycastParams`, a 1–5 ray fan (`rays = 2` is promoted to 3 so the fan is symmetric), a blocked clamp in the same frame, release smoothing when clear (`release = 0` snaps out instead of sticking), and `isBlocked()` / `isClose()` for the character fade. It changes boom length only and does not bind the camera; call it once per frame before `CameraShake` adds its offset.

### 3.4 Over-the-shoulder aim

- Shift the pivot, not just the camera: aim at a point 1.5–3 studs right of the head.
- Narrow FOV by **8–15°** when aiming; do not zoom to a telescope.
- Keep the reticle at the screen center where the ray lands; verify the projectile spawns from the muzzle and converges on the aim point.
- Reduce look-ahead while aiming; the player is placing the camera, not traveling.

## 4. Framing rules

| Rule | Application |
|---|---|
| Center | the core verb and the next threat; keep the HUD off it |
| Rule of thirds | put landmarks, faces, and objectives on the intersections |
| Headroom | 3–8% above the head in dialogue; none in action |
| Lead room | leave space in front of a moving subject |
| 180° rule | keep the subject on the same side of the line in a conversation or duel |
| 30° rule | change angle by at least 30° between cuts or the shot reads as a jump |
| Depth layers | foreground frame, midground subject, background story |
| Negative space | empty area is composition, not an unfinished map |

- Gameplay framing is not film framing: the center belongs to the reticle and the threat, not to a pretty face.
- Test the hero screenshot at **150 px**. If the subject and objective are not readable, the framing is too wide or too busy.
- A boss should fill **35–55%** of the screen height at the reveal; a background prop should not.

## 5. Combat camera

- **Lock-on**: orbit the target's midpoint, not the player. Blend in over 0.15–0.25 s; never teleport the yaw.
- **Multiple targets**: prefer the target nearest the camera center and within a forward cone (roughly 60° half-angle); add hysteresis so it does not flicker.
- **Shake**: translation 0.2–1.2 studs, rotation 1–3°, decay 1.5–2.5/s. Use `patterns/CameraShake.luau`; do not add a second shake system. The reduce-motion setting calls `shake:setEnabled(false)`.
- **FOV kicks**: 2–6° on heavy actions, 0.1–0.2 s out, 0.2–0.3 s back. Never on every hit.
- **Hitstop**: the camera freezes with the world; do not run shake during hitstop unless the shake is the hit.
- **Boss scale**: pull back as the boss enters, lower the camera, and keep the telegraph inside the frame.
- **Player control wins**: a cinematic impulse that moves the aim point is a bug. Camera effects add offsets on top of the player's camera; they never replace the base CFrame.

## 6. Cutscenes

| Beat | Camera | Timing |
|---|---|---|
| Establish | wide, high or low, slow drift | 1.5–4 s |
| Action | medium, stable, subject on a third | cut on motion |
| Reaction | close-up, eye line | 0.5–1.5 s |
| Reveal | push in or pull out to reveal scale | 1–3 s |
| Button | hold, then cut | 0.5–1 s |

- Use `Enum.CameraType.Scriptable` for the cut; restore `Enum.CameraType.Custom` and the humanoid subject when it ends.
- Cut on motion, not on a static pose. A hard cut on a still frame reads as a glitch.
- Use a fade only when time or place changes; use a cut for the same scene.
- Letterbox bars of **~12%** top and bottom on 16:9 approximate 2.35:1 (16:9 is 1.78:1; 1.78 ÷ (1 − 0.24) ≈ 2.34). Bars of **~5.5%** give 2:1. Do not letterbox during gameplay input.
- Every cutscene is skippable, restores the camera in the same frame, and unlocks input. Test the skip at 0.1 s, mid-scene, and at the last frame.
- Do not hide a loading screen behind a cutscene that cannot be skipped twice.

## 7. First person

- FOV **75–95°** for gameplay; narrow by 5–10° when aiming.
- The viewmodel is its own asset: separate scale, no clipping through walls, rendered with the camera. Do not scale a world weapon and hope.
- Head bob: **0.03–0.08 studs** vertical, locked to stride, with a toggle. Heavy bob is a motion-sickness bug.
- Camera offset: `Humanoid.CameraOffset` for lean/peek, not for permanent framing (it fights the default camera).
- Aim-down-sights transition: 0.15–0.25 s, ease out. Do not change FOV every frame.
- Crosshair is the only center element. Do not put the weapon's muzzle over the reticle.
- The player's body must not block the camera when looking down; fade the torso or use a dedicated first-person body.

## 8. Input and accessibility

| Input | Rule |
|---|---|
| Mouse | direct yaw/pitch, sensitivity setting, invert Y |
| Gamepad | right stick orbit, 8–14/s smoothing, dead zone ~0.15 |
| Touch | right-side drag to orbit; left side stays movement |
| Aim assist | cone 4–8°, magnetism falls off with distance; never snap the camera |
| Invert Y | separate axis toggle, saved |
| Sensitivity | 0.3–3.0 multiplier, saved |
| Reduce motion | disable shake, head bob, FOV kick; keep cuts |
| FOV | 60–100° slider on PC; fixed 60–80° on mobile |

- Never reset the player's sensitivity or invert setting on respawn.
- A shake toggle is not optional. For some players it is the difference between playing and not.
- Touch orbit must not start when the thumb lands on a HUD button; reserve a camera zone.
- Re-center the camera behind the character after respawn, fast (0.15 s) and without a spin.

## 9. Performance

- Camera work runs on the client in `RenderStepped` or `BindToRenderStep` at camera priority (`Enum.RenderPriority.Camera.Value + 1`), so it runs after the default camera and is not overwritten.
- One camera script. Do not stack three `RenderStepped` camera offsets from three modules; use `CameraShake` as the only post-camera offset.
- Cache `workspace.CurrentCamera` and rebind after a respawn if the instance is replaced.
- No `Instance.new` per frame. No raycast fan wider than 5 on mobile.
- Keep the probe list short: the character plus registered occluders.
- Do not run a full-screen `ViewportFrame` preview every frame; update it on selection change.

## 10. QA checklist

- [ ] The core verb and next threat sit in the center and read at 150 px.
- [ ] Pitch is clamped; yaw is never changed by collision.
- [ ] Shoulder offset keeps the character off-center without clipping the right wall.
- [ ] Look-ahead is smoothed and does not fight manual input.
- [ ] Collision uses a probe with thickness, pulls in fast, releases slow.
- [ ] Mouse is direct; gamepad/touch are smoothed.
- [ ] Shake is capped, decays, and has a toggle.
- [ ] FOV kicks are rare and never per-frame.
- [ ] Lock-on blends and has hysteresis.
- [ ] Cutscenes restore camera, input, and FOV; skip works at any time.
- [ ] First-person viewmodel does not clip; head bob is toggleable.
- [ ] Respawn re-centers without a spin.
- [ ] Camera runs once, at camera priority, with no per-frame allocations.
- [ ] Tested on phone, gamepad, and mouse; invert Y and sensitivity persist.

If the camera makes the player fight it, the best animation in the world plays behind a bad frame.
