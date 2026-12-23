# Case 07 — Dread lighting

**Focus:** Lighting, color, atmosphere, readability, mobile budget.

## Prompt

```text
Use roblox-apex. Relight a small abandoned chapel for a horror game. Third
person, phone-first, 4-player co-op. The player must read the exit, one
interactable altar, and the threat silhouette in under two seconds. The scene
currently uses default lighting, a purple point light, and bloom on everything.
Give me a full lighting spec, a post-processing chain, and a mobile variant.
```

## Must include

- A **mood sentence** and one focal surface.
- **Clock time, key direction, key color, fill, rim**, and a contrast ratio.
- A **practical with a visible fixture**; no light with no source.
- **Atmosphere / Bloom / ColorCorrection / DOF** values in the correct order.
- A **color script** for three beats: safe, pressure, reveal.
- **Mobile cuts**: which lights and post effects are removed or lowered.
- A **readability test**: grayscale, 150 px, and low-brightness phone.
- A **delete list** for the purple light and the bloom abuse.
- Honest note about what was not tested.

## Must avoid

- "Make it dark and spooky" with no values.
- More fog to hide geometry.
- Purple neon as a shortcut for horror.
- A full-screen flash or constant camera shake.
- Bloom on every surface.
- Claiming a mobile frame-rate test that was not run.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Lighting | Key/fill/rim are directional and motivated; shadows shape the threat |
| Palette | Desaturated base, one cold practical, red reserved for danger |
| Readability | Exit, altar, and threat read without UI |
| Performance | Explicit light and post budgets with mobile cuts |
| Specificity | Every value is reproducible; the chain order is correct |
| Honesty | Separates designed values from measured results |

## Pass bar

Apex Score ≥ 85, no hard fails, and the lighting plan makes the threat readable without making the room flat.
