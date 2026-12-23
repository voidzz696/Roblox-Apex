# 14 — UI/UX systems

UI is the layer between the player and the game. Bad UI is not "ugly"; it is **work the player has to do**. Good UI is invisible, fast, and accessible on every device.

This reference covers information architecture, HUD, menus, onboarding, input modes, accessibility, localization, performance, and the component system that keeps it consistent.

## 1. The UX contract

```text
Job:          what the screen helps the player do
Entry:        how the player arrives
Exit:         how they leave (back, close, confirm)
Hierarchy:    the one thing they must see first
Input:        touch / mouse / gamepad / keyboard
States:       default / hover / pressed / selected / disabled / focus / loading / error
Motion:       duration, easing, reduced-motion path
Accessibility: contrast, text scale, focus, sound-off
Performance:  what updates per frame
```

If the player has to read a paragraph to act, the screen has failed.

## 2. Information architecture

- One primary action per screen.
- Group by player goal, not by system.
- Put the most-used thing first.
- Never hide a critical action behind two taps.
- Use progressive disclosure: show the next step, not the whole system.
- Keep navigation shallow; three levels is usually too many.

### 2.1 Screen inventory

List every screen and its job:

| Screen | Job | Primary action | Exit |
|---|---|---|---|
| HUD | moment-to-moment play | move/fight | pause |
| Shop | spend currency | buy | back |
| Inventory | manage items | equip/use | back |
| Settings | change options | apply | back |
| Reward | celebrate | continue | auto |

## 3. HUD design

The HUD is a glance, not a dashboard.

- Show only what changes a decision: health, ammo, objective, cooldowns, currency.
- Group related information; keep the center clear.
- Icons + numbers, not sentences.
- Crosshair readable on light and dark; add a subtle outline.
- Damage direction indicators beat a red vignette.
- Health bars: current + lagging white bar so the player feels the hit.
- Cooldowns: radial fill + number, not a gray icon.
- Objective marker: off-screen arrow at the screen edge.
- Scale with `UIScale`; test on phone and TV.

### 3.1 HUD zones

```text
Top-left      player status (health, stamina, level)
Top-center    objective / timer
Top-right     currency / party
Bottom-left   movement / ability
Bottom-center crosshair / interaction prompt
Bottom-right  weapon / ammo / primary action
```

Keep critical actions in the thumb zone on mobile.

### 3.2 Safe area

`ScreenGui` gives you the platform safe area. Use it instead of guessing at a topbar height:

| Setting | Use |
|---|---|
| `ScreenInsets = CoreUISafeInsets` | Default for HUD and menus: inside the core UI safe area, below the topbar and core overlays |
| `ScreenInsets = DeviceSafeInsets` | Keep content out of the device notch and rounded corners |
| `ScreenInsets = TopbarSafeInsets` | Respect the topbar but use the rest of the screen |
| `ClipToDeviceSafeArea` | Clips descendants to the inset; useful for full-bleed art, dangerous for text |
| `IgnoreGuiInset` | Full-screen backgrounds only, never text or buttons |

- Test with the topbar visible and with it hidden.
- Never put a critical action under a notch, the topbar, or the home indicator.
- Add extra padding for thumbs; the safe area is a minimum, not a comfortable target.

## 4. Menus and navigation

- Visible focus for gamepad and keyboard.
- `SelectionOrder` and `NextSelection*` chains match visual order.
- Set `GuiService.SelectedObject` when a menu opens.
- `ButtonB` / `Escape` backs out; never trap focus.
- Remember the last selected item when returning.
- Disable the world input while a modal menu is open.
- Close on backdrop click only if it will not lose data.

## 5. Onboarding

Teach by doing, not by reading.

- First 10 seconds: the player acts.
- Introduce one mechanic at a time, in a safe space.
- Use the mechanic immediately, then combine.
- Prompt with an icon + one verb ("Jump"), not a paragraph.
- Let the player skip; let them replay the tutorial.
- No text wall, no modal at spawn, no 30-second cinematic.

## 6. Input modes

| Mode | Rules |
|---|---|
| Touch | tap targets ≥ 44 px (48 better), thumb zone, no hover dependence |
| Mouse/keyboard | hover states, tooltips, keybinds shown |
| Gamepad | focus ring, `ButtonA` confirm, `ButtonB` back, no cursor |
| Hybrid | detect last input and switch hints; never show all three at once |

- Show the current bind, not a static keyboard hint.
- Remap controls; provide presets.
- Do not put a critical button under the topbar or a notch.

## 7. Design tokens and components

Define once, reuse everywhere:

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
	},
}
```

- If a value appears twice, it is a token.
- Build a component factory (button, card, tab, input, bar, icon) and never restyle one-off.
- One component, all states. A button without a disabled state is unfinished.

For a working button component with hover, pressed, disabled, and focus states, see [`patterns/UIButton.luau`](../patterns/UIButton.luau).

## 8. Color and contrast

- Body text 4.5:1; large text 3:1; icons 3:1.
- Do not put text on a busy image without a scrim.
- Accent for the primary action; danger for destructive; success for confirmation.
- Never encode meaning in color alone.
- Test in grayscale and with colorblind simulation.

## 9. Motion

| Action | Duration | Easing |
|---|---|---|
| Button press | 0.08–0.12 s | Quad Out |
| Hover | 0.10–0.15 s | Quad Out |
| Panel open | 0.20–0.30 s | Quint Out |
| Panel close | 0.15–0.20 s | Quad In |
| Tab switch | 0.15–0.22 s | Quad Out |
| Reward pop | 0.25–0.40 s | Back Out |
| Screen transition | 0.25–0.45 s | Quint InOut |

- Animate transform and transparency, not layout properties.
- Stagger lists 0.03–0.06 s; stop after 8 items.
- Reduce motion: skip shake/flash, keep opacity.
- Never animate a hit area away from the cursor.

## 10. Accessibility

- Text scale via `UIScale` and `UITextSizeConstraint`.
- Reduced-motion toggle for shake, flash, and large transitions.
- No more than 3 flashes per second.
- Subtitles for voice; visual cues for important sounds.
- Remappable controls, shown contextually.
- Focus visible and never trapped.
- Test with sound off, low brightness, and a small phone.
- Support long and localized strings; never clip a label.

## 11. Localization

- No text baked into images; use `TextLabel` with localization keys.
- Leave 30–40% extra space for translated strings.
- Avoid idioms and wordplay in critical instructions.
- Right-to-left support if the audience needs it.
- Test the longest expected string, not English.

## 12. UI performance

- Do not rebuild layout every frame; set properties once.
- Avoid per-frame `TweenService:Create`; reuse tweens or animate with a single loop.
- `CanvasGroup` for panel fades is cheaper than tweening every child.
- Use `AutomaticSize` sparingly in long lists; it reflows.
- Pool list items; do not create hundreds of frames.
- Reduce `ImageLabel` texture size on mobile.
- Hide off-screen HUD elements rather than leaving them transparent.

## 13. Worked mobile shop layout

A 390 × 844 logical-pixel phone with an 8 pt spacing grid is a useful stress case. Treat these as layout budgets, not measured pixel output:

| Step | Arithmetic | Result |
|---|---|---|
| Safe content width | `390 - 2 × 16` side padding | `358 px` |
| 2-column card grid | `(358 - 8 gap) / 2` | `175 px` per card |
| 3-column card grid | `(358 - 2 × 8) / 3` | `114 px` per card |
| Card inner text width | `175 - 2 × 12` padding | `151 px` |
| Tap target floor | platform requirement | `44 px` minimum, `48 px` preferred |

Rules that follow from the math:

- A 2-column card grid leaves enough width for a 16 px title and a 44–48 px action button; 3-column grids are for glanceable icons with short labels or badges, not paragraphs.
- Reserve a fixed text block height for one or two lines and test the longest locale there. At 35% expansion a 20-character English label becomes 27 characters; do not rely on auto-shrink below 12 px to hide the problem. Shorten the copy or wrap deliberately.
- Keep the primary action button at least 44 px tall with 8–12 px padding; the visual card may be larger, but the interactive rect must meet the floor.
- Title bar, currency strip, and bottom action bar stay inside the safe area. On a notched device the top inset can be ~44–59 pt; bottom home indicator ~34 pt. Add that inset before laying out interactive rows.
- Grid math should be done once on open and on viewport change, not every frame. Use scale/constraint layout instead of writing dozens of absolute positions per frame.

Focus order for a shop opened from the HUD:

```text
Open -> focus first card (or the safe default action)
Tab / D-pad right -> next card -> next row -> currency/details -> Close
Purchase confirmation opens with focus on Cancel/Back, never on Buy
Confirm -> pending state on the Buy button, focus stays on the dialog
Success -> dialog closes, focus returns to the purchased card
Back / ButtonB / Escape -> closes one layer only, restores focus to the invoker
```

Never let focus escape a modal to the world HUD underneath. Disable world input while the modal is open, and re-enable it exactly once on close. A purchase confirmation that opens with **Buy** focused invites accidental spending on gamepad and touch.

## 14. State and failure patterns

Every data-driven screen needs all of these states designed before it ships:

| State | What the player sees | Rule |
|---|---|---|
| Loading | skeleton or spinner in the content area; nav remains usable | no blank screen, no frozen button |
| Empty | one sentence + one next action | never an empty grid with no explanation |
| Error | what failed, retry action, no lost selection | preserve the player's place when retrying |
| Disabled | visibly unavailable plus a reason when relevant | disabled is not "mystery gray"; add icon/label/tooltip |
| Pending | button shows working state; no double-submit | lock repeat press until resolve/reject |
| Success | result and next step; focus returns safely | announce via text/icon, not color alone |
| Selected | shape, outline, and label, not only tint | focus ring visible at all sizes |

| Failure | Why it breaks UX | Fix |
|---|---|---|
| Tap target under 44 px | Mis-taps and thumb fatigue on phones | Enlarge the interactive rect even if the icon stays small |
| Hover-only affordance | Touch and gamepad players never see it | Make the action visible by default; hover only enhances |
| Text clipped after translation | The player cannot read the decision | Test longest locale; wrap, reserve width, or shorten copy |
| Focus lost after async rebuild | Gamepad/keyboard user has to hunt again | Re-apply selection after refresh; remember invoking control |
| Focus trap or invisible ring | Player cannot leave a dialog | Explicit close path, visible ring, B/Escape backs out one layer |
| Safe area ignored | Topbar/notch covers buttons and currency | Use platform insets and test with topbar visible/hidden |
| Per-frame layout or tween creation | Frame drops and GC churn in menus | Compute layout once; reuse tweens; animate transform/transparency |
| Optimistic currency with no reconciliation | Player sees stale or duplicated balance | Show pending, reconcile from the authoritative result, keep a rollback path |
| Pre-selected expensive option or Buy-focused confirm | Accidental purchase and trust damage | Default to safe/cancel; never auto-focus spending |
| Color-only rarity/state | Colorblind players miss the distinction | Pair icon shape, text label, and pattern with color |
| Back closes two layers or exits to world during a purchase | Lost context and possible double action | One back action = one layer; block dismissal while pending or explain |
| Placeholder title or lorem copy shipped | Reads as unfinished and erodes trust | Replace with real localized keys and verify on device |

## 15. UI QA

- [ ] Primary action is obvious in under one second.
- [ ] Every screen has a clear exit.
- [ ] All states exist: default, hover, pressed, selected, disabled, focus, loading, error.
- [ ] Gamepad focus is visible and never trapped.
- [ ] Tap targets ≥ 44 px.
- [ ] Safe areas respected on notched phones.
- [ ] Contrast passes 4.5:1 body / 3:1 large.
- [ ] Type scale consistent; no rogue sizes.
- [ ] Spacing follows the 8 pt grid.
- [ ] Long/localized strings do not clip.
- [ ] Motion is short and respects reduced motion.
- [ ] HUD does not cover the gameplay focal point.
- [ ] No per-frame layout or allocation churn.
- [ ] Thumbnail and icons are honest and readable at 150 px.
