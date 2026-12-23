# Sprite Spec — [Clip Name]

## Identity

| Field | Value |
|---|---|
| Use | character / enemy / FX / UI / icon animation |
| Format | frame-by-frame / cutout / flipbook |
| Clip | run / attack / hit / idle / pop |
| Style | pixel / painted / vector / cutout |
| Loop | yes / no, seam frame |

## Sheet

| Field | Value |
|---|---|
| Frame size (px) | |
| Columns × rows | |
| Frame count | |
| Sheet size (px) | power-of-two |
| Padding | 0 px pixel / 1–2 px painted |
| Order | left → right, top → bottom |
| Pivot | feet / center / grip, in px |
| Naming | `chr_` / `fx_` / `ui_` + clip + frames |

## Timing

| Phase | Frames | Rate | Notes |
|---|---|---|---|
| Anticipation | | | |
| Contact | | | gameplay frame |
| Recovery | | | |
| Hold | | | |
| Total | | fps | |

- Authored fps:
- Display fps:
- Cycle length (s):
- Stride / speed match:
- Events (frame → event):

## Palette and outline

| Field | Value |
|---|---|
| Colors | 8–16 |
| Outline | 1 px, color |
| Anti-aliasing | off / on |
| Dithering | none / 2–3 px |
| Shadow | separate sprite / baked / none |

## Read

- Silhouette at 64 px:
- Grayscale read:
- One readable change per frame:
- Weapon/tool extends silhouette:
- Face detail at display size:

## Implementation

| Field | Value |
|---|---|
| Container | ImageLabel / ImageButton / BillboardGui |
| ResampleMode | Pixelated / Default |
| Animation module | `SpriteAnimator` / custom |
| Events | BindableEvent / attribute |
| Motion reduced | fade fallback |

## QA

- [ ] Contact frame named and held.
- [ ] Spacing is uneven (slow extremes, fast middle).
- [ ] Loop seam invisible at 1× and 0.25×.
- [ ] Reads at 64 px and in grayscale.
- [ ] Pivot at feet or grip.
- [ ] Pixel art has no sub-pixel motion.
- [ ] Sheet is power-of-two with equal frames.
- [ ] Export is lossless PNG with alpha.
- [ ] `ImageRectOffset` wraps inside the sheet.
- [ ] Display size is an integer multiple for pixel art.

## Notes / iteration log

| Date | Change | Why |
|---|---|---|
| | | |
