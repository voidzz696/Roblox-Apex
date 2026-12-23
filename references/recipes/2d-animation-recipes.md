# 2D animation recipes

Frame tables for **sprite and cutout** work. Poses are described from the viewer's perspective. Counts are at the authored frame rate, not the display rate. Keep the relationships: anticipation < contact < recovery.

For the rules behind these tables, read `references/24-2d-animation.md`.

## 1. Pixel run — 8 frames at 12 fps

Sheet: 8 × 1, 48×48 frames, character facing right.

| Frame | Pose | Contact | Notes |
|---|---|---|---|
| 1 | Left heel strike, right arm forward | yes | body lowest, 1 px squash |
| 2 | Down: left knee bends, body absorbs | | lowest point of the cycle |
| 3 | Pass: right leg under body, left pushes | | body rising |
| 4 | Up: left toe off, right knee drives | | 1 px stretch, both feet off |
| 5 | Right heel strike, left arm forward | yes | mirror of 1 |
| 6 | Down: right knee bends | | |
| 7 | Pass: left leg under body | | |
| 8 | Up: right toe off | | loop to 1 |

- The airborne frames are 4 and 8. If the feet never leave the ground, this is a fast walk.
- Hold frame 1 and frame 5 for 2 frames if the character is heavy; use 1 frame for a light runner.
- Upper body counter-rotates 1 px opposite the hips. Do not rotate the whole sprite.
- Stride math: a 0.67 s cycle at 16 studs/s covers ~10.7 studs, or ~5.3 studs per step. If your stride is 1 stud, the cycle is wrong.

## 2. Pixel walk — 8 frames at 10 fps

| Frame | Pose | Notes |
|---|---|---|
| 1 | Left heel contact | no airborne phase |
| 2 | Down: weight accepted | body lowest |
| 3 | Pass: right leg swings under | body highest |
| 4 | Up: left toe pushes | |
| 5 | Right heel contact | mirror |
| 6 | Down | |
| 7 | Pass | |
| 8 | Up | loop to 1 |

- Walk holds contact for 2 frames; run holds for 1.
- Arms swing opposite the legs, 1–2 px of travel at this scale.
- The head stays at a constant height; bob the body, not the head.

## 3. Sprite light attack — 7 frames at 14 fps

| Frame | Pose | Fire |
|---|---|---|
| 1 | Neutral, weapon low | |
| 2 | Anticipation: weapon back, weight shifts | |
| 3 | Anticipation peak: 1 px lean back | |
| 4 | Contact: weapon extended, body forward | damage, sound, hitstop |
| 5 | Follow-through: weapon overshoots 1–2 px | |
| 6 | Recovery: weapon returns | |
| 7 | Neutral | |

- The contact frame is frame 4. VFX must peak there, not on frame 3 or 5.
- The smear is a single frame: stretch the blade along the arc, keep the hand anchored.
- At 14 fps, a 7-frame attack is 0.5 s. That is a light attack; a heavy attack needs 10–14 frames.

## 4. Sprite hit reaction — 4 frames at 14 fps

| Frame | Pose | Notes |
|---|---|---|
| 1 | Impact: body snaps back 2 px, head lags | |
| 2 | Overshoot: 1 px further, arms trail | |
| 3 | Hold: body still, weapon loose | the hold sells the hit |
| 4 | Return to neutral | blend into idle |

- Do not return in 1 frame; the snap is the hit, the hold is the weight.
- Flash the sprite white for 1–2 frames on impact. Do not tint the whole screen.
- A hit reaction that interrupts the attack must be a deliberate cancel window, not a random override.

## 5. Coin spin — 6 frames at 12 fps

| Frame | Width | Notes |
|---|---|---|
| 1 | 100% | face-on |
| 2 | 75% | turning |
| 3 | 45% | edge approaching |
| 4 | 12% | edge |
| 5 | 45% | turning back |
| 6 | 75% | |

- Do not animate a 3D coin in a 2D HUD; the projection fights the art style.
- Keep the vertical center fixed. A coin that bobs while spinning reads as a bug.
- The edge frame is the read: give it a bright rim, not a dark line.

## 6. UI pop — tweened, 0.14 s

| Time | Scale | Alpha |
|---|---|---|
| 0 ms | 0.85 | 0 |
| 60 ms | 1.04 | 1 |
| 140 ms | 1.0 | 1 |

- Use `Quad`/`Cubic` out. Do not bounce a button; bounce a reward.
- Scale from the anchor nearest the action, not the center of the screen.
- One pop per element. A list staggers 20–40 ms per item, capped at 0.3 s total.

## 7. Cutout idle — 4 s loop

| Time | Part | Motion |
|---|---|---|
| 0.0 s | torso | y +0, rotation 0° |
| 1.0 s | torso | y +2 px, rotation 1° |
| 2.0 s | head | rotation −1.5° |
| 3.0 s | arm | rotation +1° |
| 4.0 s | all | return to 0 |

- Offset the head and arm phases by 0.3–0.6 s so the rig does not pulse as one piece.
- Keep joint rotations under ±60°; beyond that the seam opens.
- Overlap joints by 2–4 px at 2× build size.

## 8. Flipbook impact — 8 frames at 24 fps

| Frame | Image | Notes |
|---|---|---|
| 1 | small bright core | anticipation |
| 2 | core grows, 2 streaks | |
| 3 | full flash, 6 streaks | peak |
| 4 | flash holds, streaks spread | 1-frame hold |
| 5 | core fades, debris appears | |
| 6 | debris spreads, core 50% | |
| 7 | debris fades | |
| 8 | empty | |

- 8 frames at 24 fps is 0.33 s. That is a light hit. A heavy hit is 12–16 frames.
- Use `FlipbookLayout = Grid4x4` with `FlipbookMode = OneShot` for a one-shot sheet; `Loop` for ambient.
- Keep cells square. A 4×4 grid on a non-square sheet stretches every frame.
- The peak is frame 3; align it with the damage frame and the sound transient.

## 9. Sprite sheet checklist

- [ ] Sheet is power-of-two and every frame is the same size.
- [ ] Frame order is left → right, top → bottom.
- [ ] The contact frame is identifiable by number.
- [ ] The loop seam is invisible at 1× and 0.25×.
- [ ] Pixel art is exported at 1× and displayed with `Pixelated`.
- [ ] Painted art has a 1–2 px gutter and uses the default sampler.
- [ ] The pivot is at the feet or grip.
- [ ] The sprite reads at 64 px and in grayscale.
- [ ] UI motion has a reduced-motion path.
- [ ] Flipbook cells are square and the effect peaks on the gameplay frame.
