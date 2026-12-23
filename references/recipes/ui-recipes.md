# UI recipes

Copy-ready HUD, menu, and mobile patterns. Values are starting points for a **phone-first** game at a 390 × 844 logical viewport; scale with `UIScale` and test at 1920 × 1080 and on a notched phone.

The governing rule: **the HUD is a glance, not a dashboard.** If a number does not change a decision in the next three seconds, it does not belong on screen during play.

## 0. Tokens

```lua
local TOKENS = {
    space = { 4, 8, 12, 16, 24, 32, 48, 64 },
    radius = { sm = 4, md = 8, lg = 12, pill = 999 },
    type = { caption = 12, body = 14, label = 16, title = 20, h1 = 28, h2 = 36 },
    color = {
        bg = Color3.fromHex("#0B0F1A"),
        surface = Color3.fromHex("#151C2C"),
        surfaceHi = Color3.fromHex("#1F2A40"),
        text = Color3.fromHex("#F2F4F7"),
        textMuted = Color3.fromHex("#9AA6B8"),
        accent = Color3.fromHex("#66F2D5"),
        danger = Color3.fromHex("#E23E57"),
        success = Color3.fromHex("#4ADE80"),
    },
}
```

- 8 pt spacing grid. A 4 px exception is allowed for optical alignment, not for "it looked better."
- Body text 14 px minimum on phone; 16 px is safer.
- Tap targets 44 px minimum, 48 px preferred.
- Never rely on color alone; pair it with an icon, shape, or label.

## 1. HUD frame

```lua
local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ClipToDeviceSafeArea = true
gui.DisplayOrder = 10
gui.Parent = player:WaitForChild("PlayerGui")
```

| Zone | Contents | Rule |
|---|---|---|
| Top-left | health, stamina, status | never covers the crosshair |
| Top-center | objective, timer | one line, max 32 characters |
| Top-right | currency, party | muted until it changes |
| Bottom-left | movement / ability | thumb zone |
| Bottom-center | interaction prompt | disappears when not interactable |
| Bottom-right | weapon, ammo, primary action | thumb zone |

Keep the center 40% of the screen clear during combat. A HUD that covers the boss telegraph is a gameplay bug.

## 2. Health bar

```text
Frame:      240 × 18 px, bottom-left, 24 px margin
Background: #0B0F1A at 0.4 transparency
Fill:       #E23E57 (danger) → #F2F4F7 (lag) → #4ADE80 (heal)
Radius:     9 px (pill)
Lag bar:    white, 0.25 s delay, 0.18 s tween
Text:       12 px, "84 / 100", right-aligned, 4 px inset
```

- Show a **lagging white bar** after damage so the player feels the hit.
- Flash the frame for 0.08 s on damage, not the whole screen.
- Low health: pulse the fill between 0.85 and 1.0 alpha at 2 Hz; do not strobe.
- Heal: green sweep over 0.3 s, then settle.
- If health is segmented, show pips, not a second bar.

## 3. Ammo and cooldowns

| Element | Spec |
|---|---|
| Ammo | `24 / 90`, 20 px, bottom-right, 12 px from the weapon icon |
| Reload prompt | "R" or a reload icon, 16 px, appears when empty |
| Cooldown | radial fill + remaining seconds; no gray-only state |
| Ability slot | 56 × 56 px, 8 px gap, icon 32 px, keybind 11 px |
| Ready state | full color, 1 px accent stroke, no pulse |
| Cooling state | 60% desaturated, radial sweep, number |
| Disabled state | 30% alpha, lock icon, reason on hold |

- The radial fill starts at 12 o'clock and moves clockwise.
- Never animate a cooldown with a per-frame `TweenService:Create`; one tween or one `Heartbeat` update.
- Use the same icon family, stroke width, and corner radius across all slots.

## 4. Mobile controls

```text
Joystick:      140 px outer, 56 px inner, bottom-left, 32 px margin
Action button: 72 px, bottom-right, 24 px margin
Secondary:     56 px, 12 px gap, arc around the primary
Jump:          64 px, above the action cluster
Tap target:    48 px minimum, 8 px spacing
Thumb zone:    bottom 40% of the screen
```

- Do not put a critical button under the topbar, a notch, or the device safe area.
- Do not use hover as the only affordance.
- Keep the crosshair and the boss telegraph clear of the thumb zone.
- Let the player mirror the controls for left-handed play.
- Test with the phone held in both landscape and portrait if the game supports both.

## 5. Interaction prompt

```text
Anchor:      bottom-center, 96 px above the bottom safe area
Icon:        32 px, outlined
Verb:        16 px, one word ("Open", "Talk", "Climb")
Keybind:     12 px, muted, only on keyboard/gamepad
Background:  #0B0F1A at 0.72, 8 px radius, 12 × 8 px padding
Motion:      fade + 4 px rise, 0.12 s Quad Out
```

- Show the prompt only when the action is available.
- The verb must match the result. "Open" should not trigger a dialogue.
- On mobile, replace the keybind with a tappable button, not a tiny label.
- If two interactions overlap, prefer the one the camera is facing.

## 6. Damage numbers

| Property | Normal | Crit | Heal |
|---|---|---|---|
| Size | 24 px | 32 px | 22 px |
| Color | #F2F4F7 | #FFD166 | #4ADE80 |
| Outline | 1 px #0B0F1A | 2 px #0B0F1A | 1 px #0B0F1A |
| Rise | 36 px | 44 px | 28 px |
| Duration | 0.6 s | 0.75 s | 0.7 s |
| Scale | 1.2 → 1.0 | 1.4 → 1.0 | 1.1 → 1.0 |
| Motion | Quad Out | Back Out | Sine Out |

- Aggregate damage-over-time into one number per 0.25 s, not one per tick.
- Cap concurrent numbers at 12; pool them.
- Offset stacked numbers by ±8 px so they do not overlap.
- Do not spawn a number for a miss; play a miss cue instead.
- Damage type gets a shape or icon, not just a color.

## 7. Boss health bar

```text
Frame:      640 × 18 px, top-center, 48 px from top safe area
Name:       18 px, centered, 8 px above the bar
Phase pips: 3 × 6 px, centered below the bar
Lag bar:    white, 0.35 s delay
Break bar:  8 px, below health, amber
```

- The boss bar appears on aggro, not on spawn.
- Show phase pips; the player should know how many phases remain.
- On phase transition, flash the frame once and change the accent color.
- Do not cover the boss's telegraph with the bar; keep it at the top edge.
- On death, hold the empty bar for 0.6 s, then fade.

## 8. Quest tracker

```text
Width:       280 px maximum
Title:       14 px, muted, uppercase
Objective:   16 px, one line, 2 px line height
Progress:    12 px, right-aligned ("2 / 5")
Max entries: 3
```

- Show the next step, not the whole quest tree.
- Completed objectives get a check and 0.5 alpha; remove after 1.5 s.
- New objective: 0.2 s slide + fade, not a modal.
- If the player is far from the objective, show a directional marker at the screen edge.

## 9. Shop card

```text
Card:       240 × 320 px, 8 px radius
Image:      240 × 140 px, 8 px top radius
Title:      16 px, 2 lines max
Price:      20 px, accent, with currency icon 16 px
CTA:        44 px height, full width minus 16 px padding
Rarity:     4 px top strip + label, not color alone
```

- The CTA states the verb: "Buy", "Equip", "Owned", "Locked".
- Owned and locked cards are visually distinct without relying on gray.
- Show the exact price and the player's balance; do not make them do math.
- Hover/press states exist on every card.
- On mobile, the card scrolls vertically; do not put the CTA under the thumb.

## 10. Inventory grid

```text
Slot:       72 × 72 px
Gap:        8 px
Columns:    4 on phone, 6 on tablet, 8 on desktop
Icon:       48 px, centered
Count:      12 px, bottom-right
Selected:   2 px accent stroke + 1.04 scale
```

- Use `UIGridLayout` with `CellSize = UDim2.fromOffset(72, 72)`, `CellPadding = UDim2.fromOffset(8, 8)`.
- Pool slots; do not create one frame per item on every refresh.
- Empty slots are part of the grid; do not collapse them.
- Drag-and-drop needs a keyboard/gamepad alternative.
- Long-press shows details; tap selects; double-tap equips only if the game teaches it.

## 11. Settings row

```text
Row:        56 px height, full width
Label:      16 px, left
Control:    right-aligned, 48 × 28 px toggle or 160 px slider
Divider:    1 px, #2A3650 at 0.6
```

- Every setting has a default, a visible current value, and an apply/reset path.
- Toggles use position + color + icon, not color alone.
- Sliders show the value and support keyboard/gamepad increments.
- Destructive actions need a confirm step; everything else applies immediately.
- Group by player goal: Audio, Video, Controls, Accessibility, Account.

## 12. Loading screen

```text
Logo:       160 px, centered, 20% from top
Bar:        320 × 8 px, centered
Tip:        14 px, muted, one line
Skip:       appears after 3 s, 44 px target
```

- Preload critical assets with `ContentProvider:PreloadAsync`; show real progress, not a fake loop.
- Do not block on non-critical assets.
- If loading fails, show a retry and an error code, not an infinite spinner.
- The loading screen is part of the art direction; use the game's palette, not a default gray screen.

## 13. Empty, error, and offline states

| State | What to show | What to offer |
|---|---|---|
| Empty inventory | icon + "No items yet" | one action: "Go to shop" or "Play" |
| No friends online | muted avatar stack + "No one online" | "Invite" |
| Network error | error icon + short cause | "Retry" |
| Purchase failed | reason + price unchanged | "Try again" |
| Session expired | clear message | "Rejoin" |
| Maintenance | window + status | "Notify me" |

- Never show a blank panel. A blank panel reads as a bug.
- Error copy is short, human, and actionable. No stack traces.
- Keep the player's progress and selection when an error resolves.

## 14. Motion spec

| Action | Duration | Easing |
|---|---|---|
| Button press | 0.08–0.12 s | Quad Out |
| Hover | 0.10–0.15 s | Quad Out |
| Panel open | 0.20–0.30 s | Quint Out |
| Panel close | 0.15–0.20 s | Quad In |
| Tab switch | 0.15–0.22 s | Quad Out |
| Reward pop | 0.25–0.40 s | Back Out |
| Screen transition | 0.25–0.45 s | Quint InOut |
| Damage number | 0.6–0.75 s | Quad Out |

- Animate `Position`, `Size`, `Transparency`, and `UIScale`; avoid animating layout properties that reflow children.
- Stagger lists 0.03–0.06 s; stop after 8 items.
- Respect reduced motion: skip shake, flash, and large slides; keep opacity.
- Never animate a hit area away from the cursor.

## 15. UI QA

- [ ] Primary action is obvious in under one second.
- [ ] Every screen has a clear exit.
- [ ] All states exist: default, hover, pressed, selected, disabled, focus, loading, error.
- [ ] Gamepad focus is visible and never trapped.
- [ ] Tap targets ≥ 44 px, 48 px preferred.
- [ ] Safe areas respected on notched phones.
- [ ] Contrast passes 4.5:1 body / 3:1 large.
- [ ] Type scale is consistent; no rogue sizes.
- [ ] Spacing follows the 8 pt grid.
- [ ] Long/localized strings do not clip.
- [ ] Motion is short and respects reduced motion.
- [ ] HUD does not cover the gameplay focal point.
- [ ] No per-frame layout or allocation churn.
- [ ] Icons are readable at 150 px.
- [ ] The UI is usable with sound off and in grayscale.
