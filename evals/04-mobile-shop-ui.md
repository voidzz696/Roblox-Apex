# Case 04 — Mobile shop UI

**Focus:** UI system, states, mobile, accessibility, motion.

## Prompt

```text
Use roblox-apex. Design the shop screen for a mobile-first Roblox tycoon.
It sells six upgrades, shows currency, and has a limited-time offer. Players
use touch and gamepad. Give me the layout, type scale, color roles, component
states, motion timings, and the Luau structure. It should not look like a
default Roblox GUI.
```

## Must include

- **Design tokens**: spacing, radius, type sizes, color roles with hex values.
- **Layout**: portrait and landscape behavior, safe areas, tap targets ≥ 44 px.
- **Six upgrade cards** with name, cost, effect, state, and a clear primary action.
- **All states** for buttons/cards: default, hover (where relevant), pressed, selected, disabled, focus, loading, purchased, insufficient funds.
- **Contrast ratios** for body text and labels.
- **Gamepad focus order**, default selection, and back behavior.
- **Motion table** with durations/easing and a reduced-motion path.
- **Luau structure**: tokens module, component factory, state binding, no per-frame layout churn.
- **Limited-time offer** that is honest and readable, not a fake countdown.
- **150 px / small-screen test** and long-string behavior.

## Must avoid

- Default `Enum.Font.SourceSans` everywhere with no scale.
- A grid of identical rounded rectangles with no hierarchy.
- Color-only states (e.g., red border = unaffordable) with no icon/label backup.
- Hover-only feedback on a touch-first game.
- A countdown that resets or lies.
- Animating layout properties every frame.
- Ignoring gamepad focus traps.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| UI/2D | Clear hierarchy, consistent tokens, every state designed |
| Readability | Price, effect, and action read at a glance on a small phone |
| Palette | Accent reserved for the primary action; limited offer distinct but not garish |
| Specificity | Hex, px, seconds, and focus order are explicit |
| Performance | No unnecessary per-frame work; textures sized for mobile |

## Pass bar

Apex Score ≥ 85, no hard fails, and a first-time player can identify the best-value upgrade and buy it in under 10 seconds.
