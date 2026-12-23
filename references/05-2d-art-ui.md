# 05 — 2D art, icons, thumbnails, and UI

2D work is where "AI slop" is most visible, because the player sees it at full screen and at 150 px. A generic gradient, a default font, and a stack of rounded rectangles will undo a beautiful 3D scene.

This reference covers icon design, thumbnails, UI systems, Roblox UI objects, motion, accessibility, sprite animation, and export.

## 1. The 2D contract

```text
Use:        icon / thumbnail / HUD / menu / sprite / decal
Job:        what the player must understand in 0.5 s
Grid:       8 pt spacing, safe areas, target sizes
Type:       family, scale, weight, line height
Color:      roles, contrast ratios, banned combinations
States:     default / hover / pressed / selected / disabled / focus / loading
Motion:     duration, easing, stagger, reduced-motion path
Export:     1x/2x, format, max size, 150 px test
```

If it only works at full resolution, it is not finished.

## 2. Icon design

### 2.1 The grid

- Design on a **24×24** or **32×32** grid; export at 2× or 4×.
- Keep a **2 px** stroke at 24 px, **3 px** at 32 px.
- Use a consistent corner radius (2–4 px at 24).
- Leave 2 px of padding inside the bounds.
- Align to the pixel grid; no half-pixel strokes.

### 2.2 Metaphor

- One idea per icon. A sword + shield + flame is three ideas.
- Use the most recognizable silhouette, not the most realistic.
- Avoid text inside icons; if a label is needed, put it outside.
- Match the game's shape language: round for friendly, angular for dangerous, square for utility.

### 2.3 Consistency

- Same stroke weight, corner radius, perspective, and light direction across the set.
- Same level of detail. A detailed hero icon next to a flat utility icon looks broken.
- Same color roles: white/neutral for the base, accent for the active state.
- Test the set as a grid, not one at a time.

### 2.4 States

Every interactive icon needs:

- Default.
- Hover / highlight.
- Pressed.
- Selected / active.
- Disabled.
- Cooldown / loading (radial fill or desaturation).
- Error / unavailable (red accent + shape, not color alone).

## 3. Thumbnails and icons for discovery

The thumbnail is 80% of click-through. It is not a poster; it is a **billboard at 150 px**.

Rules:

- One focal object or character, large.
- High contrast between subject and background.
- Readable silhouette; no busy composition.
- Text: 3–5 words maximum, large, high contrast. No paragraphs.
- Show the fantasy, not the UI.
- Use the game's accent color so the thumbnail and the game feel like the same product.
- Test at 150 px, 300 px, and full size.
- Avoid fake gameplay, fake rewards, and misleading content. It is against Roblox policy and it destroys trust.

Formats:

- Game icon: 512×512 (square).
- Thumbnail: 1920×1080 or 1280×720 (16:9).
- Keep the subject inside the central 80% for safe cropping.

## 4. UI design system

### 4.1 Tokens, not one-offs

Define tokens once and reuse them:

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

If a value appears twice, it is a token. If it appears once, question it.

### 4.2 Spacing

- Use an **8 pt grid** (4 pt for tight UI).
- Padding inside a component: 8–16.
- Gap between components: 8–24.
- Screen edge margin: 16–24 on mobile, 32–48 on desktop.
- Do not eyeball spacing; use the scale.

### 4.3 Type

- One family, 3–5 sizes, 2–3 weights.
- Body text: 14–16 px at 1×; never below 12.
- Line height: 1.2–1.4× font size.
- Headings: 1.2–1.5× the body size, not 4×.
- Use `FontFace` for multi-weight families; `Font` enum for compatibility.
- Avoid all-caps for long text; use it for short labels with letter spacing.
- Test with long strings, localization, and large text settings.

### 4.4 Color roles

| Role | Use |
|---|---|
| Background | the canvas |
| Surface | cards, panels |
| Surface high | hover/selected |
| Text | primary content |
| Text muted | secondary content |
| Accent | primary action, focus |
| Danger | destructive/error |
| Success | confirmation |
| Warning | caution |

Never use the accent for everything. If every button is the accent, none is primary.

### 4.5 Contrast

- Body text: at least **4.5:1** against its background.
- Large text (18+ px bold or 24+ px): at least **3:1**.
- Icons: at least **3:1**.
- Do not put text on a busy image without a scrim or a solid panel.
- Test in grayscale and with a colorblind simulation.

### 4.6 States and focus

Every button, slot, tab, and list item needs:

- Default, hover, pressed, selected, disabled, loading, error.
- A visible **focus** state for gamepad and keyboard.
- A `SelectionOrder` and `NextSelection*` chain that matches visual order.
- A `GuiService.SelectedObject` default when a menu opens.
- A way to back out with `ButtonB` / `Escape`.

Gamepad users should never get stuck. If focus can leave the screen, the menu is broken.

## 5. Roblox UI objects

### 5.1 Layout

| Object | Use |
|---|---|
| `ScreenGui` | full-screen HUD/menu; set `ScreenInsets`, `DisplayOrder`, `ResetOnSpawn` |
| `Frame` | container/surface |
| `ScrollingFrame` | lists; set `AutomaticCanvasSize`, `CanvasSize`, `ScrollBarThickness` |
| `UIListLayout` | vertical/horizontal stacks; `Padding`, `FillDirection`, `SortOrder` |
| `UIGridLayout` | grids; `CellSize`, `CellPadding`, `FillDirectionMaxCells` |
| `UIPadding` | inner spacing; use `UDim` |
| `UIAspectRatioConstraint` | keep a card/icon ratio |
| `UISizeConstraint` | min/max size for responsive layouts |
| `UITextSizeConstraint` | clamp text on small screens |
| `UIScale` | global scale for accessibility |
| `CanvasGroup` | fade/group transparency for a whole panel |

### 5.2 Shape and depth

| Object | Use |
|---|---|
| `UICorner` | rounded corners; consistent radius |
| `UIStroke` | borders/outlines; `Thickness`, `ApplyStrokeMode`, `LineJoinMode` |
| `UIGradient` | subtle depth, progress, rarity; not rainbow decoration |
| `ImageLabel` / `ImageButton` | icons, art, thumbnails |
| `TextLabel` / `TextButton` | text and actions |
| `ViewportFrame` | 3D preview (character, weapon, reward) |
| `BillboardGui` | world-space labels/health bars |
| `SurfaceGui` | in-world screens/signs |

### 5.3 Responsive rules

- Use `Scale` for layout, `Offset` for fixed elements (borders, icons).
- Use `UIAspectRatioConstraint` for cards and icons.
- Use `UISizeConstraint` to prevent tiny/huge components.
- Test at 360×640, 768×1024, 1920×1080, and a 21:9 screen.
- Respect safe areas: `ScreenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets` for HUDs, `DeviceSafeInsets` for full-screen art.
- Keep tap targets ≥ 44×44 px (48 recommended).
- Put primary actions in the thumb zone on mobile; do not put a critical button under the topbar.

## 6. UI motion

Motion explains change. It is not decoration.

| Action | Duration | Easing |
|---|---|---|
| Button press | 0.08–0.12 s | Quad Out |
| Hover | 0.10–0.15 s | Quad Out |
| Panel open | 0.20–0.30 s | Quint Out |
| Panel close | 0.15–0.20 s | Quad In |
| Tab switch | 0.15–0.22 s | Quad Out |
| Reward pop | 0.25–0.40 s | Back Out |
| Damage number | 0.40–0.70 s | Quad Out + fade |
| Screen transition | 0.25–0.45 s | Quint InOut |

Rules:

- Animate **transform** (position, scale, rotation) and **transparency**, not layout properties, when possible.
- Stagger lists by 0.03–0.06 s; more than 8 items should not stagger.
- Use `CanvasGroup.GroupTransparency` for a whole panel fade.
- Respect reduced motion: skip shake/flash, keep opacity changes.
- Never animate a button's hit area away from the cursor.

```lua
local TweenService = game:GetService("TweenService")

local function pop(frame: GuiObject)
	frame.Size = UDim2.fromScale(0.9, 0.9)
	local tween = TweenService:Create(
		frame,
		TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.fromScale(1, 1) }
	)
	tween:Play()
end
```

## 7. HUD design

- The HUD is a **glance**, not a dashboard.
- Show only what changes a decision: health, ammo, objective, ability cooldowns, currency.
- Group related information; keep the center clear.
- Use icons + numbers; avoid full sentences.
- Keep the crosshair readable against light and dark backgrounds; add a subtle outline.
- Damage direction indicators > a red vignette.
- Health bars: show current and recent damage (a lagging white bar), so the player feels the hit.
- Cooldowns: radial fill + number, not just a gray icon.
- Objective marker: off-screen arrow at the screen edge, not a giant beam.
- Scale with `UIScale`; test on phone and TV.

## 8. Sprite animation

- Use a grid sprite sheet with equal cells.
- Set `ImageRectSize` to one cell; animate `ImageRectOffset`.
- `ResampleMode = Enum.ResamplerMode.Pixelated` for pixel art.
- Run at 8–12 fps for pixel art, 12–24 fps for hand-drawn, 30 fps for UI.
- Hold frames for weight; do not interpolate pixel art.
- Use `ImageLabel`/`ImageButton` for UI, `ParticleEmitter` flipbooks for world FX.
- Keep a consistent pivot; a sprite that jitters by 1 px looks broken.

```lua
local function playSprite(image: ImageLabel, sheet: { frames: number, columns: number, cell: Vector2, fps: number })
	local frame = 0
	local elapsed = 0
	local connection
	connection = game:GetService("RunService").RenderStepped:Connect(function(dt)
		elapsed += dt
		if elapsed < 1 / sheet.fps then
			return
		end
		elapsed = 0
		frame = (frame + 1) % sheet.frames
		local column = frame % sheet.columns
		local row = math.floor(frame / sheet.columns)
		image.ImageRectOffset = Vector2.new(column * sheet.cell.X, row * sheet.cell.Y)
		image.ImageRectSize = sheet.cell
	end)
	return connection
end
```

## 9. Accessibility

- Contrast: 4.5:1 body, 3:1 large text/icons.
- Do not encode meaning in color alone; pair with shape, icon, or text.
- Support text scaling (`UIScale`, `UITextSizeConstraint`).
- Support reduced motion (skip camera shake, flashes, large transitions).
- Avoid rapid flashing; no more than 3 flashes per second.
- Subtitles for voiced audio; captions for important sounds.
- Remappable controls; show the current bind, not a static keyboard hint.
- Gamepad focus is visible and never trapped.
- Test with sound off, at low brightness, and on a small phone.

## 10. Export and compression

- UI art: PNG with transparency, 1× and 2×.
- Thumbnails: PNG or high-quality JPG; keep under a few MB.
- Icons: 512×512 for the game icon; 256×256 for in-game if possible.
- Sprite sheets: power-of-two, no wasted space, 1–2 px padding.
- Use `SliceCenter`/`SliceScale` for 9-slice panels instead of multiple assets.
- Compress aggressively; UI textures are often the largest memory cost after environment textures.
- Keep a source file; do not edit a flattened PNG in production.

## 11. 2D/UI QA

- [ ] Reads at 150 px and at full screen.
- [ ] Type scale is consistent; no rogue sizes.
- [ ] Spacing follows the 8 pt grid.
- [ ] Contrast passes 4.5:1 for body text.
- [ ] Every interactive element has all states.
- [ ] Gamepad focus is visible and never trapped.
- [ ] Tap targets are ≥ 44 px.
- [ ] Safe areas respected on notched phones.
- [ ] Long/localized strings do not clip.
- [ ] Motion is short, purposeful, and respects reduced motion.
- [ ] The HUD does not cover the gameplay focal point.
- [ ] Icons share stroke, radius, and perspective.
- [ ] Thumbnail passes the 150 px test and has < 6 words.
- [ ] No fake UI, fake rewards, or misleading thumbnails.
