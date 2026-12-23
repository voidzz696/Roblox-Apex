# Micro-map Brief — [Map Name]

## Frame

| Field | Value |
|---|---|
| Mode | diorama (giant-in-miniature) / micro props in a normal map / figurine or pet-scale world |
| Fantasy | one sentence: why the player should feel huge or small here |
| Camera | distance (studs), height, FOV, what the player sees most |
| Platform | phone-first / PC / console; performance ceiling |
| Players | solo / 2–4 co-op / 8–12 arena |
| Scale reference | 5-stud avatar, ~2 studs wide |
| Micro anchor | the giant pencil, lamp, book, or card that sells the scale |

## Grid and footprint

| Field | Value |
|---|---|
| Playable footprint (X × Z studs) | |
| Outer shell / tabletop lip | |
| Grid | trim ___ studs · props ___ · architecture ___ · background ___ |
| Smallest modeled detail | ___ studs (must read at gameplay distance) |
| Coordinate origin | center of play space; floor top at `y = 0` |
| Zones / streaming groups | |

## Beat chart

```text
Spawn (safe, readable) -> landmark/read -> route choice -> contest/objective
-> pressure or hazard -> reward/rest -> high ground or exit -> reset
```

| Beat | Player question | Affordance / landmark | Zone |
|---|---|---|---|
| 1 | Where am I? | | |
| 2 | Where do I go? | | |
| 3 | What do I contest? | | |
| 4 | What is dangerous? | | |
| 5 | What did I earn? | | |

## Metrics

| Metric | Value | Rule |
|---|---|---|
| Quiet lane width | | 4–6 studs |
| Combat lane width | | ≥ 8 studs |
| Cover height | | 2–4 studs |
| Jump gaps / rises | | 4–6 studs comfortable; ≤ 8 studs max |
| Landmark height | | taller than cover; reads from spawn |
| Termination / kill plane | | ≥ 20 studs below floor |
| Traversal time (beat to beat) | | |

## Assembly and collision

| Element | Construction | Size (X,Y,Z) | Position | Collision / query / touch | Proxy |
|---|---|---|---|---|---|
| Table / floor | | | | | |
| Boundary lip | | | | | |
| Spawn pads | | | | | |
| Objective / center | | | | | |
| Miniature buildings | | | | | |
| Cover | | | | | |
| Landmark props | | | | | |
| Interactables | | | | | |

Proxy rule: visible blockers use named collision proxies (`_Proxy` suffix or tag); decorative roofs, windows, foliage, and micro trim are anchored with `CanQuery = false`, `CanTouch = false`, `CanCollide = false`.

## Lighting and feedback

| Field | Value |
|---|---|
| Key light / direction / color | |
| Fill / bounce | |
| Emissive accents | |
| Live light budget (desktop / mobile) | |
| Transparent layers (desktop / mobile) | |
| Shadow casters | |
| FX / interaction cues | |

## Budget (target phone first)

| Resource | Budget | Notes |
|---|---|---|
| Collision / query parts | | |
| Unique meshes | | |
| Meshes per repeated prop | | |
| Material families | | 3–6 |
| Live lights | | |
| Transparent layers | | |
| Streaming | | `Atomic` / `Persistent` / `Nonatomic` per zone |

## QA

- [ ] One micro mode per zone; every lane and gap tested with a 5-stud avatar at default movement.
- [ ] Decorative micro parts are non-query, non-touch, non-colliding; proxies match visible blockers.
- [ ] Camera probes ignore micro decor and do not clip through landmarks.
- [ ] Silhouette clusters read in grayscale at gameplay distance and at 150 px.
- [ ] No modeled micro detail below 0.2 studs expected to read at gameplay distance.
- [ ] Lighting, transparency, and shadow budget hold on the lowest target device.
- [ ] Streaming cold-join and respawn checks: run / UNTESTED.
- [ ] Untested items listed in the handoff.
