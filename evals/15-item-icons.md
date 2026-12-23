# Case 15 — Item icons and rarity without color-only cues

**Focus:** Item identity, 2D icon pipeline, rarity language, accessibility, inventory UI.

## Prompt

```text
Use roblox-apex. Design a 12-item starter set for a fantasy RPG: three swords,
two potions, two keys, two eggs, a coin, a shield, and a food item. They must
read at 64 px in an inventory grid, read in grayscale, and communicate common
vs legendary without relying on color alone. Give me the icon spec, category
silhouettes, rarity language, inventory states, and a 3D scale check. No text
inside the icons.
```

## Must include

- An **item contract** per category: role, verb, silhouette, rarity.
- **Icon specs**: 512 source, 128/64 display, 8–12% padding, 1–2 px outline, one light direction, no background, no text.
- **Category silhouettes** that differ (sword vs key vs egg vs potion).
- A **64 px and grayscale test** for every icon.
- **Rarity language** using frame shape + color + label + sound.
- A **legendary silhouette change**, not just a glow.
- **Inventory UI** states and a gamepad focus chain.
- **3D scale** against the 5-stud avatar and grip placement for weapons.
- A **thumbnail** composition rule that reads at 150 px.
- Honest note about what needs a real render or device test.

## Must avoid

- Twelve icons that are the same shape with different colors.
- A key that looks like a sword.
- Rarity encoded only as a colored border.
- Text baked into the icon.
- A legendary that is a common with a bigger glow.
- Inventory cells with no disabled/locked/equipped states.
- Claiming the icons were rendered or tested if they were not.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Every category reads at 64 px in grayscale |
| Palette | Rarity and item identity use separate channels |
| Modeling | 3D scale and grip are checked against the avatar |
| UI/2D | Grid, tooltip, states, and focus chain are complete |
| Specificity | Sizes, padding, outline, and light direction are numbers |
| Honesty | Separates icon spec from unrun render/device tests |

## Pass bar

Apex Score ≥ 85, no hard fails, and a colorblind player can still tell common from legendary using shape, label, and sound.
