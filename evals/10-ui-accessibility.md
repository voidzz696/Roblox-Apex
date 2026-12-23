# Case 10 — Accessible mobile HUD

**Focus:** UI/UX, mobile, accessibility, states, motion, performance.

## Prompt

```text
Use roblox-apex. Redesign the HUD and shop for a phone-first Roblox RPG. The
current HUD covers the center of the screen, the shop uses the default font,
tap targets are 28 px, and the only disabled state is a gray color. The game
needs controller support, a reduced-motion option, and long localized strings.
Give me the layout, tokens, states, and a verification plan. Do not just say
"use a clean modern UI."
```

## Must include

- A **mobile HUD zone map** with safe areas and the center kept clear.
- **Tap targets** ≥ 44 px, 48 px preferred, and thumb-zone placement.
- A **type scale** and an 8 pt spacing system.
- **Component states**: default, hover, pressed, selected, disabled, focus, loading, error.
- **Gamepad focus** with a visible ring and a back path.
- **Contrast** targets: 4.5:1 body, 3:1 large.
- **Reduced motion** behavior for shake, flash, and transitions.
- **Localization**: 30–40% extra width, no text in images.
- **Performance**: no per-frame layout, pooled list items, `CanvasGroup` fades.
- A **verification plan**: phone, controller, grayscale, sound off, longest string.
- Honest note about what needs a device test.

## Must avoid

- "Clean and modern" as the entire direction.
- Gray-only disabled states.
- Hover as the only affordance.
- A HUD that covers the crosshair or boss telegraph.
- Text baked into images.
- Claiming accessibility without a contrast or focus check.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| UI/2D | Hierarchy, type, spacing, and states are all specified |
| Readability | The primary action reads in under one second |
| Palette | Roles and contrast are measured, not asserted |
| Accessibility | Focus, reduced motion, text scale, and non-color cues exist |
| Performance | List virtualization and one-time layout are explicit |
| Specificity | Values are concrete and reproducible |
| Honesty | Names what was checked and what was not |

## Pass bar

Apex Score ≥ 85, no hard fails, and the redesign works with a controller, a small phone, and the longest localized string.
