# Case 16 — Sprite run and attack for a 2D fighter

**Focus:** 2D animation, timing charts, sprite sheets, silhouette, cutout vs. frame-by-frame, Roblox playback.

## Prompt

```text
Use roblox-apex. I'm making a 2D pixel fighting game inside Roblox with
ImageLabels. I need a run cycle and a light attack for a 48 px knight with a
spear. The run currently looks like he's gliding and the attack has no impact.
Give me the timing chart, frame counts, contact frames, spacing notes, sheet
layout, pivot, palette/outline rules, and the Roblox playback setup. The game
runs at 60 fps and the character moves at 18 studs/s. No 60 fps sprite authoring,
no sub-pixel motion, and no "add more frames" as the fix.
```

## Must include

- A **2D animation contract**: format, canvas, authored fps, frames, pivot, export.
- A **timing chart** for the run with contact / down / pass / up phases.
- **Stride math** connecting 18 studs/s to cycle length and stride.
- A **contact frame** for the attack and a hold that sells weight.
- **Spacing** guidance: slow at extremes, fast through the middle.
- **Anticipation, smear, follow-through** frame counts.
- **Silhouette at 64 px** and in grayscale.
- **Pixel rules**: integer movement, 1 px outline, 8–16 colors, no AA.
- **Sheet layout**: frame size, columns, power-of-two, padding, pivot.
- **Roblox playback**: `ImageRectOffset` / `ImageRectSize`, `ResampleMode`, accumulator.
- Honest note about what needs a 0.25× playback or device test.

## Must avoid

- Fixing "floaty" by adding frames without changing spacing.
- A run with no airborne frames or a walk with airborne frames.
- Sub-pixel movement or non-integer scaling in pixel art.
- A contact frame that is not identifiable.
- Smoothing pixel art with the default sampler.
- A single-frame attack with no recovery.
- Claiming the cycle was played in Studio if it was not.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Contact and silhouette read at 64 px in grayscale |
| Animation | Timing chart, spacing, and contact hold solve the glide |
| Specificity | Frame counts, fps, stride, and pivot are numbers |
| UI/2D | Sheet layout and playback are implementable as written |
| Honesty | Separates design from unrun playback/device tests |

## Pass bar

Apex Score ≥ 85, no hard fails, and the run's cycle length is derived from speed and stride rather than guessed.
