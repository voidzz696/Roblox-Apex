# 25 — HUD and combat UI

The HUD is the only part of the game the player sees 100% of the time. It is also the part most often built last, from default frames and stock icons, by someone who has stopped looking at it. A combat HUD has one job: **answer the next question without leaving the fight**.

This reference covers HUD anatomy, hierarchy, combat widgets, damage numbers, health bars, cooldowns, status effects, minimap and markers, mobile thumb zones, scaling, world-space UI, performance, and the tests that catch a HUD that is technically present and practically invisible.

## 1. The HUD contract

```text
Camera:      first / third / top-down; what the HUD must not cover
Verb:        the action the player repeats most
Priority 1:  the one value that decides the next second
Priority 2:  the one value that decides the next 10 seconds
Priority 3:  the one value that decides the run
Layout:      corners, center, edges; what lives where and why
Sizes:       px at 1080p, px at phone, tap targets
States:      full / low / empty / cooling / blocked / dead
Motion:      hit, gain, warning; duration and easing
Input:       touch zones, gamepad focus, keyboard bindings
Read:        color + shape + number + sound, never color alone
Budget:      draw calls, text objects, updating widgets per frame
```

If the HUD shows twelve things and none of them is priority 1, the player is reading a dashboard instead of fighting.

## 2. Hierarchy: one primary, two secondary, the rest ambient

| Tier | Share of attention | Examples | Treatment |
|---|---|---|---|
| Primary | 60% | health, ammo, current objective | large, central or lower-center, always visible |
| Secondary | 30% | ability cooldowns, stamina, combo | medium, edges, glanceable |
| Ambient | 10% | currency, party, quest log | small, corners, low contrast |
| Transient | on event | damage numbers, pickups, warnings | short-lived, high contrast, then gone |

- **One primary per mode.** Combat: health and the current ability. Shop: money and the selected item. Map: the route.
- Do not give ambient currency the same contrast as health. If everything is bright, nothing is urgent.
- Transient elements must expire. A damage number that stays is a texture.

## 3. Layout: the screen has jobs

```text
┌──────────────────────────────────────────────┐
│ topbar / safe area                           │
│  [party]                          [settings] │
│                                              │
│                 [objective]                  │
│                                              │
│  [minimap]                        [quest]    │
│                                              │
│              [crosshair / reticle]           │
│                                              │
│  [health] [stamina]        [abilities] [item]│
│  [thumb zone]              [thumb zone]      │
└──────────────────────────────────────────────┘
```

- Keep the **center 40%** clear during combat. That is where the threat is.
- Put persistent status in the **lower third**, where the eye rests between actions.
- Put abilities on the **right thumb** for touch, and on the face buttons for gamepad.
- Put movement on the **left thumb**; never put a tap target under it.
- Corners are for ambient info. The top-left is the first place a player looks for state; the top-right is the second.
- Mirror the layout for left-handed mode if the game supports it.

### 3.1 Mobile thumb zones

| Zone | Reach | Use |
|---|---|---|
| Bottom-left arc | easy | movement stick, dodge |
| Bottom-right arc | easy | primary action, abilities |
| Lower-center | medium | health, stamina |
| Mid-screen | hard | nothing interactive |
| Top corners | hard | settings, currency, map |

- Tap targets: **44 px minimum, 48 px preferred, 56 px for combat**. Thumbs are not mice.
- Leave **12–16 px** between adjacent combat buttons; a mis-tap on a cooldown is a lost fight.
- Do not put a button within **24 px** of the device edge or the notch.
- Test one-handed and with the phone on a table.

### 3.2 Scaling

- Design at **1920×1080** and verify at **1280×720**, **2340×1080**, and **4:3 tablet**.
- Use `UIScale` on a root container for global scale; do not hand-tune every frame.
- Use `UIAspectRatioConstraint` for square icons and portraits.
- Use scale for layout anchors, offset for text size and tap targets. A button that shrinks to 28 px on a phone is broken.
- Clamp text with `TextTruncate` and test the longest localized string.
- `ScreenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets` for HUD; `DeviceSafeInsets` for full-bleed art. Detailed inset rules are in `references/14-ui-ux-systems.md`.

## 4. Health and resource bars

| Field | Rule |
|---|---|
| Shape | horizontal bar for health; vertical or ring for a secondary resource |
| Width | 240–360 px at 1080p for the primary bar |
| Height | 12–20 px; thicker reads as more important |
| Fill | instant loss, 0.15–0.25 s animated drain, white flash on hit |
| Ghost bar | a delayed lighter segment that catches up over 0.4–0.7 s |
| Numbers | current/max at the end or inside; never only a percentage |
| Low state | below 25%: pulse at 1–2 Hz, desaturate the world slightly, add a sound |
| Empty state | distinct from low; no pulse, a flat disabled look |
| Damage type | a thin colored strip or icon, not a full-bar recolor |

- A health bar that animates the loss but not the gain feels unresponsive; animate both, with different durations.
- The ghost bar is the cheapest way to make damage legible. It shows **what was just lost**, not just what remains.
- Do not put health in the top-left corner and the enemy's health in the bottom-right; the player cannot compare them.
- Boss health goes at the **top-center**, wide, with phase notches. A boss bar in a corner is a nap.

## 5. Cooldowns and abilities

| State | Visual | Interaction |
|---|---|---|
| Ready | full color, bright icon | tap/click |
| Hover / focus | 1.05 scale or a ring | highlight |
| Pressed | 0.95 scale, darker | immediate |
| Cooling | dark overlay + remaining seconds + sweep | disabled |
| Just used | 0.1 s flash then settle | feedback |
| Blocked | red edge + shake 2 px, 0.12 s | explain why |
| Charging | fill from bottom, tick at the threshold | hold/release |
| Empty resource | icon desaturated, cost in red | disabled |

- Show the **number** on a cooldown, not only a sweep. Sweeps are ambiguous at a glance.
- A radial sweep needs a real radial mask; if you do not have one, use a vertical wipe plus a number. Do not fake a radial with a rotating square. `patterns/CooldownButton.luau` is the vertical-wipe version.
- Put the keybind or gamepad glyph on the icon, not in a legend.
- Cooldown text updates at **10 Hz**, not every frame. The eye cannot read faster, and the text object is expensive to reflow.
- The ability bar is ordered by **frequency of use**, not by unlock order.

## 6. Damage numbers

Damage numbers are feedback, not a spreadsheet.

| Field | Rule |
|---|---|
| Spawn | at the hit point, offset 0.5–1 stud toward the camera |
| Motion | 0.35–0.55 s: rise 1.5–2.5 studs, drift 0.3–0.8 studs, decelerate |
| Scale | 1.0 → 1.15 on spawn → 1.0; crit 1.3 with a 0.1 s hold |
| Color | normal: white/neutral; crit: accent; healing: green; shield: blue |
| Count | pool 24–40; recycle the oldest |
| Stack | merge hits within 0.15 s into one number, or offset them |
| Occlusion | `AlwaysOnTop = true`; hide beyond 80–120 studs |
| Read | number first, then color; colorblind players still need the crit shape |

- Do not spawn a `BillboardGui` per hit. Pool them. `patterns/DamageNumbers.luau` does this.
- Do not use a 20 px font at 40 studs. Size in studs, not pixels, or the number is unreadable at range.
- Do not animate every number with its own `TweenService` instance; one update loop is cheaper and easier to cap.
- Crits need a **shape** cue as well as color: a larger number, an outline, or a star burst.

## 7. Status effects and warnings

- Status icons: 24–32 px, square, one icon per effect, remaining time as a thin ring or bar.
- Order by urgency (expiring first) or by type; never by internal id.
- Cap the visible row at **6–8**; collapse the rest into a "+N" chip.
- A debuff must be readable without color: an icon shape plus a border pattern.
- A lethal warning gets **screen-edge vignette + sound + a 0.5 s telegraph**, not a 12 px text line.
- Do not stack five pulsing red effects. One warning channel at a time.

## 8. Minimap, compass, and world markers

| Element | Rule |
|---|---|
| Minimap | 120–180 px, north-up or rotate-with-camera, never both |
| Player arrow | distinct from party and enemies; one accent color |
| Icons | 12–20 px, max 5 categories; shape-coded |
| Compass | a thin strip or a ring; show cardinal + objective |
| Marker | screen-space clamp at the edge with an arrow when off-screen |
| Distance | show meters/studs only when the player must judge it |
| Fog | unknown areas are dark, not empty; reveal on entry |

- A minimap that shows everything removes exploration. Reveal by proximity or by discovery.
- World markers must fade with distance and **never cover the crosshair**.
- Off-screen markers clamp to a margin, not to the exact edge; the notch eats the edge.
- Use one icon family. A minimap with five art styles is a collage.

## 9. World-space UI

- `BillboardGui` for nameplates, health bars, and damage numbers; set `MaxDistance`, `AlwaysOnTop`, and `StudsOffsetWorldSpace`.
- `SurfaceGui` for diegetic screens and signs; set `PixelsPerStud` to keep text crisp (typically 30–60).
- `Highlight` for objective outlines; one color, one thickness, `DepthMode` deliberate.
- Do not put a `BillboardGui` on every NPC in a crowd. Cap visible nameplates and fade the rest.
- Test nameplates against bright sky and dark caves. A white nameplate on a white sky is gone.
- Screen-space HUD must not fight world-space markers for the same information.

## 10. Performance

- Every visible `TextLabel` is a draw call. A HUD with 60 labels is a frame-time problem on a phone.
- Update only what changed. Bind a value, compare, set; do not re-set text every frame.
- Pool transient widgets (damage numbers, pickup toasts, hit markers).
- Avoid `UIGradient` and `CanvasGroup` on large full-screen surfaces on low-end devices; they add offscreen passes.
- Avoid `ClipsDescendants` on deep trees; it forces extra work.
- Batch cooldown text updates at 10 Hz and health at 20 Hz.
- Measure with the HUD at full state: low health, all cooldowns running, six status icons, damage numbers active.

## 11. Accessibility

- Contrast: 4.5:1 for body text, 3:1 for large text and icons, measured against the **busiest** background the HUD can sit on.
- Never encode state in color alone: add icon shape, text, or pattern.
- Support a **large text** setting; scale type without breaking the layout.
- Support **reduced motion**: fades instead of shakes, no pulsing above 2 Hz.
- Subtitles for combat callouts; visual cues for audio-only warnings.
- Gamepad focus ring: 2–3 px, high contrast, visible on every interactive element.
- Test with the screen at 50% brightness and in grayscale.

## 12. QA checklist

- [ ] One primary value per mode; hierarchy is visible in a 150 px screenshot.
- [ ] The center 40% stays clear during combat.
- [ ] Tap targets are ≥ 44 px, combat buttons ≥ 56 px, with 12–16 px gaps.
- [ ] HUD respects `CoreUISafeInsets`; full-bleed art respects `DeviceSafeInsets`.
- [ ] Layout survives 16:9, 20:9, and 4:3.
- [ ] Health has loss, gain, ghost, low, and empty states.
- [ ] Cooldowns show a number, not only a sweep, and update at 10 Hz.
- [ ] Damage numbers are pooled, merged, and capped.
- [ ] Status effects cap at 6–8 and are readable in grayscale.
- [ ] World markers clamp off-screen and never cover the crosshair.
- [ ] Gamepad focus is visible, ordered, and never trapped.
- [ ] HUD frame time is measured at full state on the lowest target phone.
- [ ] Critical cues have a visual channel, not audio or color alone.

A HUD is finished when a player who has never seen the game can point at the screen and say what matters in the next second. If they point at three things, it is not finished.
