# Case 03 — Weighted run cycle

**Focus:** Animation, contact, stride math, blending.

## Prompt

```text
Use roblox-apex. Animate an R15 run cycle for a heavy armored knight at
WalkSpeed 24. It should feel weighty but still responsive. Give me the frame
table at 30 fps, the joint priorities, the foot-plant math, the blend settings,
and the Luau to play it without foot sliding. Include a sprint variant.
```

## Must include

- **Frame table** with contact, down, passing, up, and mirror, at 30 fps.
- **Stride math**: how far each step covers at `WalkSpeed 24`, and the cycle length that prevents sliding.
- **Anticipation/weight**: hip drop, shoulder counter-rotation, armor secondary motion, head stabilization.
- **Joint priorities** and which tracks are keyed vs. procedural.
- **Blend settings**: fade in/out, weight, speed adjustment (`AdjustSpeed`, not `Speed`).
- **Foot planting** and how to verify it.
- **Sprint variant**: what changes (lean, arm drive, cadence), without becoming a different clip.
- **First-person / camera note** if relevant.
- **QA list**: 0.25× playback, seam, foot slide, pop, mobile.

## Must avoid

- A 12-frame cycle at WalkSpeed 24 with no stride calculation.
- "Make it look natural" with no poses or frames.
- Using `AnimationTrack.Speed` as a writable property.
- `Humanoid:LoadAnimation` (deprecated) instead of `Animator:LoadAnimation`.
- Constant hip bob that makes the camera seasick.
- Claiming the cycle is tested without playback evidence.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Animation | Weight is in the hips and recovery; contact poses are distinct; no float |
| Readability | Silhouette changes clearly through the cycle |
| Specificity | Stride numbers and frame counts are explicit |
| Performance | Track count and priorities are deliberate |
| Honesty | Distinguishes calculated stride from verified in-Studio playback |

## Pass bar

Apex Score ≥ 85, no hard fails, and the stride math is internally consistent with `WalkSpeed 24` and the chosen frame count.
