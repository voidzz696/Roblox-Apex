# Artifact Spec — [Artifact Name]

## Identity

| Field | Value |
|---|---|
| Type | set piece / lore relic / trophy / equippable relic / living artifact / display centerpiece |
| Tier | common / uncommon / rare / epic / legendary / mythic |
| Set | none / set name (piece __ of __) |
| Job (one sentence) | what it commemorates, unlocks, displays, or changes |
| Source | quest / boss / event / drop table / milestone / shop / achievement |
| Effect | display-only / passive / active / utility (one-line player-facing wording) |

## Visual identity

| Field | Value |
|---|---|
| Dominant shape feature | the sketchable silhouette |
| Shape language | sharp / rounded / heavy / hollow / broken / layered |
| Materials | dominant + secondary + craft story |
| Palette roles | base / secondary / reserved accent (hex or token) |
| Held / inventory size (studs) | next to a 5-stud avatar |
| Display size (studs) | pedestal scale; must not block routes or camera |
| Defining features (3–4) | shared by icon, 3D, and pedestal |
| Model budget | tris mobile / PC, materials, texture, LOD |
| Icon | 512 source, 128 / 64 / 48 display, padding, outline, parity check |

## Acquisition ceremony

| Beat | Duration (HEURISTIC) | Visual / audio / camera | Owner |
|---|---|---|---|
| Cue | 0.0–0.4 s | | |
| Reveal | 0.4–1.0 s | | |
| Name / rarity / set reveal | | | |
| Inspect / hero pose | 1.0–1.8 s | | |
| Claim / place | 0.1–0.3 s | | |
| Skip path | always available | clear prompt + input | |
| Co-op interruption rule | local / shared banner / none blocking | | |

Timing targets: ordinary rare reward 0.8–1.6 s total; hero or milestone artifact 1.8–3.0 s.

## Display and inspect

| Field | Value |
|---|---|
| Display location | hub / museum / collection shelf / profile |
| Pedestal | size, collision, prompt label, activation distance |
| Inspect view | world pedestal / `ViewportFrame`; camera, light rig, rotation, input path |
| Idle animation / stop rule | stops when hidden or closed |
| Shelf / slot budget | max visible animated pieces, pooled elements |

## Ownership, sets, and economy

| Field | Value |
|---|---|
| Unique or stackable | |
| Trade / gift rule | |
| Duplicate conversion | rule + amount + UI wording |
| Set bonus / completion reward | server-computed effect or display reward |
| Server grant record | artifact ID, instance ID, source ID, timestamp |
| Idempotency | request/reward ID; rejoin sees owned, never grants twice |
| Drop-table entry (if any) | weight, pity rule, quantity, disclosed odds match server config |
| Power boundary | earned / paid / cosmetic; policy check owner |

## Lore and copy

| Field | Value |
|---|---|
| Name + pronunciation | |
| Lore card (35–60 words) | |
| Source hint (if hidden) | |
| Tooltip effect line (≤ 120 chars) | |
| Set name / completion line | |

## Budget and feedback

| Channel | Owner | Budget / limit |
|---|---|---|
| Reveal VFX | | concurrent cap, pooled elements, reduced-motion path |
| Light | | max live lights; emissive-first fallback |
| Sound | | pooled one-shots; sound-off legibility |
| Camera | | shake/zoom limits; skippable |
| Collection UI | | updates one slot per grant, stops animations on close |

## QA

- [ ] Reads in pure black at gameplay distance and at 64 px.
- [ ] Rarity changes shape/material and is reinforced by frame + label + sound.
- [ ] Icon, 3D model, and pedestal share the defining features.
- [ ] Ceremony is timed, skippable, co-op-safe, reduced-motion safe, and sound-off legible.
- [ ] Server grant is idempotent; rejoin/duplicate/claim paths grant exactly once.
- [ ] Set progress shows `n/m` with a missing-piece hint; duplicate conversion is clear.
- [ ] Pedestal never blocks routes, camera, or combat telegraphs.
- [ ] Studio, device, and playtest checks: run / UNTESTED.
