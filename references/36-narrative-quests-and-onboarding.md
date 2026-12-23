# 36 — Narrative, quests, and onboarding

Art gets a player to look. A world gives them a reason to care, a quest gives them a next step, and onboarding teaches them to take it without reading a manual. This reference connects premise, factions, environmental storytelling, copy, quest state, first-session teaching, and progression pacing to the same server-authoritative contracts as `31-systems-and-data.md` and `14-ui-ux-systems.md`.

The goal is not more lore. The goal is **a world that agrees with its mechanics and a first minute that turns a stranger into a player**.

## 1. The narrative contract

Write this before names, lore, or dialogue. If a line does not serve the verb, cut it.

```text
Fantasy:        one sentence — what the player feels while doing the core verb
Player role:    who they are in the world and what only they can do
Tone / anti-tone: three adjectives and one refused tone
Now:            what is happening when the player arrives
History:        what happened before and left physical marks
Tension:        what the player must resolve, hold back, or survive
Loop tie:       why the story makes the 10-second and session loops matter
Audience:       Roblox audience/content boundary; no gore, hate, or exploitative framing
Anti-copy:      one generic premise/name/tone the project refuses
```

- If the fantasy is **cozy village defense**, the verbs, names, lighting, and copy must feel protective and warm; grimdark vocabulary is a contradiction even if the palette is warm.
- If the fantasy is **fast arcane combat**, NPCs should not read like a lore wiki. They react to the fight, the boss, and the loot.
- Every named thing must connect to **Now**, **History**, or **Tension**. If it connects to none, it is trivia; cut it.

## 2. World bible: three layers, not a wiki

| Layer | What it answers | Shown through |
|---|---|---|
| Now | What is urgent on arrival? | Spawn frame, HUD objective, NPC want, threat silhouette |
| History | Who built, lost, or broke this place? | Ruins, worn materials, faction remnants, artifact lore |
| Tension | What does the player do about it? | Core verb, quest chain, boss, choice or defense |

**Faction sheet** — one row per faction that appears on screen:

| Field | Required |
|---|---|
| Identity | One line a player would repeat |
| Visual cue | Shape, material family, and color role (not label-only) |
| Gameplay cue | How they move, fight, trade, or block the path |
| Home | Zone or architecture that visibly belongs to them |
| Want / fear | What they need and what they cannot lose |
| Read test | Fits at gameplay distance, in grayscale, and in 64 px icon/emblem form |

Two factions must differ in **silhouette and behavior**, not just a tint. Avoid monoculture "evil" factions unless the tone is deliberately mythic and the contrast is clear.

**Naming rules:**

- Prefer concrete nouns and short evocative compounds over apostrophes and letter salad: `Emberfall`, `Slagworks`, `Tinwright`.
- Name bank: 10–20 candidates per category (places, factions, items, artifacts, pets). State syllable shape and forbidden patterns.
- No names copied from Roblox or existing franchises; no real people, brands, or slurs.
- Write pronunciation notes for hard names before localization begins.
- Avoid puns and idiom in critical instructions; they do not survive translation (see `34-localization-and-input.md`).

## 3. Environmental storytelling

Show one story beat at a time, in the world, where the player already looks.

- **One beat per zone** (HEURISTIC): a barricade built from broken furniture, a shrine with fresh offerings beside cold ones, a forge that died mid-job with the mold still clamped.
- Every beat names **zone, asset, what the player sees, what they infer without text, and owner**.
- The beat must not block the lane, cover a telegraph, add unreadable clutter, or break the material families budget.
- The story must match the mechanics: if the bridge is broken in the narrative, the player cannot walk across the same bridge in play unless repairing it is the beat.
- Do not use text plaques for a beat that a prop can tell in one second. Use a short inspect line only to confirm what the prop already says.

| Beat | Zone / asset | Player sees | Infers | Owner |
|---|---|---|---|---|
| Example | Emberfall gate: cracked bell + soot ring | No text | The gate was abandoned after a fire | Environment artist / builder |

## 4. Dialogue, barks, and microcopy budgets

Every string is a **localization key, source string, context note, owner, and character budget**. The server sends keys/codes and parameters; the client renders localized text. Never concatenate translated fragments.

### 4.1 NPC voice kit

Give each speaking NPC one line of voice, one want, one fear, and a four-line kit:

```text
Offer:     why the player should act now
Reminder:  one line while the quest is active
Success:   reacts to the world state that changed
Failure:   acknowledges the problem without shaming the player
```

NPCs react to changed world state (quest complete, artifact restored, boss defeated, shop upgraded), not the same speech on a loop. Bars and crowd NPCs get a separate, tiny bark bank; do not write paragraphs for them.

### 4.2 Copy budgets (HEURISTIC)

| String type | Target budget | Rule |
|---|---|---|
| HUD objective line | ≤ 70 chars | Starts with the verb; one objective |
| NPC offer / reminder / success / failure | ≤ 90 chars each | One thought; no lore dump |
| Item tooltip effect | ≤ 120 chars | Says what it does, not what it is |
| Shop description | ≤ 140 chars | Exact contents and limits, no hype |
| Artifact lore card | 35–60 words | Explains why it matters; never promises mechanics |
| Pet flavor | 1–2 sentences | Temperament or behavior, never fake stats |
| Button / action verb | 1–3 words | Never ellipsized; verb visible |
| Error / rejection | ≤ 80 chars | Says what happened and the next safe action |

Use placeholders like `{count}` and `{itemName}` instead of sentence assembly. Keep UI labels separate from lore so layout and localization can grow them.

### 4.3 Worked copy set

| Key | Context | Source string | Chars | Budget | Localization note |
|---|---|---|---|---|---|
| `quest.emberfall.offer` | NPC offer | Bring three cinders to the cold forge. | 35 | ≤ 90 | Item name placeholder optional |
| `quest.emberfall.reminder` | Tracker | Cinders gathered: {count}/3 | 25 | ≤ 70 | Counter placeholder |
| `quest.emberfall.success` | Turn-in | The Wardens' forge burns again. | 32 | ≤ 90 | Fits artifact reveal |
| `item.cinder_charm.effect` | Tooltip | +8% fire resistance for 2 minutes. | 34 | ≤ 120 | Percent and duration formatted |

## 5. Quest design: verb first, state second

A quest is a sequence of **server-observable events** attached to world affordances. It is not a checklist written in prose.

### 5.1 Quest contract

```text
Quest ID / type:     main / side / onboarding / daily / event / tutorial
Job:                 what it teaches, proves, showcases, or rewards
Prerequisites:       quest IDs or state gates; must be acyclic
Objectives:          verb, target count, server event name, world affordance
Completion owner:    server service; QuestLog tracks state, grants nothing itself
Reward:              XP / currency / item / artifact; economy-checked; idempotent
Recovery:            death, rejoin, full inventory, party credit, late/duplicate event
UI:                  tracker line, world marker, map affordance, turn-in prompt
Time target:         HEURISTIC/TUNE range, not a promise
```

- **Verb-first objectives:** `Light 3 braziers`, `Recover the cracked core`, `Speak to the Gate Warden`. Seen from the gameplay camera, the player should know where to go without opening a menu.
- **Event names are stable snake-case strings** (for example `quest.cinder_collected`) recorded by the server from authoritative gameplay; the client never sends "quest complete".
- **Cap progress at target** and advance exactly once. Use `patterns/QuestLog.luau` for prerequisites, objectives, single-transition turn-in, and strict snapshot/restore; the service owns remotes, profiles, persistence, and reward grants.
- **Turn-in is a transaction:** validate ready state and inventory space, persist the turn-in and reward record, then acknowledge. A retry or rejoin returns the original completion, never a second grant. Repeatables return to available only after a successful turn-in.
- **World affordance matches the objective:** if the quest says "ring the bell," a visible bell with a prompt and a sound exists; if it says "defend the gate," the gate and the threat route exist at the same place.
- **No fake friction:** no "collect 50 bear pelts" unless the verb is actually about hunting and the 50th pelt feels different from the first.
- **Party credit:** define whether kills/objectives share credit in co-op, radius or participation rule, disconnect credit, and whether the quest is personal or shared. Server decides; the HUD shows the player's actual progress.

### 5.2 Worked three-quest chain

A phone-first 4-player co-op action RPG, Emberfall Guild. The chain unlocks the forge hub, teaches three verbs, and ends with a first artifact.

| Quest | Job | Objectives (event) | Reward | Failure / recovery |
|---|---|---|---|---|
| Q1 `kindle` (main/onboarding) | Teach gather + deliver | Gather 3 cinders (`item.gained.cinder`), light the brazier (`quest.brazier_lit`) | 40 coins, 20 XP | Rejoin keeps progress; full inventory holds reward pending; cinders not consumed twice |
| Q2 `wardens` (main) | Teach defend + parry | Defeat 4 imps near gate (`enemy.defeated.imp`), complete gate defense (`quest.gate_defended`) | Uncommon shield, 60 coins | Death keeps objective credit; disconnect gets party credit only if rule declares it; server records event |
| Q3 `cold_forge` (main, requires Q2) | Teach turn-in + artifact reveal | Deliver cinders (`item.submitted.cinder`), speak to Warden (`npc.talked.warden`) | Artifact `Cinder Seal` + 100 coins | Full inventory blocks turn-in with clear message; replay/rejoin grants once; artifact reveal is skippable |

FTUE axis: Q1 teaches gather/deliver (first 2 minutes, HEURISTIC), Q2 teaches defend/parry (next 3–5 minutes), Q3 pays off with artifact ceremony and opens the forge. Every objective has a visible marker or prop, a stable server event, and a localized tracker line.

## 6. Onboarding and the first minute

Onboarding is a **level, UI, input, and narrative** problem at once. It is not a modal at spawn.

### 6.1 First-session beats (HEURISTIC targets)

| Window | The player should | The game does | Proof |
|---|---|---|---|
| 0–5 s | Take a first action | Spawn facing the route; one verb prompt + icon; no modal | Time to first input (MEASURED) |
| 5–20 s | Succeed once and collect the first reward | Teach one verb in a safe space; immediate feedback and a clear reward moment | Time to first reward (MEASURED) |
| 20–60 s | Learn one twist | Add one decision or pressure using the same verb | Tester performs twist unaided |
| 1–5 min | Make a first meaningful upgrade or choice | Two real options with visible consequences; tracker shows the next step | Tester explains the choice |
| 5–15 min | Complete a loop and know why to return | Unlock next goal, forge/shop/quest hook, clear logout value | Tester explains next goal > 80% (HEURISTIC) |

- **Teach by doing.** Prompt with icon + one verb (`Gather`, `Defend`, `Light`), then let the player act. Never open with a paragraph.
- **One idea at a time.** Combine previously learned verbs only after each was practiced.
- **No unskippable tutorial.** Offer skip and replay in settings or a help menu. If persistence fails, show the safe state rather than forcing a loop.
- **Accessible by default:** prompts have visual + audio/caption + controller glyph; no color-only objective; reduced-motion path; text scale; sound-off path.
- **Instrument the funnel:** `onboarding.step_reached`, `onboarding.step_completed`, `onboarding.skipped`, `tutorial.replayed` with bounded step ID and elapsed time; no PII. Review where players stall instead of guessing.
- Onboarding state is server-owned if it unlocks value or persists; step definitions are data. `patterns/OnboardingDirector.luau` provides the deterministic step state machine and snapshot contract; the service owns remotes, profiles, telemetry, and rewards.

### 6.2 Worked onboarding flow

| Step ID | Event | Target | Prompt (≤ 60) | Success feedback | Why it teaches |
|---|---|---|---|---|---|
| `move_to_route` | `player.reached_zone` | 1 | "Follow the ember trail." | Trail brightens, chime | Movement + route reading |
| `gather_cinders` | `item.gained.cinder` | 3 | "Gather cinders." | Counter ticks, pickup sfx | World affordance + progress |
| `light_brazier` | `quest.brazier_lit` | 1 | "Light the brazier." | Flame reveals path, HUD updates | Use item on world object |
| `defend_gate` | `quest.gate_defended` | 1 | "Hold the gate." | Gate shield FX, reward toast | Combat verb under pressure |
| `claim_artifact` | `artifact.claimed.cinder_seal` | 1 | "Claim the Cinder Seal." | Skip-capable reveal, collection update | Payoff + collection loop |

## 7. Progression and retention hooks

- **Cadence:** alternate a new verb/surface with a reward or unlock; do not hold every reward for the end. Use one clear long-term goal and 1–3 short-term goals in the tracker.
- **Narrative unlocks:** zones, NPCs, and artifact sets should open in an order that matches the loop and production capacity; never promise chapters that do not exist in the build.
- **Earned vs paid:** story and progression cannot be sold as a surprise; paid offers must be truthful about contents, odds, limits, and power boundary (see `33-monetization-and-policy.md`). Never invent fake timers, fake social proof, or fake scarcity in narrative copy.
- **Daily/weekly framing:** name the reset time and timezone clearly if one exists; never use a client clock to decide eligibility (see `35-liveops-and-analytics.md`).
- **Lore is not a content treadmill:** one strong zone beat and one artifact story can carry more than ten redundant notes. Cut any note that does not change what the player understands or does.

## 8. Failure patterns and fixes

| Pattern | Symptom | Cause | Fix | Test |
|---|---|---|---|---|
| Text-wall tutorial | Players tap through without reading | Teaching carried by prose | Replace with one prompt + safe action + feedback | Fresh tester acts without reading |
| Quest/mechanic mismatch | Players ask "why can't I do the thing the text said?" | Copy written without gameplay check | Rewrite around actual server event and affordance | Cross-check contract vs event table |
| Missing affordance | Players walk past the objective | Objective names a thing the world does not highlight | Add prop/marker/sound and tracker line | First-time player finds target in one pass |
| Phantom progress | Counter jumps or resets after rejoin | Client-side counts or double events | Server event validation + atomic snapshot/restore | Rejoin, duplicate event, death, disconnect |
| Objective verb hidden | Players cannot tell what button does | Ellipsized label or icon-only action | Verb-first 1–3 word label + icon + focus state | 150 px and translated layout test |
| Lore contradiction | World says X, mechanics do Y | Story written in isolation | Consistency pass against Art Direction Contract and mechanics | Reviewer names every promise and match |
| Forced ceremony | Players spam skip | Unskippable every time | Ship skip + replay option + reduced-motion path | Complete chain twice |
| Localization blowout | German/Russian/etc. text clips | No expansion budget or concatenation | Key + placeholder + 1.5–2× layout test | Pseudo-localization and longest real locale |
| Fake urgency in copy | Players distrust shop/event | Timers/social proof invented | Remove; show real server window and limits | Copy audit |

## 9. QA checklist

- [ ] Narrative contract has fantasy, role, tone/anti-tone, audience boundary, and loop tie.
- [ ] Every faction, place, item, and artifact connects to Now, History, or Tension.
- [ ] Faction cues survive grayscale and are not label/color-only.
- [ ] Maximum one environmental story beat per zone; none blocks lanes or tells.
- [ ] Every string has a key, context, owner, and character budget; placeholders only.
- [ ] Quest objectives are verb-first, server-events, capped, and tied to a world affordance.
- [ ] Turn-in is atomic, idempotent, persists reward before acknowledgment, and handles full inventory/replay/rejoin.
- [ ] Party credit and disconnect credit rules are stated and server-decided.
- [ ] First action happens before any text wall; one idea is taught at a time; skip and replay exist.
- [ ] Onboarding steps have telemetry events, stable IDs, and a server-owned snapshot if progress persists.
- [ ] Copy fits the longest locale and smallest phone layout; pseudo-localization checked.
- [ ] No fake urgency, invented lore mechanic, gore, hate, or content outside Roblox audience rules.
- [ ] Unrun playtests, locale layout, glyph coverage, and device tests are marked UNTESTED.

A quest is not finished when the text is written. It is finished when the player knows the next verb, can perform it in the world, sees honest progress, and can leave and return without losing or duplicating it.
