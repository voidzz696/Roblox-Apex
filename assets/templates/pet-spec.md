# Pet Spec — [Pet Name]

## Identity

| Field | Value |
|---|---|
| Role | cosmetic / combat / utility / mount |
| Fantasy | one sentence |
| Family | creature / spirit / robot / elemental / object |
| Rarity | common / uncommon / rare / epic / legendary / mythic |
| Acquisition | egg / event / quest / shop / reward |
| Variant of | none / base pet name |

## Scale and silhouette

| Metric | Value |
|---|---|
| Height (studs) | |
| Width (studs) | |
| Head share of height | 40–50% |
| Reference | 5-stud avatar |
| One silhouette feature | |
| Reads at 20 studs | yes / no |
| Reads at 64 px | yes / no |
| Shape language | round / wedge / block |

## Rig

| Field | Value |
|---|---|
| Rig type | AnimationController / Humanoid / custom rigid |
| Parts | |
| Joints | |
| Anchored / welded | |
| Collision | off |
| CanQuery / CanTouch | off |
| PrimaryPart | |

## Follow behavior

| Field | Value |
|---|---|
| Archetype | orbiter / follower / shoulder / flyer / ground / swarm |
| Radius (studs) | 3.5–5 |
| Height (studs) | 1–2 |
| Smoothing | 1 - exp(-lerp × dt), lerp ___ |
| Catch-up distance | 20–30 studs |
| Update rate | 15–30 Hz / 60 Hz hero |
| Formation slots | |

## Animation

| Clip | Frames at 30 fps | Loop | Notes |
|---|---|---|---|
| Idle | | yes | bob, blink, tail |
| Move | | yes | hop / flap / walk |
| Rare / celebrate | | no | hatch, level-up |
| Equip / unequip | | no | scale in, sparkle |

## VFX

| Effect | Type | Count | Lifetime |
|---|---|---|---|
| Trail | | | |
| Aura | | | |
| Hatch | | | |

## Rarity language

| Channel | Value |
|---|---|
| Frame shape | |
| Color | |
| Label | |
| Sound | |
| Body change | silhouette / material / none |

## UI

| Element | Value |
|---|---|
| Grid cell | 96–128 px phone / 128–160 px PC |
| Preview | ViewportFrame, neutral camera |
| Badge | |
| States | owned / equipped / locked / new |

## Budget

| Metric | Mobile | PC |
|---|---|---|
| Triangles | 200–1,500 | 500–3,000 |
| Texture | 128–256 | 256–512 |
| Tracks | 1–2 | 2–3 |
| Visible cap | 6–10 | 12–20 |

## QA

- [ ] Reads at 64 px and 20 studs in grayscale.
- [ ] Head is 40–50% of height; one feature.
- [ ] Cosmetic pet uses AnimationController, not Humanoid.
- [ ] Parts anchored or welded; no physics.
- [ ] Formation slots assigned; no stacking.
- [ ] Follow is frame-rate independent and catches up.
- [ ] Loops are phase-offset across pets.
- [ ] One trail or aura, pooled.
- [ ] Rarity uses shape + color + label + sound.
- [ ] Visible cap enforced and measured on the lowest phone.

## Notes / iteration log

| Date | Change | Why |
|---|---|---|
| | | |
