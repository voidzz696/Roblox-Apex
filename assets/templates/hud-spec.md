# HUD Spec — [Screen Name]

## Identity

| Field | Value |
|---|---|
| Screen | combat / shop / inventory / map / menu |
| Camera | first / third / top-down |
| Input | touch / mouse / gamepad / keyboard |
| Primary value | the one thing that decides the next second |
| Secondary values | up to two |
| Ambient values | corners only |

## Layout

| Element | Size (px) | Anchor | Position | Update rate |
|---|---|---|---|---|
| Health | | | | |
| Resource | | | | |
| Abilities | | | | |
| Objective | | | | |
| Minimap | | | | |
| Currency | | | | |
| Status row | | | | |

- Center 40% reserved for:
- Primary action per mode:
- Safe area: `CoreUISafeInsets` / `DeviceSafeInsets`
- Root scale: `UIScale.Scale =`
- 16:9 / 20:9 / 4:3 checked:

## Type and color

| Role | Font | Size | Weight | Color | Contrast |
|---|---|---|---|---|---|
| Primary number | | | | | |
| Label | | | | | |
| Muted | | | | | |
| Warning | | | | | |
| Reward | | | | | |

- Banned combinations:
- Colorblind backup:
- Large-text behavior:

## States

| Element | Default | Hover | Pressed | Disabled | Focus | Loading | Error |
|---|---|---|---|---|---|---|---|
| Button | | | | | | | |
| Slot | | | | | | | |
| Row | | | | | | | |

- Focus order (`SelectionOrder` / `NextSelection*`):
- Reduced motion:

## Combat widgets

| Widget | Rule |
|---|---|
| Health loss/gain | |
| Ghost bar | |
| Cooldown | number + wipe, 10 Hz |
| Damage numbers | pool size ___, merge window ___ |
| Status cap | 6–8 |
| Boss bar | top-center, phase notches |
| Off-screen markers | clamp margin ___ |

## Mobile

| Zone | Element | Size | Gap to edge |
|---|---|---|---|
| Bottom-left | stick | | |
| Bottom-right | primary | | |
| Bottom-right arc | abilities | | |
| Top-right | settings | | |

- Left-handed mirror: yes / no
- Tap target minimum: 44 px / combat 56 px
- Thumb-zone test:

## Performance

| Metric | Budget |
|---|---|
| Visible text objects | |
| Updating widgets per frame | |
| Transient pool size | |
| Transparent full-screen layers | |
| Measured HUD frame time (lowest phone) | |

## QA

- [ ] 150 px screenshot names the primary value.
- [ ] Grayscale separates health, danger, reward.
- [ ] Full state tested (low health + cooldowns + statuses + numbers).
- [ ] Tap targets and gaps meet the minimums.
- [ ] Gamepad focus visible, ordered, no trap.
- [ ] 20:9 and 4:3 have no clipping.
- [ ] Cooldown text updates at 10 Hz, health at 20 Hz.
- [ ] Transients are pooled and capped.
- [ ] Critical cues have a non-audio, non-color channel.
- [ ] HUD frame time measured at full state.

## Notes / iteration log

| Date | Change | Why |
|---|---|---|
| | | |
