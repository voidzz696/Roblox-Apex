# 22 — Items, icons, and rarity

An item is a promise: "this does something." The icon is the promise's face, and the rarity is its price. A weapon that looks like a spoon, a potion that looks like a grenade, and a legendary that looks like a common are not art problems; they are communication failures.

This reference covers item identity, the icon pipeline, rarity language, category silhouettes, thumbnails, inventory UI, 3D item modeling, and the tests that catch an unreadable item before it ships.

## 1. The item contract

```text
Item:        name, category, role, rarity
Verb:        equip / consume / place / collect / open
Silhouette:  the one read at 64 px
Palette:     base, accent, rarity
Icon:        source size, display size, padding, outline
3D:          scale, grip/attachment, collision, LOD
UI:          grid cell, tooltip, states, comparison
Export:      format, 1x/2x, max size
Test:        64 px, grayscale, colorblind, inventory grid
```

If the player cannot tell a sword from a potion at 64 px, the icon is the bug, not the player.

## 2. Icon pipeline

| Stage | Rule |
|---|---|
| Source | 512×512, transparent, centered |
| Display | 128 px in a grid, 64 px in a list, 48 px minimum |
| Shape | 1:1; no text baked into the icon |
| Margin | 8–12% transparent padding |
| Outline | 1–2 px at 128 px, darker than the fill |
| Light | one consistent direction, top-left 45° |
| Background | none; the UI provides the surface |
| Export | PNG with alpha, 1x and 2x |

- Render the item at the **same camera angle** for every icon in a category. A sword from the side next to a sword from the front reads as two different games.
- The icon must survive **grayscale** first. If the silhouette disappears without color, the shape is weak.
- Do not bake a rarity glow into the icon art. The frame and the UI supply rarity; the icon supplies identity.
- Do not use a drop shadow larger than 2 px. It turns into mud at 64 px.
- Do not use a photographic background. An icon is a shape on transparency.

### 2.1 The 64 px test

Shrink the icon to 64×64 and look at it on a neutral surface:

- Can you name the category in one second?
- Is the business end (blade, nozzle, cap, key bit) visible?
- Does it collide with the rarity frame?
- Does it still read in grayscale?

If not, simplify the silhouette before adding detail.

## 3. Rarity language

Rarity is a system, not a color wheel.

| Tier | Frame | Color | Extra cue |
|---|---|---|---|
| Common | plain | neutral gray | none |
| Uncommon | single notch | green | thin inner line |
| Rare | double notch | blue | corner accent |
| Epic | cut corner | purple | animated sheen |
| Legendary | crown/star | orange/gold | particles on equip |
| Mythic | animated | red/white | unique sound |

- **Color + frame + label + sound.** Never color alone.
- Put the rarity color on the frame and badge, not on the item's body, unless the item's identity is the color.
- A legendary icon should not be a common icon with a glow. Change the silhouette or the material.
- Limit the palette: one color per tier, one accent per item. A rainbow border is not rarity; it is decoration.

## 4. Category silhouettes

| Category | Read | Shape rule |
|---|---|---|
| Sword | blade + guard + grip | long diagonal, clear tip |
| Axe/hammer | head + haft | heavy head, short haft |
| Bow | arc + string | open curve, negative space |
| Staff/wand | shaft + focus | vertical, bright tip |
| Gun | barrel + grip + stock | horizontal, muzzle visible |
| Potion | bottle + liquid + cap | rounded body, bright fill |
| Food | bite/plate | warm color, soft edge |
| Key | bow + shaft + bit | strong notches |
| Egg | ovoid + pattern | one pattern, no noise |
| Currency | coin/gem | stamped symbol, strong rim |
| Tool | handle + working end | one clear function |
| Cosmetic | wearable shape | reads on a body, not just alone |

Rules:

- A category shares a **silhouette family**, not a template. Every sword is not the same sword.
- The business end faces the same direction within a category (usually up-right or right).
- Negative space is part of the icon. A solid blob is unreadable at 64 px.
- Do not use the same shape for a key and a sword because both are long.

## 5. Thumbnails and store art

- 16:9 for store banners, 1:1 for cards, 9:16 for mobile store if required.
- One focal item, one supporting prop, one background value. Three layers, not a collage.
- Text is an overlay, not part of the render. Keep the focal point clear of the text safe area.
- Use the game's actual palette and lighting; a thumbnail that does not match the game is a bait-and-switch.
- Test the thumbnail at 150 px wide. If the item disappears, the composition is too wide.

## 6. Inventory UI integration

- Grid cell: 96–128 px on phone, 128–160 px on PC. Icon, quantity, rarity frame, equipped/selected state.
- Tooltip: name, category, rarity, one-line effect, stats. Do not put a paragraph in a tooltip.
- Comparison: show the delta, not two full stat blocks.
- States: default, hover, pressed, selected, disabled, locked, new, equipped, max stack.
- Search and filter by category and rarity; a 200-item inventory without filters is a scroll bar.
- Keyboard/gamepad focus must follow the visual grid; `SelectionOrder` and `NextSelection*` are part of the design.

## 7. 3D item modeling

- Scale against the **5-stud avatar**. A sword is 3–5 studs long; a potion is 0.6–1.2 studs tall.
- Grip: orient the `RightGripAttachment`/`LeftGripAttachment` so the hand wraps the handle, not the blade.
- Collision: `Box` or `Hull` for props; `PreciseConvexDecomposition` only where the player walks on it.
- One material per mesh; atlas the colors. See `references/18-platform-limits.md`.
- LOD: drop small details and the interior at distance; keep the silhouette.
- A first-person viewmodel needs its own scale and FOV test; a world model is not a viewmodel.

## 8. Icon production pipeline and handoff

1. **Write the item contract** before drawing: category, verb, rarity, palette roles, and the one silhouette feature that must survive at 64 px.
2. **Sketch 6–10 one-color thumbnails** at 64 px; keep the 2–3 where category and business end read instantly. Delete the rest.
3. **Build or block the 3D model** at avatar scale, choose the icon camera angle, and render at high resolution (for example 1024–2048 px before downsampling to the 512 px source) with one consistent light direction.
4. **Match the 3D and icon identity:** same defining features, same material read, same business-end direction; a player holding the 3D item must recognize the icon.
5. **Mask with 8–12% transparent margin**, center the focal mass, and ensure no detail touches the cell edge.
6. **Add a 1–2 px dark outline at 128 px display size** (not a 6 px outline at source) or a clean edge from the render; never a heavy sticker outline that eats the silhouette.
7. **Do not bake rarity glow, text, frames, or drop shadows larger than 2 px** into the icon. The UI supplies frame, label, rarity, and selection state.
8. **Export PNG with alpha** as 1× (source display size) and 2× if the UI scales; keep lossless masters outside the export folder.
9. **Shrink-test to 64 px and 48 px**, grayscale, on dark and light surfaces, and inside the real inventory cell with rarity frame.
10. **Check with the category lineup** next to 5–8 other items: does each one read as a different verb and category at a glance?
11. **Write the item spec** (`assets/templates/item-spec.md`) with source size, display sizes, palette hex, budget, icon-to-3D parity notes, and test evidence.
12. **Mark untested rows** (device display, actual store thumbnail, colorblind simulation) as UNTESTED rather than claiming them.

| Export | Rule | Common failure |
|---|---|---|
| Source | square, transparent, 512 px or higher lossless master | text/frame baked in |
| Grid icon | 128 px display (96–128 phone range) | too much detail at 64 px |
| List icon | 64 px | reads as a blob |
| Minimum | 48 px | unreadable category |
| Margin | 8–12% transparent padding | clipped edges in a frame |
| Light | one fixed direction across the category (top-left 45°) | mixed lighting looks like two games |
| Format | PNG alpha, sRGB | JPEG artifacts on transparency |

## 9. Worked item spec: "Cinder Charm"

> Example only; every number is a starting decision, not copied game data. Palette hexes match a warm ember accent against slate stone.

```text
Item:         Cinder Charm (artifact fragment / charm)
Category:     charm (accessory)
Verb:         equip / inspect
Rarity:       Rare
Silhouette:   teardrop ember crystal held in a three-prong iron claw, visible ring loop at top
Business end: glowing crystal faces up-right; iron ring at top-left
Icon camera:  three-quarter front, same as other charms; crystal centered
Palette:      iron #3A3F4B, dark iron #262B33, crystal base #C24A22,
              crystal hot #FFB070, accent glint #FFE2B8
Icon sizes:   source 512 px; grid 128 px; list 64 px; min 48 px; margin 10%
Outline:      1–2 px dark edge at 128 px display
Rarity cue:   blue rare frame with double notch + "Rare" label + two-note chime (not baked into icon)
Tooltip:      "+8% fire resistance for 2 minutes."  (34 chars, budget <=120; key item.cinder_charm.effect)
3D scale:     0.8 studs tall next to a 5-stud avatar; 0.35 studs wide
Attachment:   accessory welded to torso/back or held via attachment on the hand/handle ring
Materials:    2 families max: matte iron + emissive crystal (single mesh or 2 meshes)
Collision:    CanQuery off / CanTouch off as cosmetic; if pickup, ProximityPrompt on a proxy part
Texture:      single atlas <=256 px; crystal emissive via emission material, not a PointLight per item
LOD:          drop claw detail at distance; keep crystal + ring silhouette
UI:           inventory cell states: default, hover, pressed, selected, disabled, locked, new, equipped, max stack
Test:         64 px category read, grayscale, colorblind frame, light/dark surface, 150 px thumbnail
```

## 10. Rarity and colorblind test matrix

Rarity is a four-channel language. Color alone fails roughly 1 in 12 boys and is not a complete system for anyone at a glance.

| Channel | Where it lives | Common tiers (HEURISTIC) | Must be visible when... |
|---|---|---|---|
| Color | frame border, badge accent | common grey, uncommon green, rare blue, epic purple, legendary gold/orange | full color |
| Shape | frame corner notch/cut, badge outline | none, single notch, double notch, cut corner, crown/star | grayscale and tiny size |
| Text label | item nameplate or badge | "Common" … "Legendary" | every tooltip/detail view |
| Sound | equip/pickup/reveal chime | distinct interval per tier, short | audio on |
| Motion sheen | frame only, optional | subtle for epic/legendary | reduced motion turns it off |

**Colorblind checks:**

- Simulate deuteranopia and protanopia; rare (blue) vs. epic (purple) is the usual confusion pair. Shape and label must still separate them.
- Check on both dark and light UI surfaces; a 1 px colored border on dark loses contrast. Use 3:1 minimum for non-text UI graphics.
- Do not put rarity color on the item's body if the body color carries material identity; put it on frame and badge.
- Legendary must differ in silhouette/material from common, not just glow; test side-by-side at 64 px in grayscale.
- Sound cue alone is not enough; it supplements shape and label.

## 11. Category silhouette lab

| Category | Universal read | Keep | Avoid |
|---|---|---|---|
| Sword | long diagonal blade, short crossguard, grip | tapered tip, bright edge plane | blade same width as a stick; unreadable guard |
| Axe / hammer | heavy head on one side, haft | weight asymmetry, wedge/block head | blade-shaped head that reads as sword |
| Bow | open arc + thin string + grip | curved limbs, clear negative space | filled silhouette that reads as a croissant |
| Staff | vertical shaft + focus head | glowing/hooked focus at top | same width top-to-bottom |
| Gun | horizontal barrel, grip, trigger guard | clear muzzle direction | toy-block blob with no grip |
| Potion | rounded bottle, liquid fill, neck + cork | liquid contrast band, glass highlight | grenade shape or solid opaque lump |
| Food | recognizable bite/plate + warm tones | silhouette of item/plate rim | same blob as potion |
| Key | bow/ring + shaft + bit notches | strong notches, metal highlight | long stick that reads as sword |
| Egg | ovoid + pattern | one large pattern motif | speckle noise that vanishes at 64 px |
| Currency | coin/gem with symbol/rim | rim thickness, embossed mark | plain circle that reads as button |
| Tool | handle + working end | unmistakable working head (pick, shovel, wrench) | held weapon silhouette |
| Pet item / collar | loop + tag | ring shape distinct from potion | generic ring that reads as UI loader |
| Artifact/relic | unique silhouette + set motif | one non-repeating feature per set | glowing orb or recolored common item |

Rules:

- Within a category, keep the **direction** consistent (for example blades/business ends up-right) so the eye can compare items.
- Share a **silhouette family**, not a template: proportions, secondary feature, and material vary by tier/identity.
- Negative space is part of the icon. A 64 px icon with no gap reads as a blob.
- If two categories share a shape (key vs. sword, potion vs. grenade), change the defining feature until a 64 px grayscale test separates them.

## 12. Thumbnail and store-art truth check

- Use the game's real palette, lighting, and in-game assets; a thumbnail that looks like a different game is a misleading claim and a policy risk.
- One focal item/character, one supporting prop, one background value layer; three depth layers, not a collage.
- Compose for 16:9 store banners, 1:1 cards, and 9:16 crops if the storefront requires them. Keep the focal element inside a central safe area for every crop.
- Text is an overlay added after export, never baked into the render; leave negative space for the title and keep it clear of the focal point.
- At **150 px wide**, the focal item must still be recognizable; if not, remove background elements and enlarge the subject.
- Do not show items, pets, or powers the player cannot actually obtain; do not edit co-op player counts or results.
- Check the thumbnail against the actual build screenshot; if side-by-side comparison makes the game look poorer, the thumbnail is misleading.
- Keep a truth map: thumbnail element → in-game source asset / feature that exists. Any row with "not in game" blocks the asset.

## 13. Inventory UI states and focus chain

| State | Visual | Interaction |
|---|---|---|
| Default | cell + icon + rarity frame | select / open detail |
| Hover (mouse) | lighter surface/outline | preview; never the only way to act |
| Pressed / selected | depression or inset + highlight | opens detail or equips |
| Focused (gamepad/keypad) | high-contrast ring + shape change | activates on confirm; visible at 3:1 |
| Disabled / locked | muted icon + lock + reason label | inspect only |
| New | small badge/dot positioned outside art safe area | clears after viewed |
| Equipped | badge/text + distinct frame marker | shows slot/action to unequip |
| Loading | skeleton cell/shimmer, fixed size | input blocked or queued cleanly |
| Max stack | count text with "Max" cue | rejects add with feedback |
| Error / pending | reason near cell (e.g., "Inventory full") | retry action |

- Grid cell size: **96–128 px phone**, **128–160 px PC** (HEURISTIC). Icon at 64–128 px inside the cell; quantity at a legible text size.
- Set `SelectionOrder` / `NextSelection*` to match the visual grid; focus moves row-major and wraps predictably.
- Opening a detail panel or tooltip moves focus to its primary safe action; closing restores focus to the originating cell (important when the list recycles).
- Pool or page cells for 100+ items; rebuild only visible rows and keep focus on the same item uid after sort/filter changes.
- Tooltip shows name, category, rarity, a one-line effect (≤120 chars), and comparison delta; never a paragraph.
- Test at phone width, 1.5–2× localization expansion, keyboard/gamepad only, and with 100+ items.

## 14. Failure patterns and fixes

| Pattern | Symptom | Real cause | Fix | Test |
|---|---|---|---|---|
| Spoon sword | players misidentify weapons | silhouette lacks blade/guard tip | rebuild shape from category lab | 64 px name-the-category |
| Grenade potion | players flinch at a heal item | rounded body + dull lip = bomb | add cork, glass highlight, liquid band | 64 px + colorblind sim |
| Mixed camera angles | icons look from different games | per-item camera | lock one category camera angle | lineup contact sheet |
| Glow-only legendary | rarity unreadable in grayscale | same silhouette, only bloom | change silhouette/material and frame shape | grayscale side-by-side |
| Color-only rarity | colorblind players cannot tier | single channel | frame shape + label + sound | sim + muted |
| Baked text icon | unlocalizable UI / clipping | text drawn into PNG | remove text; use label key | pseudo-localization |
| Giant drop shadow | mud at 64 px | shadow eats margin | ≤2 px shadow or none | 64 px test |
| Detail over silhouette | icon turns to noise | too many shapes | simplify to one feature + business end | 150 px test |
| Wrong 3D scale | held item clips/giant | no avatar reference | 5-stud avatar overlay | in-hand screenshot |
| Grip on blade | character holds edge | attachment misoriented | place grip attachment on handle | equip pose test |
| Stale tooltip | numbers disagree with server | copy hard-coded | generate from config; localization key | diff against server table |
| Thumbnail bait | click through to disappointment | edited/different scene | truth map + real capture | side-by-side audit |

## 15. QA checklist

- [ ] The item reads at 64 px and in grayscale.
- [ ] The category is identifiable without the label.
- [ ] The business end is visible and faces the category direction.
- [ ] Icon source is 512 or higher, display is 128/64 with 48 px minimum, padding is 8–12%.
- [ ] One light direction across the category.
- [ ] No text, frame, rarity glow, or background baked into the icon.
- [ ] Rarity uses frame shape + color + label + sound; colorblind and grayscale checked or marked UNTESTED.
- [ ] The legendary silhouette/material differs from the common, not just the glow.
- [ ] Inventory cells have all states, focus chain, pooled/paged list, and 100+ item behavior.
- [ ] Tooltip is one line, localization-keyed, and matches server data.
- [ ] 3D scale is checked against the 5-stud avatar; grip attachment is on the handle.
- [ ] Icon and 3D model share defining features (parity check).
- [ ] Thumbnail reads at 150 px, matches the real build, and passes the truth map.
- [ ] 3D/icon consumption fits mesh, material, and texture budgets in `references/18-platform-limits.md`.

An item icon is not a picture of an item. It is the fastest possible answer to "what is this and why do I want it?"
