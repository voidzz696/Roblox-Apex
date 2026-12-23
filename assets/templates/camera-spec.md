# Camera Spec — [Game / Mode]

## Identity

| Field | Value |
|---|---|
| Mode | first / third / top-down / fixed / scriptable |
| Genre | action / shooter / RPG / obby / horror / sim |
| Core verb | the action the camera must frame |
| Hero shot | the one frame that sells the game |
| Platform | phone / PC / console / VR |

## Rig

| Field | Value |
|---|---|
| Pivot | root + ___ studs |
| Distance | ___ studs |
| Shoulder offset | ___ studs |
| Look-ahead | ___ studs, response ___ /s |
| Pitch clamp | ___° … ___° |
| Position response | ___ /s |
| Rotation response | ___ /s (stick/touch) |
| Mouse | direct / smoothed |

## FOV

| State | FOV | Transition |
|---|---|---|
| Gameplay | | |
| Aim | | 0.15–0.25 s |
| Sprint | | |
| Cinematic | | |
| First person | | |

## Collision

| Field | Value |
|---|---|
| Probe | 1 ray / 3-ray fan / 5-ray fan |
| Margin | 0.5–1 stud |
| Pull-in response | 20–30 /s |
| Release response | 4–8 /s |
| Ignored | character, pets, particles, decorative parts |
| Close-range fallback | fade character / hide head / none |

## Framing

- Center reserved for:
- Subject on which third:
- Headroom:
- Lead room:
- Foreground / midground / background:
- 150 px read:
- Boss fill (% of screen height):
- Landmark visibility:

## Combat camera

| Field | Value |
|---|---|
| Lock-on | yes / no; blend ___ s |
| Target cone | ___° half-angle |
| Hysteresis | ___ |
| Shake max | ___ studs / ___° |
| Shake decay | ___ /s |
| FOV kick | ___° |
| Hitstop interaction | freeze / shake / none |
| Player aim override | never |

## Cutscenes

| Field | Value |
|---|---|
| Camera type | Scriptable |
| Restore | CameraType.Custom + subject |
| Cut vs move | |
| Letterbox | none / ___% |
| Skip | any time, restores input |
| Fade | ___ s |
| Input lock | |

## Input and accessibility

| Field | Value |
|---|---|
| Mouse sensitivity | saved, 0.3–3.0 |
| Gamepad dead zone | ~0.15 |
| Touch orbit zone | right side |
| Invert Y | separate, saved |
| Shake toggle | yes |
| Head bob toggle | yes |
| FOV slider | 60–100 / fixed |
| Reduce motion | no shake, no bob, no FOV kick |

## Performance

| Metric | Budget |
|---|---|
| Camera update | RenderStepped / BindToRenderStep at camera priority |
| Raycasts per frame | ≤ 5 |
| Per-frame allocations | 0 |
| ViewportFrame previews | update on selection only |
| Measured frame time (lowest phone) | |

## QA

- [ ] Core verb and next threat read at 150 px.
- [ ] Pitch clamped; collision never changes yaw.
- [ ] Probe has thickness; pulls in fast, releases slow.
- [ ] Mouse direct; stick/touch smoothed.
- [ ] Shake capped, decays, toggleable.
- [ ] FOV kicks rare and reversible.
- [ ] Lock-on blends and does not flicker.
- [ ] Cutscene restores camera, FOV, and input.
- [ ] First-person viewmodel does not clip; bob toggleable.
- [ ] Respawn re-centers without a spin.
- [ ] One camera script, no per-frame allocations.
- [ ] Tested on phone, gamepad, and mouse.

## Notes / iteration log

| Date | Change | Why |
|---|---|---|
| | | |
