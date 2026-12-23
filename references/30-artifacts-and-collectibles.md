# 30 — Artifacts, relics, and collectibles

An artifact is a reward the player remembers. It is not a bigger currency payout with a glow, and it is not a shelf of identical trophies. An artifact combines a distinct object identity, a moment of acquisition, a place in the world or collection, and a reason to care. If any one of those is missing, the player reads it as filler.

This reference covers artifact types, silhouette and rarity language, acquisition ceremony, pedestal/inspect presentation, collection UI, ownership and duplicate rules, icon/3D parity, and the tests that keep hero collectibles from becoming clutter.

## 1. The artifact contract

```text
Artifact:     name, type, tier, set (if any)
Job:          what it commemorates, unlocks, displays, or changes
Source:       quest / boss / event / drop table / milestone / shop
Silhouette:   one dominant shape read in black at distance and 64 px
Materials:    dominant + secondary + reserved accent
Scale:        held/inventory ___ studs; display ___ studs (5-stud avatar reference)
Ceremony:     reveal beats, duration, skip, co-op interruption rule
Display:      pedestal / inspect view / collection slot / prompt
Ownership:    unique or stackable; trade rule; duplicate conversion; grant idempotency
Parity:       icon = 3D = pedestal feature set
Budget:       tris, materials, texture, LOD, VFX/light cap
Test:         64 px, grayscale, sound off, reduced motion, phone, gamepad, rejoin
```

If the artifact's job cannot be written in one sentence without "it's cool," the design is not ready.

## 2. Types of artifacts

| Type | Purpose | Where it lives | Watch |
|---|---|---|---|
| **Set piece** | Part of a collectible set with a completion reward | Collection index + display shelf | Missing-piece discoverability; duplicate conversion |
| **Lore relic** | Carries world history or faction story, often interactable | Collection + inspect view | Lore must match mechanics and world; no text dumps |
| **Trophy** | Commemorates a mastery feat (boss, season, challenge) | Pedestal / profile / display | Must look earned; date/feat metadata |
| **Equippable relic** | Grants a simple passive/active or utility effect | Equip slot + collection | One-line effect clarity; server-computed bonuses |
| **Living artifact** | A companion-like relic that follows or reacts | Collection + world presence | Follow/overlap rules; visible caps; no Humanoid per prop |
| **Display centerpiece** | A large hub object that shows status or completion | Hub / guild hall / museum | Must not block routes, camera, or arena tells |

An artifact may be display-only only if it is honest about it. Never imply gameplay power in copy or UI when the artifact is purely decorative. Equippable relics still go through the authority and item rules in `11-combat-systems.md` and `22-items-icons-and-rarity.md`.

## 3. Identity, silhouette, and rarity

- **One dominant feature.** The player should be able to sketch the artifact from memory: a split ring, a crown of shards, a caged flame, a sealed eye, a heavy key with one missing tooth. "A chest with glowing runes" is not an artifact; it is default loot language.
- **Shape language ties to meaning.** Sharp = dangerous, rounded = protective, heavy = earned, hollow = mysterious, broken = loss. Pick one story and hold it across the 3D form, icon, pedestal base, and sound.
- **No generic glowing orb.** A glow can be the accent of an artifact, never its identity. Keep the accent on one feature (core, seam, symbol) and make the object read in pure black and grayscale first.
- **Rarity is structural.** Higher tiers change silhouette, material, and craft (carved, forged, gilded, crystal-grown, wrapped, patinated), not just frame color. Rarity is still shown through frame + label + sound + shape, never color alone. See the tier table in `22-items-icons-and-rarity.md`.
- **Scale carries status.** A tiny lucky charm and a 4-stud hero crown should not share a pedestal size. State held/inventory and display dimensions in studs against the 5-stud avatar.

## 4. Acquisition ceremony

The acquisition moment is the payoff for the grind. Write it as timed beats, not "play a cool effect."

| Beat | Target (HEURISTIC) | What happens | Owner |
|---|---|---|---|
| **Cue** | 0.0–0.4 s | Sound/light/telegraph that something rare is arriving; does not block gameplay yet | VFX/audio |
| **Reveal** | 0.4–1.0 s | Artifact presented at hero angle, name/rarity revealed; particle/light burst restrained | VFX/camera |
| **Inspect** | 1.0–1.8 s | One rotation or hero-pose hold; rarity + set + purpose visible; skippable at any point | UI/artifact |
| **Claim / place** | 0.1–0.3 s | Confirm/equip/send-to-collection; state becomes authoritative before or as feedback plays | Systems/UI |

- **Timing ranges:** ordinary rare reward 0.8–1.6 s total; hero or milestone artifact 1.8–3.0 s; always provide a clear skip prompt and never lock input without it. These are HEURISTIC starting points to tune in playtest.
- **Co-op rule:** default to a local/personal ceremony or a short shared banner so one player's reveal does not freeze teammates mid-fight. Never open a modal that blocks combat input for the whole party.
- **Rejoin safety:** grant and persist the artifact on the server first (idempotent record). If the player drops during the reveal, rejoining shows the artifact owned and either marks the reveal as seen or offers a replay from the collection — never grants it twice.
- **Duplicate handling:** duplicates convert through a declared server rule (shards, currency, tier upgrade). The reveal for a duplicate is shorter and clearly says the conversion amount; do not run a hero ceremony for a common duplicate.
- **Motion and sound:** keep full-screen flashes ≤ 2 frames, provide a reduced-motion path (no camera shake/full-screen slide), and show name/rarity/purpose in text so sound-off players get the reveal.

## 5. Display and inspect presentation

- **Pedestal scale:** display a hero artifact at 1.5–2.5× the held/inventory scale if the silhouette stays crisp (HEURISTIC). Keep materials and accent identical to the icon/held model.
- **Placement:** put display pedestals in hubs, museums, or collection rooms where players opt in. Keep them out of combat lanes and clear of the camera; a pedestal must never block a dodge lane or hide a telegraph. Give the pedestal a simple collision base and keep its top/particles non-colliding.
- **Lighting:** one dedicated pool or emissive rim makes the artifact the focal point; avoid adding a live `PointLight` per artifact on a shelf of 20. Bake emissive trims and use 1–2 showcase lights, especially on phones.
- **Inspect view:** use a world pedestal or a `ViewportFrame` with fixed framing, key+rim light, neutral backdrop, and a slow idle rotation. Provide tap/click or gamepad rotate/select controls; never make drag the only path. On touch, allow a simple auto-rotate. Pause the idle animation when the view is hidden.
- **Pedestal interact:** use `ProximityPrompt` with a short action verb ("Inspect", "Display") and short object label; set `MaxActivationDistance` and `RequiresLineOfSight` deliberately so players do not trigger it through walls or from across the room.
- **Collection shelf:** each slot shows the artifact, name/tier, and state. Undiscovered slots show a silhouette or hint, not an empty square; partial sets show `2/4` and highlight missing entries. Cap the shelf's concurrently animated objects and pool slots.

## 6. Collection UI and set flow

- **Index layout:** grid/list with filter by set, tier, type, and owned/missing; search if the catalog exceeds roughly 30 entries. Define token-driven sizes, rarity frame, selected/focused state, and gamepad order.
- **States per slot:** undiscovered (silhouette/hint), discovered (owned, unviewed), viewed, equipped (if equippable), duplicate-convertible, locked-by-event. Show "NEW" with a shape/label, not only a colored dot.
- **Detail panel:** name, type, tier, set, one-line effect (or "Display only"), lore card, source hint, and inspect/equip action. Keep lore cards to 35–60 words so they fit phone layouts and localization.
- **Set completion:** show the set reward and progress; the reward is granted server-side and idempotently when the final piece is added. Do not require manual turn-in unless that ceremony is designed and tested.
- **Performance:** never rebuild the whole grid on each artifact grant. Update the changed slot/row, preallocate cells or virtualize the visible window, and stop shelf animations when the screen closes.

## 7. Ownership, drops, and economy

- **Server grant first:** the server chooses the artifact, validates eligibility, creates a unique instance/record (`artifactId`, instance ID, timestamp, source), persists it, then tells the owning client to play the reveal. Client never chooses rarity or artifact ID.
- **Idempotent source:** quest completion, boss first-clear, event milestone, or `LootRoller` roll results carry a request/reward ID so retries and rejoins cannot double-grant. For trades/unique relics, keep one authoritative owner with an atomic transfer/session boundary.
- **Drop tables:** artifact entries are validated at startup (positive finite weights, known IDs, quantity bounds). Pity or guarantee counters are server-owned. If the game shows odds, the UI values must match the server table; never send seeds or hidden tables if knowing them lets clients predict/replay rewards. See `31-systems-and-data.md` and `patterns/LootRoller.luau`.
- **Duplicates and sets:** decide early whether duplicates are converted, used to upgrade tiers, or needed for a set (do not make duplicate drops feel like a bug). Whatever the rule, state it in the UI and show the conversion in the reveal.
- **Power boundary:** if equippable relics grant power, show the exact effect and the delta in the detail panel; bonuses are computed on the server. Keep paid vs earned boundaries explicit and check platform/monetization policy with `apex-platform-auditor` before any paid chance mechanic.

## 8. Icon, 3D, pedestal parity, and budgets

- **Icon:** 512×512 transparent source, displayed at 128/64 (48 minimum), 8–12% padding, consistent top-left light, 1–2 px outline, no baked rarity glow or background, readable at 64 px and in grayscale.
- **3D:** one material per mesh, budget guided by `18-platform-limits.md` (hero prop 800–2k tris mobile / 2k–5k PC target; hero inspect models can sit at the upper end with LODs). LOD drops micro detail, not the dominant feature. State collision and attachment points like any item.
- **Parity check:** list the artifact's 3–4 defining features and confirm each is present or deliberately simplified in the icon, 3D, and pedestal. A glowing feature that exists only in the icon is false advertising.
- **Ceremony budget:** pool particles/lights/sounds; cap simultaneous reveals; no `Instance.new` burst per inspect or per collection refresh. Test mobile with reduced effects.

## 9. Worked example — three artifacts and one set

A compact set for a tabletop diorama RPG. Each artifact fills the contract before any modeling starts.

| Field | **Ember Lantern** | **The Three-Tooth Key** | **Warden's Halo** |
|---|---|---|---|
| Type / tier / set | Lore relic · Rare · *Forgemaster's Three* | Equippable relic · Epic · *Forgemaster's Three* | Trophy · Legendary · *Forgemaster's Three* |
| Job | Reveals forge history; lights one hidden alcove in the hub | Passive: +8% coin gain from chests (server-computed) | Commemorates first Warden clear; placed on hub pedestal |
| Source | Daily quest "Forge lanterns" (repeatable) | Foundry chest drop with pity (`LootRoller`) | One-time first-clear reward, idempotent by boss ID |
| Dominant silhouette | Offset handle ring + three-segment cage with one cracked pane | Heavy key bow shaped like a three-toothed gear; one tooth shorter | Broken ring crown of five shards with a dark center gap |
| Shape story | Hollow = hidden knowledge; cracked pane = something escaped | Heavy = earned; missing tooth = unfinished forge | Broken = loss survived; gap = the missing sixth shard |
| Materials / palette | Blackened iron, amber emissive seam, soot base | Forged steel, brass bow, ember-orange gem accent | Patinated bronze, pale-gold shard edges, dark void center |
| Scale | Held 0.6 studs; display 1.2 studs | Held 1.1 studs; pedestal/inspect 1.8 studs | Not held; pedestal 3.0 studs (hero centerpiece) |
| Ceremony | 1.2 s ordinary rare: cue 0.25 s → reveal 0.4 s → inspect skippable at 0.9 s → claim | 1.8 s hero: cue 0.3 s → reveal 0.6 s (dust + gear click) → inspect skippable → claim | 2.6 s milestone: cue 0.4 s → reveal 0.8 s → hold/inspect skippable at 1.6 s → pedestal place |
| Display / inspect | Pedestal on hub shelf; inspect via `ProximityPrompt` + `ViewportFrame` | Collection detail + equip toggle; effect line is exact and visible | Hub centerpiece pedestal; does not block lane or camera |
| Ownership / duplicates | Unique record; duplicates convert to 25 forge shards | Unique uid; duplicates convert to 60 forge shards; bound (no trade) | Unique record; replay returns owned, never converts |
| Parity features | Offset ring, three cage bars, amber seam | Gear bow, short third tooth, orange gem | Five shards, uneven gap, void center |
| Budget | ≤ 1.2k tris mobile, 1 material, 256 px atlas | ≤ 1.8k tris mobile, 1 material, 256 px atlas | ≤ 3k tris desktop / 1.5k mobile with LOD, 1 material, 512 px texture |

Set flow rules for *Forgemaster's Three*:

- Collection screen shows `2/3` and a silhouette hint on the missing piece ("Dropped by the Foundry Warden").
- The set reward (cosmetic title + 150 shards) is granted by the server, once, when the third distinct artifact is persisted — not on manual turn-in and not from the client's collection UI.
- Duplicate conversion never counts toward set completion. `firstCompletion`/first-acquire checks are server-owned.
- Rejoin after a drop mid-reveal: owned state is persisted first; reveal is marked seen or replayable from detail; set reward is not granted twice.

Ceremony production notes:

- All three reveals share one pooled VFX rig and one pooled audio set; simultaneous reveals are queued or banner-only in co-op.
- Each reveal states name, tier, set, and purpose in text so sound-off and reduced-motion players lose no information.
- Full-screen flash ≤ 2 frames; camera push/shake disabled under reduced motion; skip prompt always visible after the first 0.3 s.

## 10. Failure patterns and fixes

| Symptom | Likely cause | Fix | Verify with |
|---|---|---|---|
| Artifacts feel like filler | No distinct silhouette; glow doing the identity work | Redesign one dominant feature; test in pure black and 64 px | Silhouette/grayscale sheet |
| Players cannot tell pieces apart | Same silhouette with color swaps | Change shape/material/craft per tier and per artifact | 64 px lineup in grayscale |
| Collection screen stutters | Full grid rebuild per grant; animations running while hidden | Update only changed slot; pool cells; pause shelf animation on close | Profile open/scroll/grant on phone |
| Duplicate feels like punishment | Duplicate conversion hidden until after the reveal | Show duplicate rule before the roll and conversion amount in the reveal | UX audit + reveal capture |
| Double-granted artifact | Reveal/claim tied to client signal or replayed event | Server grant with request/reward ID persisted before reveal; replay returns owned | Rejoin/double-click test |
| Icon looks better than the 3D model | Icon added glow/features missing from model | Parity feature list; simplify icon to match model or add the feature to the model | Side-by-side at 64 px and in inspect |
| Pedestal blocks fights | Centerpiece placed in lane or near telegraphs | Move to hub/alcove; base simple collision, top non-colliding | Lane walk + camera sweep |
| Phone drops during reveal | Per-reveal `PointLight`/emitter creation; unpooled particles | Pool rigs, cap concurrent reveals, use emissive + ≤ 2 lights | Peak reveal profile |

## 11. QA checklist

- [ ] Artifact has a one-sentence job, type, tier, source, and ownership rule.
- [ ] Dominant silhouette reads in pure black at gameplay distance and at 64 px.
- [ ] No generic glowing orb; rarity changes shape/material, with frame + label + sound cues.
- [ ] Ceremony is timed, skippable, co-op-safe, reduced-motion safe, and sound-off legible.
- [ ] Grant is server-authoritative and idempotent; rejoin/drop/duplicate paths grant exactly once.
- [ ] Pedestal/inspect view does not block routes, camera, combat, or frame budget.
- [ ] Undiscovered/owned/equipped/duplicate states exist; set progress and missing hints work.
- [ ] Icon, 3D, and pedestal share the same defining features.
- [ ] Collection grid updates incrementally and closes its animations/connections.
- [ ] All Studio, device, and playtest gaps are listed honestly as UNTESTED.

The best artifacts make players want to show them off and remind them of the moment they earned them. If the reveal can be skipped without losing anything and the collection slot could hold a colored square, the artifact is not done.
