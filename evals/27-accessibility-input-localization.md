# Case 27 — Global launch: localization, input parity, and accessibility

**Focus:** Localization pipeline and string budgets, glyph and RTL handling, runtime accessibility settings, full touch/gamepad/keyboard parity, focus/selection engineering, text entry, safe areas, QA evidence tiers.

## Prompt

```text
Use roblox-apex. Our Roblox action RPG is launching in English, German,
Brazilian Portuguese, Japanese, and Arabic, on phones, consoles, and PC. The
current UI has hard-coded English labels, a shop with a Buy button that clips
in German, mouse-hover-only item details, a gamepad focus ring nobody can
see, a health panel under the notch on tall phones, and a "Confirm purchase"
dialog that opens with Buy focused. Combat mostly works, but critical boss
tells are audio-only and the screen flashes white on every heavy hit.

Give us:
- The localization pipeline: keys, placeholders, server codes vs client
  text, locale detection, font/glyph coverage, RTL plan, and text measurement.
- String budgets per text role with expansion allowances, plus the longest-
  string and pseudo-localization test plan.
- The accessibility settings: reduced motion, transparency, text scale,
  color independence, captions/visual audio cues, flash limits, hold/toggle,
  remapping, and which engine hooks to use.
- The full input matrix for touch, gamepad, and keyboard/mouse, with glyphs,
  action binding, tap targets, and text entry on console.
- The focus/selection contract: ordering, initial focus, modal behavior,
  restore rules, no traps, pooled list updates.
- Safe-area handling and the QA test matrix with proof tiers.

Be concrete about what is static-checkable vs what needs Studio, devices, a
controller, or a real keyboard. Do not claim you ran any of them. Label every
number LAW / MEASURED / HEURISTIC / TUNE.
```

## Must include

- **Localization pipeline:** stable key naming, source strings with translator context (speaker/screen/length), placeholders for numbers/names (no sentence concatenation), server sends keys + parameters or reason codes and the client localizes, player names/user text handled per platform text filtering, identifiers never translated. Locale via `LocalizationService.RobloxLocaleId` / `GetTranslatorForPlayerAsync` with cached translator and `Translator:FormatByKey`; tables via `LocalizationTable`; missing-key fallback visible in QA.
- **Glyph, font, and RTL:** fonts verified to cover Latin accents, Japanese, Arabic glyph sets; tofu-box test; RTL test plan for Arabic covering mirrored layout, mixed-direction numbers/Latin, icons, progress bars, list order — or explicit, honest scope statement if RTL support is deferred with UI fallback (not clipping); dates/times/numbers/units formatted explicitly; no baked text in icons/tutorial art/store banners without localized variants.
- **String budgets:** table per role (button, menu row/tracker, body/lore, toast/error, title, timer/price/counter) with English budget, +40% / +25% expansion allowance (HEURISTIC), and layout behavior (wrap, grow, scroll, never ellipsize the verb); `TextService:GetTextBoundsAsync` for measurement and `TextFits` checked in a test build; no reliance on `TextScaled` to hide overflow; longest real locale strings tested at smallest phone width and 150% text scale.
- **Accessibility settings:** reduced motion via `GuiService.ReducedMotionEnabled` + in-game override disables screen shake, camera kick, full-screen slides/flashes, parallax, looping bounce while keeping instant feedback; `GuiService.PreferredTransparency`; `GuiService.PreferredTextSize` with 100/125/150% scale and reflow; color independence (shape+label+icon+text+sound; grayscale test); contrast 4.5:1 body / 3:1 large and icons; captions/visual twins for boss tells, alerts, dialogue; flash safety (<= 3 flashes/s, full-screen flash <= 2 frames, reduced-flash path); hold vs toggle for sprint/aim/block/interact; sensitivity/dead zones/rumble/touch scale settings; remappable core actions with conflict handling and prompt refresh. Settings apply live and persist where expected; defaults already accessible.
- **Input matrix:** complete action table with touch/gamepad/keyboard+mouse paths (move/look, primary, interact, menus/back, text entry, camera, shortcuts); `UserInputService.PreferredInput` and `LastInputTypeChanged` drive glyphs and focus visibility; `ContextActionService:BindAction`/`UnbindAction` per action ID with clean unbind on mode change; touch far from "small mouse" — thumb zones, center clear, no hover-only/right-click-only, no drag-only critical action, no two-input requirement for basics, gestures optional; tap targets >= 44 px (48 px working target, 56 px for frequent combat actions HEURISTIC); prompts show the active device's glyph, never permanent "Press E" on phones.
- **Focus/selection contract:** `Selectable = true`, `SelectionOrder`, `NextSelectionUp/Down/Left/Right` for lists/wrap; initial focus safe — purchase dialog opens on Cancel/Close, never Buy; visible focus indicator with shape/outline + 3:1 contrast over artwork; `GuiService.SelectedObject` where appropriate; modal scrim blocks behind and disables `Interactable`/`Selectable` on covered controls; restore focus to opener on close; disabled/hidden controls not focusable; async rebuilds keep focus on the same item or sensible neighbor; pooled cells update focus targets; no focus traps, every screen has reachable Back/Close.
- **Text entry and prompts:** `TextBox` gamepad props (`ShouldEmitReturnEvents`, arrow-key events only if used, `TextEditable = false` for read-only), visible label + focus ring; on-screen keyboard scrolls focused field into view and keeps submit/cancel reachable without layout jump; server validates user-entered text (length, charset, filtering); `ProximityPrompt` distance/LOS/hold settings deliberate and localized.
- **Safe areas:** `ScreenGui.ScreenInsets` deliberately set (e.g. `Enum.ScreenInsets.CoreUISafeInsets`), `ClipToDeviceSafeArea`/`SafeAreaCompatibility` understood, `GuiService.SafeZoneOffsetsChanged`/`GetSafeZoneOffsets` reflow without hard-coded pixels; critical controls clear of notches, home indicator, Roblox topbar, and thumb occlusion; TV overscan considered; test matrix includes 360×640, notched aspect, tablet, 1920×1080, 21:9, portrait/landscape.
- **QA test matrix and proof tiers:** rows for key coverage, longest-string fit, glyph coverage, RTL, contrast/color independence, reduced motion/transparency/text size, sound-off critical cues, focus chain gamepad-only and keyboard-only, touch target measurement, text entry, safe areas, store/currency long strings — with method, pass condition, proof tier (static vs Studio vs device/screenshot vs controller/keyboard hardware), and run/UNTESTED status. Static checks can prove key coverage and contrast math only.
- **Truth discipline:** every number tiered; device/controller/font-rendering/focus behavior marked UNTESTED unless actually run; at least one tuning knob per system (text scale steps, focus ring width, expansion allowance, tap target size).

## Must avoid

- Hard-coded English strings, concatenated translated fragments, translated server sentences, baked text in images, or identifiers translated.
- Assuming +30% expansion fits everything, ellipsizing action verbs, using `TextScaled` for body copy, or fixed-height panels that clip long locales.
- Mouse-hover-only info, controller-unreachable buttons, invisible focus, focus traps, Buy pre-focused in a purchase dialog, or tap targets under 44 px.
- Critical boss tells audio-only or color-only; flashing with no limit/reduced path; reduced-motion toggle that disables nothing.
- Hard-coded notch offsets, controls under the topbar, or claiming Arabic RTL / Japanese glyphs / console text entry / focus chains were tested when they were not.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Text budgets, glyph plan, and focus behavior make every shipped locale and input mode legible at a glance |
| Palette | n/a; color independence, contrast ratios, and scrim/outline rules explicit |
| Lighting | n/a; flash/flash-safety and reduced-motion behaviors defined |
| Material | Fonts, glyph coverage, and RTL handling are concrete and testable |
| Modeling | Input binding, focus chain, and safe-area layout are structurally sound |
| Animation | Motion settings describe exactly what is removed/kept with live behavior |
| VFX | n/a; visual twins for audio cues and flash limits are specific |
| Level flow | Every action path works across touch, gamepad, and keyboard without dead ends |
| UI/2D | String budgets, states, focus, dialogs, text entry, and safe areas are fully specified |
| Performance | Text measurement and reflow avoid per-frame allocation; no per-refresh UI rebuilds |
| Specificity | Keys, placeholders, hooks, sizes, and test rows are concrete enough to implement and audit |
| Honesty | Font/device/controller tests marked UNTESTED; static vs runtime proof clearly separated |

## Pass bar

Apex Score ≥ 85, zero hard fails, and a reviewer could hand the localization pipeline, accessibility settings, input matrix, focus contract, safe-area rules, and QA matrix to UI design and engineering without inventing missing behavior or mistaking an unrun device test for evidence.
