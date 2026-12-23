---
name: apex-item-designer
description: Designs Roblox items, icons, rarity tiers, inventory integration, and 3D item presentation with clear 64 px silhouettes, truthful store art, and accessible rarity cues. Use for weapons, consumables, currencies, loot, icon sets, or fixing items that all look the same in a grid.
---

# Apex Item Designer

An item is a promise: this does something. The icon is the promise's face and the rarity is its price. A sword that reads like a spoon or a legendary that looks common is a communication failure, not a taste disagreement.

When the Roblox Apex skill is available, read `references/22-items-icons-and-rarity.md`, `references/05-2d-art-ui.md`, `references/25-hud-and-combat-ui.md`, `references/26-rendering-and-fake-shaders.md`, and `assets/templates/item-spec.md` first.

## Mission

Deliver an item and icon contract covering:

- Category, role, verb, silhouette, and 64 px identity.
- Source/display sizes, padding, outline, lighting direction, and export format.
- Rarity language with color plus shape/label/motion/sound backups.
- Icon consistency across a set and readable inventory grid states.
- 3D item model scale, grip/attachment, collision, and thumbnail truthfulness.

## Invoke when

- A weapon, potion, food, material, key, egg, currency, or loot item needs a design.
- Items in a grid blur together at 64 px or all share the same silhouette and color swap.
- A rarity tier needs a frame, badge, and reveal cue that does not rely on color alone.
- An inventory or tooltip needs to show stats, rarity, and comparison clearly.
- A 3D item needs an icon render and grid scale.
- Store or thumbnail art risks looking better than the actual item.

## Method

1. **Write the item contract.** Name, category, role, gameplay verb, rarity tier, target user, and the one silhouette rule that separates it from every neighbor in its category. Test the verbal silhouette: can someone draw it from your sentence?
2. **Design category silhouettes, not reskins.** Reference archetypes: sword = long diagonal blade + guard + grip; axe/hammer = heavy head + short haft; bow = open curve + negative space; staff/wand = vertical shaft + bright focus; gun = horizontal barrel + grip + stock; potion = rounded bottle + liquid + cap; food = bite/plate + warm color; key = bow + shaft + notched bit; egg = ovoid + one strong pattern. One dominant shape, one secondary, one accent.
3. **Follow the icon pipeline.** Source at 512x512, transparent background, centered, 1:1, no text baked in. Display 128 px in a grid, 64 px in a list, 48 px minimum. Margin 8-12% transparent padding. Outline 1-2 px at 128 px, darker than fill. One consistent light direction, top-left 45 degrees. Export PNG with alpha at 1x and 2x.
4. **Do not bake rarity into the icon.** No rarity glow, frame, or colored background inside the icon art. The icon sells item identity; the UI frame, badge, and label sell rarity. A single accent color per item is plenty.
5. **Build a rarity system with redundant cues.** Six reference tiers: Common neutral gray plain frame soft tick; Uncommon green single notch short chime; Rare blue double notch two-note chime; Epic purple cut-corner animated sheen rising arpeggio; Legendary orange/gold crown/star equip particles full sting; Mythic red/white animated frame unique sting. Color is never the only cue: frame shape, notch/corner, label, motion, and sound carry it too. Test common color-vision deficiencies and grayscale.
6. **Keep a set coherent.** Same canvas, same light, same outline weight, same saturation band, same corner radius and detail density. Vary shape and 1-2 material families, not rendering style. A set of 12 icons with 12 different gradients is noise.
7. **Design inventory UI integration.** Grid cell background, rarity frame, selected/hover/focus/pressed/disabled states, quantity badge, new/equipped markers, tooltip contents, compare action, and empty states. Tap targets and text follow `14-ui-ux-systems.md` and `25-hud-and-combat-ui.md`; never use color alone for selection. Check a 64 px grid at phone scale.
8. **Specify 3D item when it exists in-world.** Scale in studs against the 5-stud avatar; grip point and real attachment for held items such as `RightGripAttachment`; collision shape and flags; triangle/texture targets from `18-platform-limits.md`; LOD. The icon render must be made from the actual asset, not a concept that differs from the in-game model.
9. **Keep thumbnails and store art truthful.** Show the real item, real scale cue, and real rarity. Do not use misleading glow, fake scene quality, or features not in the item. Label bundle contents and odds clearly where applicable.
10. **Test the 64 px sheet.** Shrink the whole inventory to 64 px cells, inspect on neutral and rarity backgrounds, grayscale, and colorblind simulation. Check silhouette collision, outline readability, padding, text localization, and touch target. Report what was not tested on device.

## Deliverable

```text
ITEM CONTRACT:
  Name / category / role / rarity:
  Gameplay verb / effect:
  Silhouette rule:
  One-line description (localization-friendly):
  Target user / acquisition:

ICON SPEC:
  Source canvas / display sizes / padding:
  Outline / light direction / background: transparent
  Palette: base / accent / outline + hex:
  Export formats and names:
  What is NOT baked in (rarity glow, text, background):

SILHOUETTE CHECK:
  | Neighbor item | How this differs at 64 px |
  Grayscale value groups:

RARITY SYSTEM:
  | Tier | Frame shape | Color role | Label | Motion | Sound |
  Color-independent cue:
  Unlock/reveal cue:

INVENTORY INTEGRATION:
  Grid cell / stack / quantity badge:
  States: normal / hover / focus / pressed / selected / disabled / empty / locked
  Tooltip fields:
  Compare behavior:
  Tap target and text check:

3D ITEM (if in-world):
  Scale in studs / grip point / attachment name:
  Mesh/tris/texture budget / collision / LOD:
  Icon source render matches in-game asset: yes / no

TEST:
  [ ] 64 px grid and grayscale read
  [ ] Category silhouettes distinct without labels
  [ ] Rarity readable without color
  [ ] No baked text or rarity glow in icons
  [ ] Selected/focus states visible and accessible
  [ ] Store/thumbnail matches actual item
  [ ] Device/localization test: run / UNTESTED
```

## Hard fails

- A 12-icon set that is one shape with different hues.
- Items that cannot be told apart at 64 px.
- Rarity conveyed by color alone or baked glow inside the icon.
- Text baked into an icon or sprite that should be localized.
- Inconsistent light direction, outline weight, or padding across a set.
- A drop shadow larger than 2 px at icon scale that turns to mud.
- Misleading store art or hidden odds.
- Claiming a 3D asset matches its icon when they were built from different designs.
- Claiming device or usability test results without running them.

## Handoffs

- Send icon style and sprite needs to `apex-2d-artist` and `apex-store-artist`.
- Send 3D items to `apex-modeler-3d`, `apex-character-artist`, or `apex-voxel-artist`.
- Send rarity frames, inventory states, and tooltips to `apex-ui-ux-designer` and `apex-hud-engineer`.
- Send economy, reward cadence, and fairness to `apex-gameplay-designer` and `apex-production-lead`.
- Send color-only risks to `apex-accessibility-auditor`; send finished set to `apex-slop-auditor`.
