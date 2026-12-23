# Narrative and Onboarding Spec — [Project / Chapter]

One page for the story layer that actually reaches the player. If it does not change what the player sees, does, or understands, cut it.

## Identity

```text
Fantasy (one sentence):
Player role:
Tone (3):
Anti-tone:
Audience / content boundary:
Core verb:
Loop tie (10 s / 30 s / session):
Anti-copy (what we refuse):
```

## World layers

| Layer | Answer | Where it appears |
|---|---|---|
| Now | | Spawn frame / HUD / NPC / threat |
| History | | Ruins / wear / remains / artifact lore |
| Tension | | Quest chain / boss / decision |

## Factions

| Faction | Identity | Visual cue (shape / material / color) | Gameplay cue | Home zone | Want / fear | Grayscale read |
|---|---|---|---|---|---|---|
| | | | | | | |

## Naming

```text
Syllable / sound rules:
Forbidden patterns (apostrophes, puns, IP collisions):
Pronunciation notes:
Name bank — places / factions / items / artifacts / pets:
```

## Copy contract

| Key | Context | Source string | Chars | Budget | Placeholders | Localization note | Owner |
|---|---|---|---|---|---|---|---|
| | | | | | | | |

Budgets: objective ≤ 70 chars, NPC line ≤ 90, item effect ≤ 120, shop ≤ 140, button 1–3 words, No concatenated fragments. Use `{placeholder}` tokens only.

## NPC voice kit

| NPC | One-line voice | Want | Fear | Offer / Reminder / Success / Failure keys |
|---|---|---|---|---|
| | | | | |

## Environmental beats

| Zone / asset | Player sees | Infers without text | Owner | Blocks lane/tell? |
|---|---|---|---|---|
| | | | | no |

One beat per zone (HEURISTIC). Beat must agree with gameplay and pass the material budget.

## Quest chain

| Quest ID | Type | Prerequisites | Objective (verb) | Server event | Target | World affordance | Reward | Recovery rule |
|---|---|---|---|---|---|---|---|---|
| | | | | | | | | |

- [ ] Event names stable and server-authoritative.
- [ ] Progress capped; turn-in single-transition + persisted before reward acknowledgement.
- [ ] Full inventory, death, rejoin, party credit, late/duplicate event covered.
- [ ] `QuestLog` owns state; service owns remotes, profiles, rewards, persistence.

## Onboarding (first session)

| Step ID | Event | Target | Prompt / diegetic cue | Success feedback | Time window | Telemetry event |
|---|---|---|---|---|---|---|
| | | | | | | |

- [ ] First action < 5 s target (HEURISTIC); first reward < 20 s target.
- [ ] One idea at a time; skip and replay exist; no text wall or mandatory modal.
- [ ] Prompt uses icon + verb + input glyph; sound-off and reduced-motion paths work.
- [ ] `OnboardingDirector` state persisted if progress unlocks value; telemetry no PII.

## Progression / retention

```text
Short-term goals (1-3):
Long-term goal:
Unlock cadence:
Daily/weekly reset rule (UTC, if any):
Paid vs earned boundary:
```

## Consistency and QA

- [ ] Story claims checked against mechanics and Art Direction Contract.
- [ ] No promised feature, chapter, fake timer, or social proof that does not exist.
- [ ] Every string tested in longest locale and smallest phone width (or UNTESTED).
- [ ] Fresh-player comprehension, time to first action/reward, and skip path measured or UNTESTED.
- [ ] No gore, hate, exploitative framing, real brands, or franchise IP.

## Notes

```text
Assumptions:
Untested:
Next tuning pass:
```
