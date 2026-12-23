# Accessibility, Input, and Localization Spec — [Game / Screen Name]

## Scope and supported matrix

| Field | Value |
|---|---|
| Device classes | phone / tablet / console / desktop / TV |
| Input modes | touch / gamepad / keyboard + mouse |
| Shipped locales | list with glyph and RTL status |
| Accessibility commitments | non-color cues, reduced motion, text scale, captions, remapping, sound-off play |
| Owner(s) | UI/UX design, UI engineering, accessibility review |

## Text budgets and localization

| Text role | English budget | Expansion allowance | Layout behavior | Longest string |
|---|---|---|---|---|
| Primary button / action | 12–16 chars | +40% (HEURISTIC) | wrap to 2 lines or grow; never ellipsize the verb | |
| Menu row / tracker | 40–70 chars | +40% | wrap to 2 lines | |
| Body / lore / card | 35–60 words | +40% | scroll or grow; no fixed-height clip | |
| Toast / error | 30–60 chars | +40% | auto height; specific reason copy | |
| Title / banner | 20–28 chars | +40% | separate display size; test longest locale | |
| Timer / price / counter | 4–12 chars | +25% | reserve width; no icon overlap | |

| Localization rule | Implementation |
|---|---|
| Key naming | stable `UI_<Area>_<Element>` style keys; English never used as key |
| Parameters | placeholders (`{0}` / named), never string concatenation of translated fragments |
| Server messages | server sends key + parameters or reason code; client localizes |
| Locale source | `LocalizationService.RobloxLocaleId` / `GetTranslatorForPlayerAsync` (cache translator on client) |
| Formatting | `Translator:FormatByKey`; explicit dates/times with time zone; localized numbers/units |
| Fonts | every shipped locale's glyphs present; test for tofu boxes |
| RTL | mirrored layout, mixed-direction numbers/Latin, icon direction, progress bars tested or explicitly out of scope |
| Measurement | `TextService:GetTextBoundsAsync` for bounds; `TextFits` checked in test build |
| Baked text | none in icons/thumbnails/tutorial art without localized variants |

## Accessibility behaviors

| Setting | Engine hook / pattern | Behavior | Persisted |
|---|---|---|---|
| Reduced motion | `GuiService.ReducedMotionEnabled` + in-game override | no screen shake, camera kick, full-screen slides/flashes, parallax, looping bounce; keep instant state feedback | |
| Preferred transparency | `GuiService.PreferredTransparency` | key prompts/outlines remain legible with opaque backgrounds | |
| Text size | `GuiService.PreferredTextSize` + scale option (100 / 125 / 150%) | reflow containers; no clipping at largest scale | |
| Color independence | shape + label + icon + text + sound | state/rarity/team/danger readable in grayscale | |
| Contrast | design tokens | body 4.5:1; large text and icons 3:1; scrim or outline over busy scenes | |
| Captions / subtitles | on-screen text channel | important dialogue, alerts, sound-only cues captioned; size/background options | |
| Sound-off play | visual twin per critical cue | damage direction, low health, objective updates, boss tells, timers visible | |
| Flash safety | motion/flash limits | <= 3 flashes/s; full-screen flash <= 2 frames; reduced-flash path | |
| Hold vs toggle | input settings | sprint, aim, crouch, block, interact-on-hold have toggle/remap alternative | |
| Sensitivity / dead zones | per-input settings | separate look sensitivity, invert Y, rumble toggle, touch control scale/opacity | |
| Remapping | controls table | core actions visible, conflict handling, reset to default, prompts update | |

Defaults must already be accessible: no required screen shake, flash, or color-only meaning.

## Input parity matrix

| Action | Touch | Gamepad | Keyboard + mouse | Device glyph shown | Remappable |
|---|---|---|---|---|---|
| Move / look | virtual stick / drag | sticks | WASD + mouse | yes | yes |
| Primary action | thumb-zone button | face button | click / key | yes | yes |
| Interact | on-screen prompt | context button | E / click | yes | yes |
| Back / close | corner button + edge gesture | B / Circle | Esc | yes | yes |
| Camera | drag + buttons | right stick | mouse | yes | yes |
| Menus | tap | d-pad / stick + confirm | arrows / Enter | yes | n/a |
| Text entry | on-screen keyboard | platform keyboard / gamepad entry | physical keyboard | yes | n/a |

| Input rule | Value / owner |
|---|---|
| Input detection | `UserInputService.PreferredInput` + `LastInputTypeChanged`; `GetConnectedGamepads` where attached-state matters |
| Action binding | `ContextActionService:BindAction` / `UnbindAction` per action ID; clean unbind on mode change |
| Thumb zones | primary controls reachable; center clear; no hover-only or drag-only critical actions |
| Tap targets | >= 44 px (48 px working target; 56 px for frequent combat actions HEURISTIC) |
| Multi-input actions | no two-finger/three-input requirement for basic actions; toggle or alternate binding |
| Gestures | optional accelerators only; every critical action has a visible button |

## Focus, modals, and text entry

| Concern | Rule |
|---|---|
| Focusable controls | `Selectable = true`; `SelectionOrder`; `NextSelectionUp/Down/Left/Right` wired for lists and wrap |
| Initial focus | safe control; Cancel/Close focused by default for destructive or expensive dialogs; never Buy pre-focused |
| Focus indicator | outline + scale/shape change, 3:1 contrast, visible over artwork; not color alone |
| Modal behavior | scrim blocks behind; covered controls `Interactable`/`Selectable` false; restore focus on close |
| No traps | every screen has reachable Back/Close; disabled/hidden controls not focusable |
| Async list rebuilds | focus kept on same item or sensible neighbor; pooled cells update targets |
| TextBox | `ShouldEmitReturnEvents` as needed; arrow-key events only if form uses them; `TextEditable = false` for read-only; visible label + focus ring |
| On-screen keyboard | focused field scrolled into view; submit/cancel reachable; no layout jump |

## Safe areas

| Check | Rule |
|---|---|
| ScreenGui insets | `ScreenGui.ScreenInsets` set deliberately (for example `Enum.ScreenInsets.CoreUISafeInsets` for gameplay UI) |
| Cutout region | `ClipToDeviceSafeArea` / `SafeAreaCompatibility` understood per screen |
| Dynamic insets | `GuiService.SafeZoneOffsetsChanged` / `GetSafeZoneOffsets` reflow without hard-coded pixels |
| Test set | 360×640, notched aspect, tablet, 1920×1080, 21:9, TV overscan |
| Topbar | no required Close/prompt under Roblox topbar or in-experience menu |

## Test matrix

| Case | Method | Pass condition | Proof tier | Status |
|---|---|---|---|---|
| Key coverage | static export of every UI string vs table | zero missing keys on shipped screens | Static | run / UNTESTED |
| Longest-string fit | pseudo-localization + longest locale at smallest width and 150% text | no clipped verbs, overflow, or overlap | Studio / device screenshots | run / UNTESTED |
| Glyph coverage | sample string per shipped locale in every font style | no tofu boxes | Studio / device screenshots | run / UNTESTED |
| RTL | RTL locale across menus, HUD, lists, numbers | layout mirrors, mixed direction readable | Studio / device screenshots | run / UNTESTED |
| Contrast / color independence | token math + grayscale/colorblind simulation | 4.5:1 body, 3:1 large/icons; state readable without hue | Static + screenshot | run / UNTESTED |
| Reduced motion / transparency / text size | toggle settings and replay shake/transition screens | no disorienting motion; reflow correct; legible | Studio / device | run / UNTESTED |
| Sound-off play | mute and play critical sequence | every critical cue has a visual twin | Studio / device | run / UNTESTED |
| Focus chain | traverse every screen gamepad-only and keyboard-only | focus visible, never trapped, restored after modals/async | Studio / device | run / UNTESTED |
| Touch targets | measure interactive controls | >= 44 px, no overlap, thumb reachable | Measurement / screenshot | run / UNTESTED |
| Text entry | phone + console on-screen keyboard | field visible, submit/cancel reachable, no jump | Device | run / UNTESTED |
| Safe areas | notched phone, tablet, TV, orientations | no critical control clipped or under topbar | Device | run / UNTESTED |

- [ ] Every string uses keys and placeholders; server sends codes/keys.
- [ ] Settings have live behavior and persisted state.
- [ ] Device and screenshot tests recorded / UNTESTED.
