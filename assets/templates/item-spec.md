# Item Spec — [Item Name]

## Identity

| Field | Value |
|---|---|
| Category | weapon / tool / potion / food / key / egg / currency / cosmetic |
| Role | what it does |
| Verb | equip / consume / place / collect / open |
| Rarity | common / uncommon / rare / epic / legendary / mythic |
| Stack size | |
| Tradeable | yes / no |

## Icon

| Field | Value |
|---|---|
| Source size | 512×512 |
| Display size | 128 grid / 64 list / 48 minimum |
| Padding | 8–12% |
| Outline | 1–2 px at 128 |
| Light direction | top-left 45° |
| Background | none |
| Rarity glow | frame only, never baked |

## Shape

- Business end:
- Category direction:
- Negative space:
- Silhouette read at 64 px:
- Read in grayscale:
- Shape family:

## 3D model

| Field | Value |
|---|---|
| Size (studs) | |
| Reference | 5-stud avatar |
| Triangles | |
| Materials | one per mesh |
| Texture | |
| Grip / attachment | |
| Collision | Box / Hull / none |
| LOD | |

## Rarity language

| Channel | Value |
|---|---|
| Frame | |
| Color | |
| Label | |
| Sound | |
| Equip VFX | |

## UI

| Element | Value |
|---|---|
| Grid cell | 96–128 px phone / 128–160 px PC |
| Tooltip | name, category, rarity, one-line effect, stats |
| Compare | delta, not two blocks |
| States | default / hover / pressed / selected / disabled / locked / new / equipped |
| Focus | SelectionOrder + NextSelection chain |

## Export

| Field | Value |
|---|---|
| Format | PNG with alpha |
| Scales | 1x / 2x |
| Max file size | |
| Naming | `ICON_` / `SM_` / `TX_` |

## QA

- [ ] Reads at 64 px and in grayscale.
- [ ] Category is identifiable without the label.
- [ ] Business end visible and correctly oriented.
- [ ] One light direction across the category.
- [ ] No text or background in the icon.
- [ ] Rarity uses frame + color + label + sound.
- [ ] Legendary silhouette differs from common.
- [ ] Inventory has all states and a focus chain.
- [ ] 3D scale checked against the 5-stud avatar.
- [ ] Grip attachment is on the handle.
- [ ] Thumbnail reads at 150 px and matches the palette.

## Notes / iteration log

| Date | Change | Why |
|---|---|---|
| | | |
