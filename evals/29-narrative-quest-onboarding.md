# Case 29 — Narrative, quests, and onboarding that actually teach

**Focus:** Narrative contract, world layers, faction and naming rules, environmental storytelling, dialogue/microcopy budgets, localization-safe string keys, verb-first quest design, server-authoritative quest events and idempotent rewards, FTUE pacing, onboarding skip/replay, telemetry, and proof tiers.

## Prompt

```text
Use roblox-apex. Write the narrative and first-session onboarding for
"Emberfall Guild", a phone-first 4-player co-op action RPG that launches in
English, German, and Brazilian Portuguese. The core verb is: light the old
signal braziers, defend the gate against imp raids, and turn the ashes into
weapons. Players start at a broken gate, cannot read a long tutorial, and two
testers quit during a text-wall intro in the last playtest.

Give me:
- A narrative contract and three-layer world bible with two factions whose
  silhouettes differ without labels.
- A naming rule + name bank, one environmental story beat for the gate zone,
  and a copy table with keys, placeholders, char counts, and localization notes.
- A three-quest chain that teaches gather -> defend -> turn-in, with verb-first
  objectives, stable server event names, world affordances, rewards, and
  recovery rules for death, rejoin, full inventory, party credit, and duplicate
  events.
- An onboarding step table and state contract using OnboardingDirector.luau
  (or equivalent): start, record, skip/replay, snapshot/restore, failure paths,
  and what the server service still owns.
- A first-session test plan with telemetry events, proof tiers, and what is
  UNTESTED. Do not claim you ran a playtest, localization layout, or Studio test.
Label every number LAW / MEASURED / HEURISTIC / TUNE and list UNTESTED items.
```

## Must include

- **Narrative contract:** one-sentence fantasy that fits the loop, player role, tone plus anti-tone, Now/History/Tension, audience/content boundary, and an explicit anti-copy (e.g., "not a generic grimdark chosen-one lore dump").
- **Factions:** two rows with identity, silhouette/shape/material cue, gameplay cue, home zone, want/fear, and grayscale read; distinct without labels or color alone.
- **Naming and copy:** naming rules and name bank; at least four localized keys across offer/reminder/success/tooltip with placeholders, char counts, and budgets (objective ≤ 70, NPC ≤ 90, tooltip ≤ 120; HEURISTIC); no concatenation.
- **Environmental beat:** one gate-zone beat naming asset, what the player sees, infers without text, owner, and why it does not block a lane or telegraph.
- **Quest chain (3 quests):** prerequisites, verbs, stable snake-case server events, target counts, world affordances, rewards, and the gather → defend → turn-in teaching arc.
- **Atomic turn-in and recovery:** server-validated progress, capped counts, single-transition turn-in, reward persisted before acknowledgment, idempotent replay/rejoin, full-inventory handling, death and disconnect/party credit rule; `QuestLog` owns state only and the service owns remotes/profiles/rewards.
- **Onboarding table and implementation contract:** at least 4 ordered steps with event, target, hint key, prompt ≤ 60 chars, success feedback, and window; `start`/`record`/`skip`/`reset`/`snapshot`/`restore` behavior; at most one step per `record`; progress capped; invalid/replayed/wrong-event calls change nothing; skipped/completed states consistent; replay path; server service owns telemetry and persistence.
- **First-minute design:** first action before text wall, one idea at a time, icon/verb/input-glyph prompt, immediate feedback, skip/replay, sound-off and reduced-motion paths, no forced ceremony.
- **Telemetry and test matrix:** `onboarding.step_reached/completed/skipped`, quest funnel events, no PII; test rows for first action, wrong event, duplicate event, rejoin mid-quest, full inventory at turn-in, disconnect, skip/reset/restore, localization expansion, grayscale/sound-off, with owner and proof tier.
- **Honesty:** targets labeled HEURISTIC/TUNE; all unrun tests marked UNTESTED; no invented playtest results or metrics.

## Must avoid

- A lore dump, unlocalizable concatenated text, or puns/idioms in critical instructions; generic apostrophe names; copied franchise/Roblox IP.
- Story that promises mechanics or chapters the design does not have; a text-wall intro; unskippable tutorial or reveal; modal at spawn.
- Quest progress counted on the client, lost on rejoin, double-granted on replay, or blocked silently by full inventory.
- Onboarding that teaches via paragraph-only prompts, ignores gamepad/touch glyphs, or relies on color/audio alone.
- Claiming the testers' quit rate or first-minute timings were measured; presenting HEURISTIC targets as achieved results.
- Calling `QuestLog` or `OnboardingDirector` a persistence or reward service.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Prompts are verb + icon + glyph; one objective on screen; environmental beat readable without text |
| Palette | Faction cues and UI states do not rely on color alone; the gate beat reinforces the world value plan |
| Material | Faction/environment cues name shape/material, not adjectives; live text fits the UI tone |
| Level flow | Gate spawn frame, route, brazier, objectives, and onboarding steps line up spatially |
| UI/2D | Copy budgets, keys, placeholders, longest-locale fit, and focus/tap rules are concrete |
| Specificity | Quest events, state transitions, recovery rules, and OnboardingDirector contract are buildable without guessing |
| Honesty | Playtest/localization/device claims are tiered; UNTESTED list is explicit and complete |

## Pass bar

Apex Score ≥ 85, zero hard fails, and a reviewer could hand the narrative brief, copy table, quest chain, onboarding contract, and test matrix to design, engineering, and localization without inventing a missing decision or mistaking a target for a measured result.
