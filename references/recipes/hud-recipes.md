# HUD recipes

Concrete layouts and behavior specs for the HUD types that ship most often. Sizes are at **1080p** unless noted; scale the root with `UIScale`, never the tap targets.

For the rules behind these recipes, read `references/25-hud-and-combat-ui.md`.

## 1. Third-person combat HUD

```text
ScreenGui  ScreenInsets = CoreUISafeInsets
└── HUD (Frame, full screen, BackgroundTransparency = 1)
    ├── TopLeft (party / status, 240×56)
    ├── TopCenter (objective, 360×40)
    ├── TopRight (settings + currency, 200×48)
    ├── Crosshair (center, 24×24, hidden when not aiming)
    ├── Vitals (bottom-left, 320×64)
    │   ├── HealthBar (320×18)
    │   ├── GhostBar (delayed loss)
    │   └── StaminaBar (320×8)
    ├── Abilities (bottom-right, 4 × 56 + gaps)
    └── StatusRow (above vitals, 6 × 32)
```

| Element | Size | Position | Update |
|---|---|---|---|
| Health bar | 320×18 | 32 px from left, 40 px from bottom | 20 Hz + on change |
| Ghost bar | 320×18 | behind health | tween 0.45 s |
| Stamina | 320×8 | 6 px under health | 20 Hz |
| Ability slot | 56×56 | 12 px gap, right-aligned | on change |
| Cooldown text | 18 px | centered | 10 Hz |
| Status icon | 32×32 | above vitals | on change |
| Objective | 360×40 | top-center, 24 px below inset | on change |

- Health and stamina share a left edge. Abilities share a right edge.
- The crosshair is the only element allowed in the center 40%.
- The objective is text-only and one line; a paragraph is a quest log, not a HUD.

## 2. Mobile combat HUD

| Zone | Element | Size |
|---|---|---|
| Bottom-left | virtual stick | 140–180 px diameter |
| Bottom-right | primary action | 96–112 px |
| Bottom-right arc | 3 abilities | 64–72 px, 12–16 px gaps |
| Lower-center | health | 240×14 |
| Top-left | party | 160×40 |
| Top-right | settings | 48×48 |

- Keep the bottom-right cluster inside a **quarter-circle** of the corner; the thumb sweeps, it does not reach.
- Primary action is the largest target and the closest to the thumb rest.
- Never place a tap target within 24 px of a screen edge or the notch.
- Add a **left-handed** mirror that swaps the stick and the action cluster.
- Hide the crosshair on touch unless the game is a shooter; the thumb is the reticle.

## 3. Boss health bar

```text
Top-center, 720×28 at 1080p
├── Backplate 720×36, 80% opacity
├── Fill (segmented by phase)
├── Phase notches at 66% and 33%
├── Name (left, 20 px)
└── Phase label (right, 14 px, muted)
```

- Appear with a 0.25 s slide + fade; do not pop in.
- Damage drains the fill over 0.2 s; the ghost segment catches up over 0.6 s.
- A phase transition is a 0.5 s flash + sound + notch break, not a color swap.
- The bar never covers the boss's telegraph area. If it does, move it or shrink it.
- On death, hold the empty bar for 0.8 s, then fade.

## 4. Damage numbers

| Field | Normal | Crit | Heal | Shield |
|---|---|---|---|---|
| Size (studs) | 1.2–1.6 | 1.8–2.2 | 1.4 | 1.2 |
| Color | #F2F2F2 | #FFB020 | #6FE08A | #6FA8FF |
| Outline | 1 px dark | 2 px dark | 1 px | 1 px |
| Rise | 2 studs | 2.5 studs | 1.5 studs | 1 stud |
| Lifetime | 0.45 s | 0.6 s | 0.5 s | 0.4 s |
| Hold | 0 ms | 100 ms at peak scale | 0 ms | 0 ms |

- Spawn offset: 0.5–1 stud toward the camera from the hit point.
- Merge hits within 0.15 s into one number; show `×3` rather than three stacked numbers.
- Pool 24–40; recycle oldest. Hide beyond 100 studs.
- Crits get a shape cue (star burst or outline), not only a color.

## 5. Ability slot states

| State | Visual | Motion |
|---|---|---|
| Ready | full color | none |
| Hover | 1.05 scale + 2 px ring | 0.08 s |
| Pressed | 0.95 scale, 10% darker | 0.05 s |
| Cooling | 55% dark overlay + seconds | vertical wipe |
| Just used | 0.1 s white flash | 0.1 s |
| Blocked | 2 px shake + red edge | 0.12 s |
| Charging | fill from bottom + threshold tick | continuous |
| No resource | desaturate + cost in red | none |

- Cooldown seconds update at 10 Hz. The wipe can update at 30 Hz.
- The keybind glyph sits in the bottom-right corner of the slot at 12–14 px.
- Do not use a radial sweep without a real radial mask; a vertical wipe plus a number is honest and readable.

## 6. Shop / inventory panel

```text
Panel 720×480, centered
├── Header 720×64: title, currency, close
├── Tabs 720×40: 3–5, one active
├── Grid 480×360: 4 columns × 3 rows, 96–128 px cells
├── Detail 200×360: preview, name, rarity, stats, buy
└── Footer 720×48: page, sort, filter
```

- Grid cell: icon 72–96 px, quantity bottom-right, rarity frame, selected state.
- Detail panel: one-line effect, three stat rows maximum, price, one primary button.
- Disabled buy button explains why (level, currency, owned) in one line.
- Keyboard/gamepad focus follows the visual grid: left/right within a row, up/down between rows.
- Empty, loading, locked, and max-owned states are designed, not default.

## 7. Toast and pickup feed

| Field | Rule |
|---|---|
| Position | right side, above the ability bar |
| Width | 240–320 px |
| Height | 40–48 px |
| Lifetime | 2.5–4 s |
| Stack | max 4 visible, oldest fades first |
| Content | icon + one line + optional amount |
| Motion | slide 12 px + fade, 0.15 s in, 0.2 s out |

- Do not animate each toast with its own tween chain; one controller updates the stack.
- A pickup feed that covers the crosshair is a bug.
- Critical warnings do not use the toast feed; they get their own channel.

## 8. HUD QA pass

- [ ] Screenshot at 150 px: can you name the primary value?
- [ ] Grayscale: do health, danger, and reward still separate?
- [ ] Full state: low health + all cooldowns + six statuses + damage numbers.
- [ ] Touch: every combat target ≥ 56 px with 12–16 px gaps.
- [ ] Gamepad: focus ring visible, order matches the visual grid, no trap.
- [ ] 20:9 and 4:3: nothing clips, nothing hides under the notch.
- [ ] 10 Hz cooldown text, 20 Hz health, no per-frame text writes.
- [ ] Damage numbers pooled and capped.
- [ ] Boss bar does not cover the telegraph.
- [ ] Reduced motion: no shake, no pulse above 2 Hz.
