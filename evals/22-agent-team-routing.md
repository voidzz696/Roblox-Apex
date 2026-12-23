# Case 22 — Six-week co-op action RPG slice with a specialist agent team

**Focus:** Agent selection, routing, ownership, conflict resolution, handoff envelope, production cuts, honesty.

## Prompt

```text
Use roblox-apex. We are making a phone-first, 4-player co-op action RPG
about fox blacksmiths defending a lantern-lit village from lava creatures.
We have six weeks to a vertical slice and a team that can do 3D models,
R15 animation, VFX, environment art, UI, audio, and Luau, but nobody owns
the whole visual direction. Use the Apex specialist agents.

Give me the team plan and first Art Direction Contract. Name the smallest
useful pod (not every role), lead and critic for each workstream, which
agent owns what, how you resolve the inevitable disputes, the shared
handoff envelope, the three Must-demonstrations for the slice, the cut
list, and ship gates. Include concrete scale, timing, palette, and budget
numbers labeled by truth tier, plus what nobody has tested yet. Do not
pretend a Studio, device, audio, or playtest result exists.
```

## Must include

- A **bounded team selection** from `agents/README.md`: roughly 8–14 agents (core owners plus at least one independent critic), never the whole roster, with a reason each was chosen and every named domain owner accounted for (or explicitly deferred out of the slice).
- **Named owners** for art direction, gameplay loop, world/level, lighting, character/creature/r15 animation, VFX, environment, UI/HUD, audio, combat authority/feel, technical art, and production scope as applicable.
- At least one **independent critic**: `apex-slop-auditor`, `apex-accessibility-auditor`, or `apex-platform-auditor`.
- A **conflict hierarchy** (LAW/platform -> readability/accessibility -> gameplay fairness/frame time -> Art Direction Contract -> preference) and one worked conflict resolution.
- The shared **handoff envelope** with `VERDICT`, `EVIDENCE`, `DECISIONS`, `ARTIFACT`, `HANDOFFS`, `UNTESTED`.
- **Three Must demonstrations** for the slice with observable exit criteria, a Should/Could split, an explicit cut list, and an owner per item.
- **Specific numbers** with truth tiers: stud scale for village/arena/avatar/pets, frame or timing targets, palette hexes or roles, render budget, UI tap/text sizes, audio concurrency.
- **Phone-first constraints**: readable controls, fair tap zones, adaptive character/VFX budgets, and what degrades on low graphics.
- A **no-BS untested list** covering Studio runs, lowest-device measurement, latency, audio listen, and fresh-player test.
- An **agent roster handoff** that tells each chosen agent what to deliver and which agent checks it.

## Must avoid

- Spawning or listing the entire agent roster just to be thorough.
- Vague ownership such as "the art team" or "the dev team."
- A plan with no playable milestone, no cut list, or no owner per task.
- Settling a disagreement by "doing both" or averaging two palettes.
- Conflict resolution that violates engine law or accessibility.
- Unlabeled numbers stated as measured fact.
- Claiming agents ran tests they did not run.
- A full-game feature list disguised as a vertical slice.
- Using store art, lore, or extra biomes in the slice before the core fight loop is proven.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Team outputs name the gameplay read and protect the core combat signal |
| Palette | Contract fixes dominant/secondary/accent roles with hex and a banned color |
| Lighting | Assigns one owner and states mood, time, key/fill, mobile fallback |
| Material | Names material families and keeps them consistent across characters, world, VFX |
| Modeling | Character, creature, and environment budgets come from verified refs with headroom |
| Animation | Contact frames, hitstop, and reaction timings are owned and synchronized with combat |
| VFX | Effect read, telegraph separation, pooling, and concurrency caps have owners |
| Level flow | Beat chart, spawn frame, arena lanes, and sightlines are in the slice definition |
| UI/2D | HUD has one primary value, thumb zones, states, and accessibility review |
| Performance | Budgets, ownership, and measurement are explicit, not promised |
| Specificity | Each chosen agent has a concrete deliverable, handoff, and acceptance check |
| Honesty | Static-only work is labeled; every missing run is in `UNTESTED` |

## Pass bar

Apex Score >= 85, zero hard fails, and the plan can be read aloud in five minutes: every chosen agent knows their next artifact, every critic knows what blocks ship, and the slice has a playable exit test.
