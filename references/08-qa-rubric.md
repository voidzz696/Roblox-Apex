# 08 — QA, scoring, and shipping

Taste is not a feeling you announce. It is a set of tests you run and a score you are willing to defend.

This reference gives you the Apex Score, the Slop Audit, the playtest protocol, and the gates that separate "prototype" from "shippable."

## 1. The Apex Score

Score each category 0–10. Use the descriptors, not your mood. The average is the Apex Score.

| Category | 0–3 | 4–6 | 7–8 | 9–10 |
|---|---|---|---|---|
| **Readability** | cannot tell what is happening | readable up close | readable at gameplay distance | readable in grayscale, at 150 px, in one second |
| **Palette** | random/default colors | a palette exists | 60/30/10 and temperature hold | color tells the story and survives colorblindness |
| **Lighting** | flat or blown out | one key light | key/fill/rim with contrast | shadow shapes the composition and the path |
| **Material** | default/random | a few families | consistent families, some wear | every surface tells what it is and what happened |
| **Modeling** | primitives/no scale | recognizable props | clean silhouette and budget | efficient, beautiful, correct collision at every distance |
| **Animation** | floaty/static | readable poses | weight, anticipation, overlap | combat feels physical; loops are invisible |
| **VFX** | one burst/no timing | layered but noisy | clear arc and color language | readable, restrained, and satisfying at 20 copies |
| **Level flow** | maze/dead space | a path exists | beat chart, sightlines, affordances | players never get lost and always have a decision |
| **UI/2D** | default font/default layout | consistent basics | type scale, states, contrast | invisible, fast, accessible on every device |
| **Performance** | unplayable | dips in combat | stable on target | headroom with effects active, no leaks |

**Bands:**

- **< 70** — prototype. Do not present as finished.
- **70–84** — solid. Fix the lowest two categories, then ship.
- **85–91** — professional. This is the bar for a serious Roblox game.
- **92+** — portfolio. Rare. Award only with evidence.

Do not round up. A 6 with good intentions is still a 6.

### Hard fails

Any one of these is a fail regardless of the average:

- A default or random palette presented as art direction.
- An effect with no arc, timing, or gameplay read.
- A map with no beat chart or sightline plan.
- An animation with no contact frame or recovery.
- A model with no scale reference.
- A UI with no states or no contrast check.
- A performance claim without a measurement or stated assumption.
- A misleading thumbnail or fake gameplay.
- Gore or content that breaks Roblox audience rules.
- A color-only meaning, missing focus path, or tap target under 44 px.
- A combat hit decided by the client, or damage applied without server validation.
- A critical gameplay cue conveyed only by audio or color.
- A production plan with no cut list or playable milestone.
- A diagnosis with no reproduction step or measurement plan.
- A pet system with no visible cap, or a `Humanoid` and physics per cosmetic pet.
- A voxel asset built from thousands of individual parts instead of a merged or meshed budget.
- A HUD that covers the crosshair or telegraph, or a combat HUD with no primary value.
- A 2D animation with no identifiable contact frame or spacing plan.
- A custom shader promised where the engine exposes no shader stage.
- A camera whose collision or lock-on moves the player's aim, or a cutscene that leaves input locked.
- Audio created per hit instead of pooled, or a sound with no bus or cleanup owner.
- An agent plan that spawns the whole roster without need, leaves a required domain unowned, or claims subagent/playtest results that were not run.
- A currency, item, quest state, artifact grant, or roll outcome decided by the client, or granted without idempotent server validation.
- Drop odds or pity shown to players that do not match the server drop table, or an undisclosed paid-chance mechanic.
- A collectible that is only a glowing orb or recolored item, an unskippable reveal, or icon/3D identity mismatch.
- A micro-stud map whose lanes, jump gaps, or collision ignore the 5-stud avatar, or decorative micro parts that snag the player/camera.
- A client-authoritative inventory, transfer, quest, or purchase path: client-supplied value/price/quantity trusted, an unreliable remote carrying value, or an unbounded request cache with no rate limit.
- A purchase acknowledged with `PurchaseGranted` before its grant and receipt record are persisted, or a receipt replay that grants twice; a pass granted from a prompt result without a server ownership check.
- Store copy whose odds, pity, bundle contents, or reference price differ from the server config, or that uses fake discounts, resetting "limited" timers, invented social proof, or pre-selected expensive packs.
- Hard-coded player-facing strings with no localization path, an ellipsized action verb, a shipped locale without glyph coverage, or controls clipped by a notch/topbar.
- A modal or menu that traps gamepad/keyboard focus, hides the focus indicator, loses focus after an async rebuild, or opens a purchase confirmation with Buy focused.
- A live event whose eligibility or timers use the client clock, that resets its timers on rejoin, that grants from a cross-server broadcast without re-checking authoritative state, or that has no kill switch or rollback owner.

## 2. The Slop Audit

Answer **yes** or **no**. Every "no" is a fix or a documented exception.

### Art direction

- [ ] There is a written Art Direction Contract for the scene.
- [ ] There are three named references and one anti-reference.
- [ ] The focal point is obvious in under one second.
- [ ] The scene reads in grayscale with three values.
- [ ] The palette has a 60/30/10 split and a temperature story.
- [ ] There are no more than 6 material families in the zone.
- [ ] There are no large pure-black or pure-white surfaces.
- [ ] The scene has negative space.
- [ ] Scale is consistent with a 5-stud avatar.
- [ ] There is one landmark visible from most of the map.

### Modeling and materials

- [ ] Every hero asset has a scale reference.
- [ ] Topology and triangle counts are within budget.
- [ ] Normals are consistent; no inverted faces.
- [ ] UVs are packed; texel density matches the scene.
- [ ] Wear is caused, not a random grunge overlay.
- [ ] Collision matches the shape; no invisible walls.
- [ ] `CanQuery`/`CanTouch`/`CastShadow`/`Massless` are intentional.
- [ ] No z-fighting or intersecting props.

### Animation and feel

- [ ] Every action has anticipation, contact, and recovery.
- [ ] The contact frame matches damage, VFX, sound, and hitstop.
- [ ] Attacks have distinct silhouettes.
- [ ] No foot sliding at the intended speed.
- [ ] Loops have no visible seam.
- [ ] Hitstop and camera shake are scaled and toggleable.
- [ ] The game is readable with sound off.

### VFX

- [ ] Every effect has an arc, not just a burst.
- [ ] The effect reads in 100 ms.
- [ ] The effect reads in grayscale.
- [ ] The effect does not cover the hitbox or crosshair.
- [ ] No full-screen flash longer than 2 frames.
- [ ] Effects are culled/simplified at distance.
- [ ] Effects clean up; no orphaned parts/lights/sounds.

### Level and UI

- [ ] The path is readable without UI.
- [ ] Corridors are at least 8 studs wide where combat happens.
- [ ] Every jump is possible at default movement.
- [ ] There are at least two routes through major spaces (unless deliberately linear).
- [ ] UI has a type scale, spacing system, and all states.
- [ ] UI contrast passes 4.5:1 for body text.
- [ ] Gamepad focus is visible and never trapped.
- [ ] Tap targets are ≥ 44 px.
- [ ] Safe areas are respected.
- [ ] The HUD does not cover the gameplay focal point.

### Systems, rewards, and collectibles

- [ ] Value-bearing actions are server-authoritative: the client sends intent, never final currency, price, reward, or roll output.
- [ ] Rejections return a reason code and change no currency, cooldown, inventory, quest state, or reward.
- [ ] Save/load lifecycle covers load failure, rejoin, `PlayerRemoving`, shutdown flush, and two-session conflict.
- [ ] Drop tables validate weights/IDs/quantities at startup; pity and duplicate rules are server-owned.
- [ ] Player-facing odds, pity, and bundle text match the server config.
- [ ] Artifact identity reads in black and at 64 px; rarity changes shape/material and uses frame + label + sound.
- [ ] Artifact/quest grants are idempotent; rejoin and replay cannot duplicate them.
- [ ] Reveal/quest ceremonies are skippable, co-op-safe, and readable with sound off and reduced motion.
- [ ] Quest objectives are verb-first, driven by stable server events, capped at target, tied to a visible world affordance, and define death/rejoin/full-inventory/party-credit recovery.
- [ ] Onboarding teaches one idea at a time, starts with an action rather than a text wall, and offers skip/replay with server-owned progress and privacy-reviewed telemetry.
- [ ] Dialogue and microcopy are localization keys with placeholders and character budgets, agree with mechanics, and never invent fake urgency, odds, or social proof.

### Networking, store trust, and live operations

- [ ] Every remote has a payload schema with bounds, a per-player rate limit, rejection reason codes, and an idempotency rule; `UnreliableRemoteEvent` carries cosmetic signals only.
- [ ] Client predicts presentation only; reconciliation replaces stale predictions without double-applying a mutation; value-bearing parts are not client-owned physics.
- [ ] Receipt flow persists the receipt and grant before `PurchaseGranted`; replay returns granted with no second grant; persistence failure returns `NotProcessedYet`.
- [ ] Passes are verified server-side (`UserOwnsGamePassAsync`); `PromptGamePassPurchaseFinished` is only a hint to re-check; `PlayerCanMakePurchases` gates the store honestly.
- [ ] Paid random odds, pity, duplicate conversion, and bundle contents are generated from the server config; no dark patterns or fake urgency.
- [ ] Live events define UTC start/end, grace window, audience, config version, kill switch, rollback owner, and compensation path.
- [ ] Event eligibility uses `workspace:GetServerTimeNow()`; timers never reset on rejoin; cross-server handlers dedupe and never grant directly.
- [ ] Telemetry uses a reviewed `domain.action` taxonomy with bounded fields, no PII/receipt IDs/public chat, and pre-defined KPIs and guardrails.

### Localization, input, and accessibility

- [ ] Every player-facing string uses a localization key with placeholders; server sends codes/keys and parameters; no concatenated sentences or baked text.
- [ ] Longest real locale strings fit at smallest phone width and largest text scale; pseudo-localization and glyph coverage tests exist; action verbs are never ellipsized.
- [ ] Every action has touch, gamepad, and keyboard/mouse paths with active-device glyphs; no hover-only, drag-only, or multi-input basics; tap targets ≥ 44 px.
- [ ] Focus is explicitly ordered, visible (3:1, shape + not color alone), never trapped, restored after modals/async updates, and never starts on Buy for risky purchases.
- [ ] Reduced motion, transparency, text scale, color independence, captions/sound-off cues, flash limits, hold/toggle, and remapping are specified and apply live.
- [ ] Safe areas use engine insets and react to changes; notches, topbar, home indicator, TV overscan, and thumb occlusion checked.

### Performance and honesty

- [ ] 60 FPS on the target device with effects active.
- [ ] Tested with 10–20 concurrent effects, not one.
- [ ] Streaming works; no missing parts on join.
- [ ] No leak after a 10-minute soak.
- [ ] The weakest 10% of props have been deleted.
- [ ] I have not claimed a test I did not run.
- [ ] The thumbnail is accurate and not misleading.

## 3. Playtest protocol

### 3.1 Setup

- 5 first-time players. Not friends who know the game.
- 15 minutes each, recorded if possible.
- No help for the first 5 minutes. Note where they get stuck.
- Use the real device class (phone for a phone-first game).
- Start from a fresh save.

### 3.2 Observe

Write down:

- Time to first input.
- Time to first reward.
- First confusion (timestamp + what they did).
- First death (was it fair?).
- First "wow" (if any).
- Where they stop and why.
- What they ignore.
- What they try that the game does not support.

### 3.3 Ask (after, not during)

- "What was the goal?"
- "What did you do first?"
- "What felt good?"
- "What felt unfair?"
- "What would you change?"
- "Would you play again tomorrow? Why?"

Do not ask leading questions ("Did you like the particles?"). Ask open questions and shut up.

### 3.4 Metrics

| Metric | Healthy signal |
|---|---|
| Time to first action | < 5 s |
| Time to first reward | < 20 s |
| Tutorial completion | > 80% without help |
| First-session length | 8–15 min |
| D1 retention intent | > 15% promising, > 25% strong |
| Rage quits | < 20% |
| "What is the goal?" correct | > 80% |

Metrics are signals, not proof. Watch the recording.

## 4. Performance gates

| Platform | Target | Floor | Test |
|---|---|---|---|
| Phone (mid-range) | 60 FPS | 30 FPS | 10 min soak, combat, effects |
| Console | 60 FPS | 30 FPS | 10 min soak |
| PC | 60 FPS | 30 FPS | 10 min soak, max settings |
| VR | 72 FPS | 72 FPS | comfort test, no forced camera motion |

Rules:

- Measure **p95 frame time**, not average. A 16 ms average with 80 ms spikes is not 60 FPS.
- Test with 10–20 concurrent effects, 10 players/NPCs, and streaming enabled.
- Test load time from a cold join.
- Test memory after 10 minutes; a slow climb is a leak.
- Test on the lowest device you support, at low brightness, with sound on.

## 5. Acceptance gates

### Animation gate

- [ ] Contact frame marker exists and fires.
- [ ] No foot slide at intended speed.
- [ ] Loop seam invisible.
- [ ] Anticipation readable from gameplay camera.
- [ ] Recovery has a real vulnerability window.
- [ ] Blend in/out has no pop.
- [ ] First-person clipping checked.

### VFX gate

- [ ] 100 ms read, sound off.
- [ ] Grayscale read.
- [ ] Arc (anticipation/impact/linger) present.
- [ ] Peak on contact frame.
- [ ] No full-screen flash > 2 frames.
- [ ] Culled at distance.
- [ ] Cleanup verified.
- [ ] 60 FPS with 10–20 copies.

### Map gate

- [ ] Spawn frame answers where/goal/threat/tone.
- [ ] Landmark visible.
- [ ] Every jump possible.
- [ ] No invisible walls/stuck spots.
- [ ] Two routes through major spaces.
- [ ] Lighting reveals critical edges.
- [ ] 3–6 material families per zone.
- [ ] 60 FPS on target.
- [ ] Streaming works.

### Model gate

- [ ] Scale correct next to avatar/door.
- [ ] Silhouette reads in black.
- [ ] Triangle budget met.
- [ ] Normals/UVs clean.
- [ ] Materials ≤ 2–3.
- [ ] Collision correct.
- [ ] Pivot at base/grip.
- [ ] LOD/render fidelity set.

### UI gate

- [ ] 150 px test.
- [ ] Type scale consistent.
- [ ] 8 pt spacing.
- [ ] 4.5:1 contrast.
- [ ] All states.
- [ ] Gamepad focus visible.
- [ ] Tap targets ≥ 44 px.
- [ ] Safe areas.
- [ ] Localization/long strings.
- [ ] Reduced motion.

### Combat gate

- [ ] Contact frame matches damage, VFX, sound, camera, and hitstop.
- [ ] One hit per target per swing.
- [ ] The server validates state, cooldown, range, angle, and line of sight.
- [ ] The client predicts presentation, not damage or currency.
- [ ] A rejected hit cancels cleanly.
- [ ] Every attack has a dodge, block, or spacing answer.
- [ ] Works at 150 ms ping.
- [ ] No client path can set damage, cooldown, or currency.

### Audio gate

- [ ] Every action has transient + body + tail.
- [ ] The contact frame matches the sound.
- [ ] Critical cues are audible over music.
- [ ] 3D sounds roll off and do not play through walls unnaturally.
- [ ] Music loops and crossfades.
- [ ] Ambience changes per zone.
- [ ] Mute, mono, and per-bus volume work.
- [ ] The game is playable with sound off.
- [ ] No sound leaks after death or scene change.

### Micro-map gate

- [ ] One declared micro mode per zone; scale anchors sell the size from spawn.
- [ ] Combat lanes (\ge 8) studs; quiet lanes 4–6; cover 2–4 studs; jump gaps tested at default movement.
- [ ] Decorative micro parts are anchored, non-query, non-touch, non-colliding; blockers use named proxies.
- [ ] Camera probes ignore micro decor; no clipping through landmarks or houses.
- [ ] Repeat props use meshes/atlases; no per-voxel part spam; budget measured on the lowest phone.
- [ ] Streaming cold join and spawn/respawn checked.

### Artifact and collectible gate

- [ ] Type, tier, set, source, job, and ownership rule are stated.
- [ ] Dominant silhouette reads in pure black and at 64 px; no generic glowing orb.
- [ ] Icon, 3D model, and pedestal share defining features.
- [ ] Ceremony is timed, skippable, co-op-safe, reduced-motion safe, and sound-off legible.
- [ ] Duplicate conversion, set progress, and missing-piece hints are defined.
- [ ] Server grant is idempotent; rejoin/claim/replay grants once.

### Systems, quest, and economy gate

- [ ] Ownership table names one server owner per state and zero client-trusted fields.
- [ ] Every remote has payload validation, rate limit, rejection reasons, and idempotency rule.
- [ ] Profile version/migrations, bounds, load gate, autosave, `PlayerRemoving`, and shutdown flush are specified.
- [ ] Concurrent-session lock/fencing and purchase receipt rules are specified where applicable.
- [ ] Drop tables validate at startup and use an injected RNG/server roller; pity and odds disclosure match the table.
- [ ] Quest state machine covers death, rejoin, full inventory, party credit, and late/duplicate events.
- [ ] Economy lists faucets, sinks, caps, time-to-earn arithmetic, and one or two tuning knobs.
- [ ] Rejection, replay, rejoin, two-session, and soak rows are in the test matrix with proof tiers.

### Networking gate

- [ ] Ownership table and message table name transport, payload schema, bounds, rate limit, rejection reasons, and idempotency key for every remote.
- [ ] `RateLimiter` (or equivalent) budgets per player/action family; denied calls spend nothing; memory stays bounded.
- [ ] Validation order prevents mutation before all checks pass; malformed, spoofed, and replayed calls change nothing.
- [ ] Prediction/reconciliation covers double-fire and stale updates; time uses `workspace:GetServerTimeNow()`.
- [ ] Streaming (`ModelStreamingMode`, `RequestStreamAroundAsync`) and physics ownership are explicit for the feature.
- [ ] Failure matrix covers latency/loss, persistence failure, disconnect mid-operation, two-client authority, and soak.

### Monetization and receipt gate

- [ ] Offer row complete: exact contents, live price source, limits, power boundary, delivery, recovery, policy owner.
- [ ] Paid random items disclose odds/pity/duplicates from the server table; current policy flags checked server-side; policy read verified against current official docs.
- [ ] Receipt flow: validate product, dedupe `PurchaseId`, grant from server catalog, persist, then `PurchaseGranted`; otherwise `NotProcessedYet`.
- [ ] Pass entitlement server-checked; purchases-disabled path honest; refunds/rollbacks never drive balances negative.
- [ ] Store UX is truthful, has all states, confirms risky purchases with safe initial focus, and passes contrast/localization/touch/focus checks.

### Localization, input, and accessibility gate

- [ ] Key coverage, pseudo-localization, longest-string fit, glyph coverage, and RTL scope are recorded with proof tiers.
- [ ] Reduced motion, text scale, transparency, color independence, captions/visual audio cues, flash limits, and remapping work live.
- [ ] Input matrix is complete for touch/gamepad/keyboard with correct glyphs, action bindings, and tap targets.
- [ ] Focus chain, initial focus, modal blocking, focus restore, pooled list focus, and text entry are verified or marked UNTESTED.
- [ ] Safe areas use engine insets and reflow; tested or marked UNTESTED on phone notch, tablet, TV.

### Live-ops gate

- [ ] Event contract: UTC window, grace, audience, config version/schema, owners, kill switch, rollback.
- [ ] Remote config is server-fetched, validated, versioned, bounded, cached, and falls back safely on failure.
- [ ] Cross-server handlers are idempotent, bounded, and never the only store of value; durable claims live in the profile/DataStore.
- [ ] Telemetry taxonomy, KPIs, guardrails, and privacy review exist; experiments change one variable with server randomization and rollback.
- [ ] Incident runbook and idempotent compensation path are written; test matrix marks unrun rows UNTESTED.

### Narrative, quest, and onboarding gate

- [ ] Narrative contract: fantasy, player role, tone + anti-tone, Now/History/Tension, audience boundary, and anti-copy are stated; no faction or name relies on color or labels alone.
- [ ] Every string has a key, context, owner, character budget, and placeholders only; no concatenated translated fragments, gag text, or fake urgency/social proof.
- [ ] Each quest objective maps to a stable server event and a visible world affordance; progress is capped and advances once; death, rejoin, full inventory, party credit, and replay are defined.
- [ ] Turn-in validates and persists once before acknowledging; rewards never grant twice; the service owns remotes, profiles, and grants, while `QuestLog` owns state only.
- [ ] First-session flow states its time-to-first-action and time-to-first-reward targets, teaches one verb at a time, never opens on a modal/text wall, and has skip plus replay paths.
- [ ] Onboarding state is server-owned if it unlocks or persists; `OnboardingDirector` (or equivalent) advances at most one step per record, caps progress, rejects stale events, and validates snapshot/restore.
- [ ] Telemetry events use bounded IDs and no PII; first-session, localization-layout, grayscale, sound-off, and reduced-motion checks carry proof tiers or UNTESTED.

## 6. Bug severity

| Severity | Definition | Action |
|---|---|---|
| S1 | crash, data loss, exploit, unplayable | stop shipping; fix now |
| S2 | progression blocked, softlock, severe lag | fix before ship |
| S3 | major feel/readability issue, frequent visual bug | fix before ship if possible |
| S4 | minor visual polish, rare edge case | backlog |

Do not ship with an open S1 or S2. Do not "fix" an S3 by adding more particles.

## 7. The 30-minute ship audit

With the game open in Studio:

1. Play from a fresh save. Time the first action and first reward.
2. Play one full loop. Note the first moment you are bored.
3. Fight 10 enemies with all effects active. Watch the frame time.
4. Turn the sound off. Can you still read every action?
5. Turn the color off (grayscale screenshot). Can you still read the path and threat?
6. Look at the thumbnail at 150 px. Is it honest and readable?
7. Test on the phone emulator. Tap every button.
8. Test gamepad focus. Can you get stuck?
9. Sit in the scene for 10 minutes. Watch memory.
10. Delete the weakest prop in the scene. Does it improve? Repeat until it does not.
11. Read the first-session prompts and quest tracker aloud on the smallest phone. Can a stranger perform the next verb without help or a paragraph?
12. Skip and reset onboarding deliberately. Does state stay honest across rejoin, wrong events, and replay?

## 8. Ship checklist

- [ ] Apex Score ≥ 85, or the two lowest categories are documented and accepted.
- [ ] No open S1/S2 bugs.
- [ ] Performance gates met on the target device.
- [ ] 10-minute soak with no leak.
- [ ] Streaming works on a cold join.
- [ ] All assets preload.
- [ ] All effects clean up.
- [ ] All UI states and focus paths work.
- [ ] Thumbnail and icon are accurate.
- [ ] Controls are shown contextually, not in a wall of text.
- [ ] Every quest objective has a verb, a world affordance, capped server progress, and defined recovery on death/rejoin/full inventory.
- [ ] Onboarding is skippable and replayable, teaches one idea at a time, and its copy fits the longest locale.
- [ ] Mute, reduced motion, and text scale exist.
- [ ] The build has a version number and a changelog.
- [ ] You can explain the core loop in one sentence.

## 9. Postmortem

After shipping, write five lines:

```text
What worked:
What failed:
What the player did that we did not expect:
What we will cut next time:
What we will protect next time:
```

The goal is not to feel good about the launch. The goal is to make the next one better.
