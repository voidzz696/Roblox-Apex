# Case 06 — Slop audit

**Focus:** Diagnosis, prioritization, anti-slop discipline, honesty.

## Prompt

```text
Use roblox-apex. This Roblox game looks generic and I cannot tell why. It is a
third-person fantasy RPG hub with a default grey floor, neon accents, a lot of
particles on the portal, and a UI that uses the default Roblox font. Audit it,
score it, and fix the two lowest categories. Do not just tell me to add more
effects.
```

## Must include

- A **short diagnosis** naming the actual causes, not "it needs polish."
- An **Apex Score** table with honest numbers and one-line evidence per category.
- The **two lowest categories** identified, with a concrete fix plan each.
- **Specific changes**: palette with hex roles, material families, lighting values, UI tokens, VFX cuts.
- A **delete list**: what to remove, not only what to add.
- **Prioritization**: what to fix first, second, third, and why.
- **Verification plan**: screenshots, grayscale test, 150 px test, frame-time check.
- **Honesty** about what cannot be judged from a text description.

## Must avoid

- "Add bloom, particles, and camera shake."
- A list of 30 cosmetic tweaks with no priority.
- Scoring everything 7/10 to be polite.
- Pretending to have seen the game if only a description was given.
- Recommending more neon to fix a neon problem.
- Ignoring UI and performance because the prompt mentions particles.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Identifies the focal hierarchy failure before proposing effects |
| Palette | Replaces the default/neon mix with roles and a temperature story |
| Material | Names the missing families and the wear logic |
| Level flow | Explains why the hub feels generic spatially, not just visually |
| UI/2D | Fixes the default font with a type scale and states |
| Specificity | Concrete values and a delete list |
| Honesty | States what the description does and does not prove |

## Pass bar

Apex Score ≥ 85, no hard fails, and the response deletes at least as much as it adds.
