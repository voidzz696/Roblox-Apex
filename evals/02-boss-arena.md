# Case 02 — Boss arena

**Focus:** Level design, telegraphs, sightlines, metrics, lighting.

## Prompt

```text
Use roblox-apex. Design a boss arena for a third-person action game with four
players. The boss is a 40-stud stone golem with three attacks: a ground slam,
a radial shockwave, and a targeted rock throw. The fight should last about
90 seconds. Give me the layout with coordinates, the beat chart, the
telegraph language, the lighting, and the traversal metrics.
```

## Must include

- **Dimensions and coordinates** in studs, with floor at `y = 0`.
- **Beat chart**: enter → learn → pressure → phase change → finish, with times.
- **Telegraph language** per attack: shape, color, duration, safe zone, and how it differs from the other two.
- **Sightlines**: where the boss is visible, where the camera can frame both boss and player, what occludes.
- **Cover** that punishes camping without trivializing the fight.
- **Traversal metrics**: arena size, run-back distance, gap widths, vertical layers.
- **Lighting**: key direction, contrast, how telegraphs stay brighter than the floor.
- **Four-player considerations**: spread, revives, no single safe corner, camera crowding.
- **Performance budget**: parts, lights, materials, streaming.
- A **map brief** section that can be filled into `assets/templates/map-brief.md`.

## Must avoid

- A flat circle with one pillar and "add fog."
- Telegraphs that are color-only or invisible from behind the boss.
- A safe corner that removes all pressure.
- A boss room with no phase-change staging.
- Invisible walls or an unreadable boundary.
- A 90-second fight with no rest beat.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Level flow | Every attack has a readable answer and a reason to move |
| Readability | Telegraphs read from every angle, in grayscale, over the floor |
| Lighting | Key/rim separate boss from background; telegraphs win the contrast hierarchy |
| Specificity | Coordinates, radii, and timings, not adjectives |
| Performance | Arena stays inside a mobile part/light budget |

## Pass bar

Apex Score ≥ 85, no hard fails, and the three attacks are distinguishable with sound off.
