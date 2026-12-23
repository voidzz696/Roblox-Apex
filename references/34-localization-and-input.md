# 34 — Localization, input parity, and accessibility

A Roblox game is played on phones, tablets, consoles, desktops, and TVs, by players reading in many languages, some with reduced motion sensitivity, low vision, color vision deficiency, or no sound at all. Treating those as afterthoughts produces the classic failure set: a button that clips in German, a shop that cannot be closed with a controller, a HUD that sits under a notch, a critical sound with no visual twin, and a font that renders half the alphabet as boxes.

This reference covers the localization pipeline, text budgets and glyph coverage, accessibility settings, the input matrix, focus order, touch and safe areas, text entry, and the QA matrix. It extends `14-ui-ux-systems.md` and `18-platform-limits.md`; read those first for tokens, layout, contrast, and safe-area basics.

## 1. Localization is a data pipeline, not a find-and-replace

Text lives in localization keys, not hard-coded English strings. The client asks the engine for the player's language and renders the localized value at the moment of display.

| Piece | Role | Rule |
|---|---|---|
| Key | Stable identifier such as `UI_Shop_BuyButton` | Never rename keys after release without a migration; never use English as the key |
| Source string | English (or chosen source language) text + context note | Written for translators: who speaks, when, screen, max length, placeholders |
| Parameters | Values substituted at runtime: `{0}`, `{1}` or named placeholders | Pass numbers/names as arguments, never concatenate translated fragments |
| `LocalizationTable` | Holds entries per locale (`SetEntry`, `SetContents`, etc.) | Managed through the official localization workflow; do not hand-edit generated tables in production |
| `LocalizationService` | Source/player locale (`RobloxLocaleId`, `GetTranslatorForPlayerAsync`) | Server stays locale-agnostic; the client renders keys for its own locale |
| `Translator` | Formats a key for a locale (`FormatByKey`, `Translate`) | Cache the translator per player on the client; handle missing-key fallback visibly in QA |

Rules:

- **Never build sentences by concatenating translated words.** `"You found " .. count .. " coins"` breaks grammar in many languages. Use one key with a placeholder: `"{count} coins found"` with proper plural handling where the platform/source format supports it.
- **Never translate identifiers.** Item IDs, quest IDs, remote names, and analytics names stay stable; only display strings are localized.
- **Server sends keys and parameters, client localizes.** A server broadcasting "Red team captured the point" sends `{ key = "UI_Capture_Red", team = "red" }` or an event code with parameters, not an English sentence. The client formats it through its translator.
- **Error codes are localized on the client.** The server returns `insufficient_funds`, `inventory_full`, `rate_limited`; the client maps codes to localized messages. Server logs keep the code, never the translated sentence.
- **Names of player-generated content:** display names and user text follow platform text-filtering rules; do not translate them. Keep player names out of concatenated sentence keys when grammar depends on them.
- **Right-to-left (RTL):** if you localize into Arabic, Hebrew, Persian, or Urdu, test mirrored layouts, mixed-direction text (numbers/English inside RTL), icon direction, progress bars, and list order. Do not assume left-to-right alignment everywhere; verify what the engine's text direction support does for your fonts and UI.
- **Locale detection:** use the player's locale (`LocalizationService.RobloxLocaleId` on the client, `player.LocaleId` as a hint if needed server-side for content availability), not a guess from device model. Allow a manual language override only if you can actually test it.

## 2. String budgets, fonts, and glyph coverage

Translation expands. A label that fits in English at 100 px is often 130–150 px in German or Polish, and short CJK strings can still need larger glyphs for legibility.

| Text role | English budget | Expansion allowance | Layout behavior |
|---|---|---|---|
| Primary button / HUD action | 12–16 chars | +40% (HEURISTIC) | Wrap to two lines or shrink one step; never clip or ellipsize the verb |
| Menu row / quest tracker line | 40–70 chars | +40% | Wrap to two lines; keep the key action visible |
| Body / lore card | 35–60 words | +40% | Vertical scroll or expandable card; never fixed-height clip |
| Toast / error | 30–60 chars | +40% | Auto-size height; error code copy stays specific |
| Title / banner | 20–28 chars | +40% | Separate display font size; test longest locale |
| Timer / price / counter | 4–12 chars | +25% | Reserve width for numbers; avoid overlap with icons |

- **Fonts must cover every shipped locale's glyphs.** Verify the chosen font family includes the accents, Cyrillic/CJK/other glyph sets you ship; test for tofu boxes (missing glyph rectangles). Font fallback is not a plan unless you have seen it render every locale.
- **Do not use `TextScaled` for body copy as a sizing strategy.** It hides overflow by shrinking text unpredictably; use it only where a single line must fit a fixed badge and you have tested the longest locale. Prefer wrapping, a larger panel, or a shorter string.
- **Measure, don't eyeball.** Use `TextService:GetTextBoundsAsync` (or `GetTextSize` for quick checks) with the actual font, size, and wrap width to find overflow, and check `TextFits` on `TextLabel`s in a test build. Static review cannot prove fit.
- **Avoid baked text.** Icons, thumbnails, banners, and tutorial images with baked English text do not localize. Use text layers or provide localized image variants where the text is integral.
- **Text expansion is not the only expansion:** translated prices, dates, time zones, units (metric/imperial), and number formatting may differ. Format dates/times explicitly and show time-zone labels for events.
- **Truncation rules:** `TextTruncate` may hide the key word; ellipsizing "Buy" or "Equip" is worse than wrapping. Keep the action verb intact; truncate secondary detail first.
- **Avoid idioms and wordplay in critical instructions.** "Hit the sack", "piece of cake", and pun-based tutorials do not survive translation. Keep error and safety messages literal.

## 3. Accessibility settings and behavior

Accessibility is not a menu checkbox; it is a set of runtime behaviors. Respect platform-provided preferences and provide in-game overrides where they matter.

| Setting | Engine hook / pattern | Behavior |
|---|---|---|
| **Reduced motion** | `GuiService.ReducedMotionEnabled` | Disable or shorten screen shake, camera kick, full-screen slides/flashes, parallax, bobbing, and looping UI bounce; keep opacity/instant state changes |
| **Transparency preference** | `GuiService.PreferredTransparency` | Reduce reliance on invisible/transparent controls; ensure key prompts, outlines, and labels remain legible when backgrounds are opaque |
| **Preferred text size** | `GuiService.PreferredTextSize` | Offer a text-scale setting (for example 100% / 125% / 150%) via `UIScale` and constraints; reflow containers instead of clipping; test at the largest scale |
| **Color independence** | Shape + label + icon + text + sound | Never encode rarity, teams, danger, ownership, or quest state in color alone; test grayscale and color-vision simulation |
| **Contrast** | Palette tokens | 4.5:1 body text, 3:1 large text and icons; check on busy backgrounds with a scrim or outline |
| **Subtitles / captions** | On-screen text channel | Caption important dialogue, alerts, and sound-only cues; keep captions clear of the HUD focal point and allow size/background options |
| **Sound-off play** | Visual twin for every critical audio cue | Damage direction, low health, objective updates, rare reveals, boss tells, and timers must be visible, not only audible |
| **Flash safety** | Motion/flash limits | No more than 3 flashes per second; keep full-screen flashes ≤ 2 frames; offer a reduced-flash path |
| **Hold vs toggle** | Input settings | Sprint, aim, crouch, block, and interact-on-hold must have a toggle or remap alternative where feasible |
| **Sensitivity / dead zones** | Per-input settings | Separate gamepad/touch look sensitivity, invert Y, vibration/rumble toggle, touch button scale/opacity |
| **Remapping** | In-game controls table | Expose core actions and show current bindings; handle conflicts and reset-to-default; reflect changes in prompts |
| **Captions for audio-only mechanics** | Event-to-text mapping | Directional sound cues get directional icons or captions, not just a mono tone |

Rules:

- **Defaults must already be accessible.** No screen shake, flash, or color-only meaning should be required for play; reduced motion is a refinement, not the fix for an unreadable default.
- **Changing a setting applies live** and persists if the player expects it; preview the effect (text size, sensitivity) where cheap.
- **Do not conflate settings.** Reduced motion does not mean "no UI animation at all"; it means no vestibular/disorienting motion. Subtitles are not "auto-enabled" for players who do not use them unless the platform/player asks.
- **Settings are local unless saved.** Camera/UI preferences can stay local; if you persist them in a profile, treat them like any other validated field.
- **Readability under pressure.** HUD text and prompts must remain legible while moving, at the smallest supported phone width, and with the largest text scale.

## 4. The input matrix

Every player-facing action must have a complete path on every supported input. A common bug is a mouse-only shop on console or a gamepad-only prompt on phones.

| Action | Touch | Gamepad | Keyboard + mouse | Notes |
|---|---|---|---|---|
| Move / look | Virtual thumbstick / touch drag or tap-to-move | Left/right sticks | WASD + mouse | Respect `PreferredInput`; show matching prompts |
| Primary action | Large action button in thumb zone | Face button (e.g. `ButtonA`/`ButtonX` via binding) | Mouse click / key | One binding per action id; rebindable |
| Interact / prompt | On-screen prompt near thumb reach | Context button glyph | E / click | The same interaction path must work on any input the device supports, and the prompt must show the glyph for the active device |
| Menus / back | Back button in top corner + edge gesture support | B/Circle back, bumper tabs | Esc / click | Focus must be visible on all inputs |
| Text entry | On-screen keyboard | Platform keyboard / gamepad text entry | Physical keyboard | Configure `TextBox` gamepad behavior (§6) |
| Camera | Touch drag + buttons | Right stick + sensitivity | Mouse | Detect last input type and swap glyphs |
| Emotes / shortcuts | Radial or button grid | D-pad / radial | Number keys | Remap or clear instructions |

Implementation rules:

- **Detect the active input, do not ask the player to pick a platform.** `UserInputService.PreferredInput` plus `UserInputService.LastInputTypeChanged` can drive prompt glyphs and focus visibility. Use `UserInputService.GetConnectedGamepads`/`GetGamepadConnected` where you need to know if a controller is attached.
- **Bind through an action layer.** `ContextActionService:BindAction` / `UnbindAction` (or a small input controller) keeps touch buttons, gamepad, and keyboard on one action ID, and makes rebinding and mode switching tractable. Unbind cleanly on mode change; never leave a stale binding swallowing input.
- **Prompts match the device.** Show the keyboard key, controller glyph, or touch button for the input that was actually used. A permanent "Press E" on a phone is a defect.
- **Touch is not "small mouse".** Fingers occlude the screen: keep primary controls in reachable thumb zones, keep the center clear, avoid hover-only info, avoid tiny drag handles, and never require pixel-precise clicks. Tap targets ≥ 44 px (48 px working target; 56 px for frequent combat actions is a reasonable HEURISTIC).
- **No hover-only or right-click-only actions.** Anything shown on hover must have a tap/select path (select once → show detail → confirm).
- **Gamepad glyphs are not all identical across platforms.** Use platform-appropriate glyphs where available and test on the actual console/TV if supported; never leave debug keyboard glyphs on console.
- **Do not require two inputs simultaneously for a basic action** (for example touch look plus hold button plus aim). Provide a toggle or alternate binding.
- **Gestures need buttons.** Swipe/double-tap shortcuts are optional accelerators; every critical action also has a visible button.

## 5. Focus, selection, and modal behavior

Gamepad, keyboard, and TV navigation are focus-driven. A visible, predictable focus chain is mandatory.

- **Mark focusable controls explicitly:** `Selectable = true` on interactive `GuiObject`s; set `SelectionOrder` to control traversal; wire `NextSelectionUp`, `NextSelectionDown`, `NextSelectionLeft`, and `NextSelectionRight` for spatial/looping navigation. For lists, connect first/last items or wrap explicitly.
- **Set initial focus** when a screen opens to the most useful safe control: the first item, the primary non-destructive action, or Back/Close for a destructive/expensive dialog. Never open a purchase confirmation with the "Buy" button pre-focused on a controller if accidental activation is plausible; focus Cancel or require a deliberate move.
- **Visible focus state:** every focused control shows a clear outline/scale/color + shape change (not color alone). The focus indicator must meet 3:1 contrast against the background and remain visible over artwork. Use `SelectionImageObject` or your own focus state driven by `SelectionGained`/`SelectionLost`.
- **Use `GuiService.SelectedObject` for global selection** where appropriate; when a modal closes, restore focus to the control that opened it, not the top of the screen.
- **No focus traps:** every screen has a reachable Back/Close; focus cannot land on invisible, disabled, or offscreen controls. Set `Selectable = false` on disabled/hidden controls and clear selection when hiding a container.
- **`GuiObject.Interactable` / `Active`** should reflect real interactivity; disabled buttons must not receive activation or focus. Keep a visible disabled style separate from the focus style.
- **Modals block what is behind them:** set a scrim/background that absorbs input or disable `Interactable`/`Selectable` on covered controls while open; restoring state on close. Never let gamepad focus wander to the HUD behind a shop.
- **Tab order matches visual order** on keyboard: top-left to bottom-right within a screen, logical groups, Back last or first per platform convention. Use `NextSelection*` explicitly when automatic spatial navigation would jump unpredictably.
- **Restore focus after async work:** after a purchase, equip, or refresh that rebuilds a list, keep focus on the same item or a sensible neighbor; losing focus to nowhere is a trap. Pooled list cells must update focus targets when recycled.
- **Focus is not the same as hover:** touch and mouse hover can preview, but selection/focus drives gamepad and keyboard activation.

## 6. Text entry, prompts, and IMEs

- **Configure `TextBox` for controllers:** `ShouldEmitReturnEvents` (submit on Return), `ShouldEmitTabEvents` / `ShouldEmitUpAndDownArrowEvents` only if your form actually uses them; `TextEditable = false` for read-only fields so they are skipped; ensure a visible focus ring and a clear label, not placeholder-only instructions.
- **On-screen keyboard:** expect it to cover part of the screen. Scroll the focused field into view, keep the submit/cancel button reachable, and handle the keyboard opening/closing without layout jumps.
- **Validate on the server** for any user-entered text that affects state (names, codes, search); enforce length, character set, and platform text filtering as appropriate. Never echo raw user text into UI without sanitizing/length bounds.
- **Prompts:** `ProximityPrompt` is great for world interaction, but its visibility and distance must match the interaction; set `MaxActivationDistance`, `RequiresLineOfSight`, `HoldDuration`, and `ActionText`/`ObjectText` deliberately (see `18-platform-limits.md` and `14-ui-ux-systems.md`). Prompts must show the current input's glyph and stay readable on phones.
- **Autocomplete/search:** if you add search, make it optional; never require typing on a controller to complete basic navigation.

## 7. Safe areas, notches, and layout

- **Use engine safe-area support:** set `ScreenGui.ScreenInsets` deliberately (`Enum.ScreenInsets.CoreUISafeInsets` for gameplay UI that must avoid topbar and system insets, `TopbarSafeInsets` for top-anchored HUD, `DeviceSafeInsets` when you need the full device cutout region) and understand `ClipToDeviceSafeArea` and `SafeAreaCompatibility`. See `18-platform-limits.md` for the enum table.
- **React to changes:** connect `GuiService.SafeZoneOffsetsChanged` (or read `GuiService:GetSafeZoneOffsets()`) and reflow controls when insets change (orientation, split-screen, TV overscan). Do not hard-code pixel offsets for one phone.
- **Keep critical actions out of insets and thumb-occluded corners.** Test 360×640, a notched phone aspect, tablet, 1920×1080, and 21:9 (consistent with `18-platform-limits.md`).
- **Topbar and menu:** leave room for Roblox's topbar and the in-experience menu; never place a required Close button under the top-left Roblox icon.
- **TV overscan:** keep text and prompts inside a safe margin on TV/console; test ten-foot legibility (larger text, stronger contrast, clear focus).

## 8. Localization and accessibility QA

| Test | Method | Pass condition | Proof tier |
|---|---|---|---|
| Key coverage | Static export of every `TextLabel`/button key vs localization table | No missing keys on any shipped screen | Static audit |
| Longest-string fit | Pseudo-localization (add accents/padding) + longest real locale strings at smallest phone width and largest text scale | No clipped verbs, no overflow, no overlap | Studio/device screenshots |
| Glyph coverage | Render every shipped locale's sample string in every font style | No tofu/missing glyphs | Studio/device screenshots |
| RTL | Render RTL locale across menus, HUD, lists, numbers | Layout mirrors correctly; mixed-direction text readable | Studio/device screenshots |
| Contrast | Token check + screenshots | 4.5:1 body / 3:1 large/icons | Static + screenshot audit |
| Color independence | Grayscale/colorblind simulation | State readable without hue | Screenshot audit |
| Reduced motion | Enable setting and replay shake/flash/reveal/transitions | No disorienting motion; feedback still clear | Studio/device |
| Preferred transparency/text size | Toggle platform settings | Key UI stays legible and reflows | Device test |
| Sound off | Mute audio, play critical beats | Every critical cue has a visual twin | Studio/device |
| Focus chain | Traverse every screen with gamepad only and keyboard only | Focus always visible, never trapped; modal restores focus | Studio/device |
| Touch targets | Measure smallest interactive controls | ≥ 44 px (48 target); no overlap; thumb reachable | Screenshot/measurement |
| Text entry | Open on-screen keyboard on phone/console | Field visible, submit/cancel reachable, no layout jump | Device test |
| Safe areas | Notched phone, tablet, landscape/portrait, TV | No critical control clipped or under topbar | Device test |
| Store/currency strings | Long prices, large numbers, localized currency formats | Fit and remain unambiguous | Screenshot audit |

Anything not actually run is UNTESTED. Static checks can prove key coverage and token contrast math; they cannot prove device layout, font glyph rendering, or focus behavior.

## 9. Anti-patterns

- Hard-coded English strings in `TextLabel.Text` or code; concatenating translated words for grammar.
- Translating server error messages and sending them to clients instead of reason codes.
- Baked text in icons, thumbnails, tutorial art, or store banners with no localized variant.
- Assuming +30% expansion is enough for every language and every font; clipping action verbs with ellipsis.
- Mouse-only hover info; controller users unable to reach or activate a button; no visible focus ring.
- Phone HUD under the notch/topbar/home indicator; tap targets under 44 px; drag-only rotation.
- Critical audio cues with no visual twin; color-only rarity/team/danger; full-screen flash storms with no reduced-motion path.
- `TextScaled = true` shrinking body copy into unreadable text; fixed-height panels that clip long locales.
- Modal screens without a close path, or focus lost behind the modal.
- Claiming console/TV/phone accessibility was verified without running on that device class.

## 10. Checklist

- [ ] Every player-facing string uses a localization key; no concatenated sentences; parameters are placeholders.
- [ ] Server sends keys/codes and parameters; the client formats localized text.
- [ ] String budgets include expansion allowance; longest strings tested at smallest width and largest text scale.
- [ ] Fonts cover every shipped locale's glyphs; RTL is either supported and tested or explicitly out of scope.
- [ ] Reduced motion, transparency, text scale, color independence, captions/visual audio cues, and hold/toggle settings exist and apply live.
- [ ] Every action has a complete touch, gamepad, and keyboard/mouse path with correct device glyphs.
- [ ] Focus is explicitly ordered, visible, never trapped, restored after modal/async updates, and safe on opening (Cancel focused for risky purchases).
- [ ] TextBox gamepad behavior and on-screen keyboard flow are configured and tested.
- [ ] Safe areas use engine insets and react to changes; critical controls stay clear of notches/topbar/thumb occlusion.
- [ ] QA matrix rows are marked with proof tiers; device-only rows not run are listed as UNTESTED.

If a player on the smallest phone in the longest locale with a controller in hand and reduced motion enabled cannot read, navigate, and complete the core loop, the UI is not finished.
