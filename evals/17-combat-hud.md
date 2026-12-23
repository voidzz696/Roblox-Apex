# Case 17 — Combat HUD that survives a phone and a firefight

**Focus:** HUD hierarchy, combat widgets, mobile thumb zones, safe areas, damage numbers, accessibility, performance.

## Prompt

```text
Use roblox-apex. Build the combat HUD for a third-person phone-first action game:
melee plus three abilities, health, stamina, a boss bar, damage numbers, status
effects, and a minimap. It has to be readable during a fight, work on a notched
phone in landscape, and support a gamepad on PC. The current HUD is a row of
default frames in every corner; nothing reads. Give me the layout, sizes, states,
cooldown behavior, damage-number rules, safe-area handling, focus chain, and the
frame-time budget. No color-only warnings, no 20 px tap targets, no per-hit
BillboardGui allocation.
```

## Must include

- A **HUD contract**: camera, verb, priority 1/2/3, safe area, budget.
- A **layout diagram** with the center 40% reserved.
- **Sizes** at 1080p and phone; combat tap targets ≥ 56 px with 12–16 px gaps.
- **Health** states: loss, gain, ghost, low, empty.
- **Cooldowns**: number + wipe, 10 Hz text updates.
- **Damage numbers**: pooled, capped, merged, crit shape cue.
- **Status effects**: cap 6–8, readable in grayscale.
- **Boss bar**: top-center, phase notches, does not cover telegraphs.
- **Minimap/markers**: icon categories, off-screen clamping.
- **Safe area** using `CoreUISafeInsets` / `DeviceSafeInsets`.
- **Gamepad focus**: `SelectionOrder` and `NextSelection*` chain.
- **Performance**: text object count, update rates, full-state measurement.
- Honest note about what needs a device or gamepad test.

## Must avoid

- Every corner filled with equal-contrast widgets.
- A HUD that covers the crosshair or the telegraph.
- Color-only low-health or status warnings.
- Cooldown sweeps with no number.
- Per-hit `BillboardGui` or `TextLabel` creation.
- Desktop-sized tap targets on mobile.
- A minimap that shows everything from the start.
- Claiming a phone or gamepad test that was not run.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | One primary value reads at 150 px; center stays clear |
| UI/2D | Sizes, states, safe areas, and focus chain are complete |
| Palette | Warning/reward/health separate in grayscale |
| Performance | Update rates and pools are concrete and budgeted |
| Specificity | Pixel sizes, gaps, Hz, and caps are numbers |
| Honesty | Separates design from unrun device/gamepad tests |

## Pass bar

Apex Score ≥ 85, no hard fails, and a player can identify the next action from a 150 px screenshot without reading a paragraph.
