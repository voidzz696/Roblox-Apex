# Animation Spec — [Clip Name]

## Identity

| Field | Value |
|---|---|
| Rig | R15 / R6 / custom / creature |
| Length | ___ s (___ frames at 30 fps) |
| Loop | yes / no |
| Priority | Idle / Movement / Action / Action2 / Action3 |
| Owner | client / server |
| Source file | |
| Asset id | `rbxassetid://` |

## Intent

**What the player should feel:**

**What the animation communicates (direction, weight, danger, speed):**

**Where it sits in the state machine:** triggered by ___; cancels ___; cancelled by ___.

## Key poses

| Frame | Pose | Silhouette intent |
|---|---|---|
| 0 | | |
| | Anticipation | |
| | Contact | |
| | Follow-through | |
| | Recovery | |
| end | | |

## Timing

| Beat | Frame | Duration | Notes |
|---|---|---|---|
| Anticipation | | | |
| Contact | | | |
| Follow-through | | | |
| Recovery | | | |
| Cancel window | | | |
| Loop seam | | | |

**Root motion:** none / scripted / baked. If scripted, what moves the character and when?

## Layers

- Keyed joints:
- Unkeyed joints (left to procedural):
- Secondary motion (hair, cloth, weapon, tail):
- IK targets (feet, hands, look-at):

## Events

| Marker | Frame | Gameplay event |
|---|---|---|
| `Hit` | | damage / hitstop / VFX / sound |
| `FootLeft` | | footstep |
| `FootRight` | | footstep |
| `FX` | | secondary effect |
| `End` | | return to locomotion |

## Blending

- Fade in: ___ s
- Fade out: ___ s
- Weight:
- Speed multiplier:
- Conflicting tracks to stop:
- First-person variant:

## VFX / audio sync

| Time | Animation | VFX | Sound |
|---|---|---|---|
| 0 | | | |
| contact | | | |
| recovery | | | |

## QA

- [ ] Contact frame matches damage/VFX/sound.
- [ ] No foot sliding at intended `WalkSpeed`.
- [ ] Loop seam invisible.
- [ ] Anticipation readable from gameplay camera.
- [ ] Recovery has a real vulnerability.
- [ ] No blend pop.
- [ ] First-person clipping checked.
- [ ] 0.25× and 2× playback read.
- [ ] Works while moving/jumping/ragdolled.
- [ ] Mobile performance checked.

## Notes / iteration log

| Date | Change | Why |
|---|---|---|
| | | |
