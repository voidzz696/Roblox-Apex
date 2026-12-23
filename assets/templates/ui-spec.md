# UI Spec — [Screen / Component]

## Identity

| Field | Value |
|---|---|
| Screen / component | HUD / menu / shop / inventory / dialogue / icon set |
| Platform priority | phone / PC / console / all |
| Input | touch / mouse+keyboard / gamepad |
| Owner | client |
| Source file | |

## Layout

- Design size: ___ × ___ px
- Grid: 8 pt (4 pt for tight)
- Safe areas: `ScreenInsets` = ___
- Screen edge margin: ___
- Component padding: ___
- Tap target minimum: 44 × 44 px (48 recommended)

## Type

| Role | Family | Size | Weight | Line height | Color |
|---|---|---|---|---|---|
| Caption | | 12 | | | |
| Body | | 14 | | | |
| Label | | 16 | | | |
| Title | | 20 | | | |
| H1 | | 28 | | | |
| H2 | | 36 | | | |

## Color roles

| Role | Hex | Contrast vs. background |
|---|---|---|
| Background | | |
| Surface | | |
| Surface high | | |
| Text | | |
| Text muted | | |
| Accent | | |
| Danger | | |
| Success | | |
| Warning | | |

## Components

| Component | Size | States | Notes |
|---|---|---|---|
| Button | | default/hover/pressed/disabled/focus/loading | |
| Card | | | |
| Tab | | | |
| Input | | | |
| Bar | | | |
| Icon | 24/32 | | |

## States

| State | Visual | Behavior |
|---|---|---|
| Default | | |
| Hover | | |
| Pressed | | |
| Selected | | |
| Disabled | | |
| Focus | | |
| Loading | | |
| Error | | |

## Motion

| Action | Duration | Easing | Notes |
|---|---|---|---|
| Button press | 0.08–0.12 | Quad Out | |
| Hover | 0.10–0.15 | Quad Out | |
| Panel open | 0.20–0.30 | Quint Out | |
| Panel close | 0.15–0.20 | Quad In | |
| Tab switch | 0.15–0.22 | Quad Out | |
| Reward pop | 0.25–0.40 | Back Out | |
| Screen transition | 0.25–0.45 | Quint InOut | |

- Reduced motion path:
- Stagger policy:
- What never animates:

## Navigation

- Gamepad focus order:
- Default selected object:
- Back/cancel:
- Focus trap check:

## Accessibility

- Contrast: body 4.5:1, large 3:1.
- Colorblind backup:
- Text scale:
- Safe area:
- Photosensitivity:
- Subtitles/captions:
- Remappable controls:
- Sound-off readability:

## Export

- Format: PNG / JPG
- 1× / 2×:
- Max file size:
- Thumbnail 150 px test:
- Icon 512 × 512:

## QA

- [ ] Reads at 150 px and full screen.
- [ ] Type scale consistent.
- [ ] 8 pt spacing.
- [ ] Contrast passes.
- [ ] All states implemented.
- [ ] Gamepad focus visible and never trapped.
- [ ] Tap targets ≥ 44 px.
- [ ] Safe areas respected.
- [ ] Long/localized strings do not clip.
- [ ] Motion respects reduced motion.
- [ ] HUD does not cover the gameplay focal point.
- [ ] No fake UI or misleading thumbnails.

## Notes / iteration log

| Date | Change | Why |
|---|---|---|
| | | |
