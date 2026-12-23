# Case 19 — Third-person action camera that does not fight the player

**Focus:** Camera rig, collision, framing, lock-on, shake, cutscenes, accessibility, input modes.

## Prompt

```text
Use roblox-apex. Fix and specify the camera for a third-person phone-first action
game with melee combat, a lock-on boss fight, and short skippable cutscenes. The
current camera clips through pillars, spins the player's aim after a lock-on
switch, shakes on every hit, and leaves the player staring at the floor on
touch. Give me the rig numbers, collision rules, framing, lock-on behavior,
shake/FOV budget, cutscene restore, sensitivity and accessibility settings, and
the Roblox implementation notes. No camera yaw changes from collision, no shake
on every hit, and no cutscene that leaves input locked.
```

## Must include

- A **camera contract**: mode, FOV, rig, collision, smoothing, framing, input.
- **Rig numbers**: pivot height, distance, shoulder offset, look-ahead, pitch clamp.
- **Smoothing table** using `1 - exp(-k * dt)`.
- **Collision**: probe with thickness, 0.5–1 stud margin, pull in fast / release slow, yaw unchanged.
- **Framing**: center reserved for threat/verb, subject on thirds, 150 px test.
- **Lock-on**: target cone, blend 0.15–0.25 s, hysteresis, no aim snap.
- **Shake/FOV**: capped, decaying, rare, toggleable; hitstop interaction.
- **Cutscenes**: Scriptable, restores Custom + subject + FOV + input, skip at any time.
- **Input**: mouse direct, stick/touch smoothed, dead zone, invert Y, saved sensitivity.
- **Accessibility**: shake and head-bob toggles, reduced motion, FOV range.
- **Implementation**: `RenderStepped` / `BindToRenderStep` at camera priority, one camera script, ≤ 5 rays on mobile.
- Honest note about what needs a device, touch, or gamepad test.

## Must avoid

- Collision that changes yaw.
- Camera smoothing on mouse aim that reads as input lag.
- Lock-on that teleports the camera or flickers between targets.
- Shake on every hit or FOV kick every frame.
- Cutscene without camera/input restore.
- Touch orbit starting on HUD buttons.
- Claiming phone/gamepad testing that was not run.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Core verb and threat sit in the center and read at 150 px |
| Animation | Camera feel (smoothing, shake, FOV) is timed and restrained |
| Specificity | Pivot, distance, FOV, response, margins, and cones are numbers |
| UI/2D | Input modes and accessibility toggles are covered |
| Honesty | Separates design from unrun device/gamepad tests |

## Pass bar

Apex Score ≥ 85, no hard fails, and the collision/smoothing plan is implementable in one client camera script.
