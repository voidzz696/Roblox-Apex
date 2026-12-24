<div align="center">

# Roblox Apex

**A Roblox production standard for Claude and other coding agents: the `roblox-apex` skill and the APEX Prompt v5.**

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Claude skill: roblox-apex](https://img.shields.io/badge/Claude%20skill-roblox_apex-6b4fbb.svg)](#install-the-skill)
[![APEX prompt: v5 Master Edition](https://img.shields.io/badge/APEX%20prompt-v5%20Master%20Edition-111111.svg)](prompt/APEX_PROMPT.md)
[![Verifier: 0 failures](https://img.shields.io/badge/verifier-0%20failures-2ea44f.svg)](#validate-the-bundle)

<br>

<img src="docs/architecture.svg" alt="Diagram: the APEX Prompt v5 and the roblox-apex skill are two artifacts that share one production standard" width="100%">

<br>

**50 core rules · 45 specialist roles · 37 references · 19 Luau modules · 8 runtime specs · 27 templates · 29 evals · 0 npm dependencies**

</div>

---

**Jump to:** [Quick start](#quick-start) · [Repository map](#repository-map) · [APEX Prompt v5](#prompt-v5-what-is-inside) · [The skill](#the-skill-what-is-inside) · [Validate the bundle](#validate-the-bundle) · [Limits](#limits)

---

Roblox projects fail in predictable ways: remotes that trust the client, saves that overwrite real data after a failed load, effects with no contact frame, maps without sightlines, UI that ignores safe areas and gamepads. Roblox Apex turns each of those into a checkable rule and gives Claude and other coding agents the workflow, references, and code to apply it.

This repository ships **two artifacts that share one standard**:

| Artifact | What it is | Start here |
|---|---|---|
| **The Claude skill** (`roblox-apex`) | A full production system for Claude: workflow, 45 specialist agents, 37 reference files, 8 recipe files, 19 dependency-free Luau modules with 8 executable runtime specs, 27 project templates, a Studio plugin, and 29 regression evals. | [`SKILL.md`](SKILL.md) |
| **The APEX Prompt v5** | A single paste-in master prompt for any AI or coding agent: Core 50 rules, §0–§20, verified API ledger, recipes A–L, failure library, genre blueprints, playbooks, rubric, and self-test. | [`prompt/APEX_PROMPT.md`](prompt/APEX_PROMPT.md) |

Both use the same truth tiers (`LAW / MEASURED / HEURISTIC / TUNE`), the same contact-frame discipline, the same server-authority laws, and the same output contracts, so you can install the skill, paste the prompt, or use both together.

---

## Quick start

The prompt and skill need no tooling. The repository scripts need Node 20 or newer and have no npm dependencies.

### Use the APEX Prompt (any model, any agent)

1. Open [`prompt/APEX_PROMPT.md`](prompt/APEX_PROMPT.md) — the complete manual (3,554 lines, ~35,000 words).
2. Paste the **whole file** as the system prompt, developer prompt, or custom instructions. Do not paste a truncated copy: if sections are missing, the model is told to say so.
3. State your concept. The prompt starts its answer with a `STATE` block, then follows the relevant section.
4. In a coding agent that reads repo files, also save it as `AGENTS.md` at the root of your Roblox project.
5. Tight on context? Use [`prompt/APEX_PROMPT_SHORT.md`](prompt/APEX_PROMPT_SHORT.md) — a standalone short form plus a one-paragraph ultra-short form.

The prompt reads itself in three tiers, so a small context window still works:

| Tier | What it is | When to use |
|---|---|---|
| **Tier 0** | Quick Card + Core 50 non-negotiables | Always active |
| **Tier 1** | §19 Short Form (standalone) | Tight context windows |
| **Tier 2** | The full file, navigated by the §0 Router | The reference; load the sections the request needs |

### Install the skill

**Claude Code / Claude desktop:** place this folder at `~/.claude/skills/roblox-apex` (clone your fork of the repo there, or copy the folder). The folder name must stay `roblox-apex` because it matches the `name` in the skill's frontmatter.

**Project-local:** copy the folder into `.claude/skills/roblox-apex` at the root of your Roblox project.

**Archive upload:** build the distributable archive and upload it as a skill:

```powershell
node scripts/package_skill.mjs
# writes dist/roblox-apex.skill
```

Once installed, the skill triggers on Roblox work — animation, VFX, maps and dioramas, models, weapons, pets, items, UI, HUD, audio, narrative, quests, onboarding, economy, systems, networking, monetization, localization, input, accessibility, live operations — and on complaints that a game looks generic, flat, unfinished, or AI-made.

### Use them together

- Install the skill so Claude has the workflow, references, agents, and Luau modules on hand.
- Paste [`prompt/APEX_PROMPT.md`](prompt/APEX_PROMPT.md) as the system prompt when you want the hard engineering laws, verified API ledger, recipes, and failure library always in context.
- The skill tells Claude **how to make it**; the prompt tells it **what it may never get wrong**.

---

## Repository map

```text
roblox-apex/
├── README.md                      this page
├── SKILL.md                       the workflow Claude follows when the skill is installed
├── LICENSE                        MIT
├── CHANGELOG.md                   release history for the repo, skill, and prompt
├── CONTRIBUTING.md                how to propose changes and what CI checks
├── CODE_OF_CONDUCT.md             community standards and enforcement
├── SECURITY.md                    private vulnerability reporting and scope
├── package.json                   npm script shortcuts (no dependencies)
├── .editorconfig                  shared line-ending, encoding, and indentation rules
├── docs/
│   └── architecture.svg           one-page map of how the prompt and the skill fit together
├── prompt/
│   ├── README.md                  how to install and use the prompt, and how it pairs with the skill
│   ├── APEX_PROMPT.md             APEX Prompt v5 — Master Edition (full)
│   └── APEX_PROMPT_SHORT.md       standalone short form + ultra-short paragraph
├── .github/
│   ├── workflows/verify.yml       CI: verifier (Node 20 + 22), Luau syntax + 8 runtime specs, archive, plugin
│   ├── ISSUE_TEMPLATE/            bug-report and improvement-proposal forms
│   ├── PULL_REQUEST_TEMPLATE.md   verification and honest-limits checklist
│   └── dependabot.yml             monthly GitHub Actions updates
├── agents/
│   ├── README.md                  roster, preset pods, routing matrix, handoff envelope
│   ├── apex-2d-artist.md          style contract, icons, portraits, pixel art
│   ├── apex-accessibility-auditor.md  contrast, motion, focus, targets, captions
│   ├── apex-animation-director.md timing, contact frames, blending, hitstop
│   ├── apex-animator.md           keyframes, curves, clips, markers, export/integration
│   ├── apex-artifact-designer.md  relic identity, reveal, pedestal, sets, collection
│   ├── apex-audio-designer.md     priorities, layered action sound, music, mix
│   ├── apex-audio-engineer.md     buses, pooling, loops, sync, ducking, cleanup
│   ├── apex-builder.md            Studio assembly, hierarchy, proxies, flags, streaming
│   ├── apex-camera-director.md    rigs, collision, lock-on, cutscenes, framing
│   ├── apex-character-artist.md   R15 rigs, skinning, accessories, avatar budgets
│   ├── apex-combat-feel-designer.md   feedback stack, hitstop, shake, FOV, escalation
│   ├── apex-combat-systems-engineer.md   authority, hit validation, states, latency
│   ├── apex-creature-animator.md  non-biped rigs, gaits, boss telegraphs
│   ├── apex-diagnostician.md      baseline, reproduction, cause isolation, regressions
│   ├── apex-director.md           contract, team selection, conflict resolution
│   ├── apex-economy-designer.md   currencies, faucets/sinks, pricing, drop odds, pity
│   ├── apex-encounter-designer.md enemy roles, wave/boss phases, telegraphs, co-op
│   ├── apex-environment-artist.md terrain, biomes, kits, foliage, water, weather
│   ├── apex-gameplay-designer.md  core verb, loops, onboarding, readability priorities
│   ├── apex-hud-engineer.md       HUD hierarchy, pooling, damage numbers, safe area
│   ├── apex-item-designer.md      item identity, 64 px icons, rarity, inventory
│   ├── apex-level-designer.md     beat chart, blockout, metrics, sightlines
│   ├── apex-lighting-artist.md    key/fill/rim, practicals, atmosphere, post chain
│   ├── apex-modeler-3d.md         props, topology, UV/PBR, pivot, collision, LOD
│   ├── apex-narrative-designer.md premise, factions, NPC voices, lore and microcopy
│   ├── apex-pet-designer.md       archetypes, rigs, follow, rarity, visible caps
│   ├── apex-platform-auditor.md   verified limits, API facts, pre-flight checks
│   ├── apex-procedural-animator.md    aim offsets, recoil, foot IK, springs, layer order
│   ├── apex-production-lead.md    vertical slice, cut list, milestones, ship gates
│   ├── apex-qa-engineer.md        test matrix, repros, devices, proof tiers, regressions
│   ├── apex-quest-designer.md     quest verbs, state machines, world affordances, recovery
│   ├── apex-reference-scout.md    three references, anti-reference, transferable rules
│   ├── apex-rendering-tech-artist.md  materials, PBR, fake shaders, overdraw
│   ├── apex-rigger.md             joints, pivots, skinning, attachments, hitboxes, ragdoll
│   ├── apex-slop-auditor.md       hard fails, scoring, weakest 10%, fix order
│   ├── apex-sprite-animator.md    2D timing, spacing, sheets, flipbooks
│   ├── apex-store-artist.md       truthful icons, thumbnails, crops, truth map
│   ├── apex-systems-builder.md    remotes, inventory, currency, quests, saves, locks
│   ├── apex-tech-artist.md        replication, pooling, flags, budgets, profiling
│   ├── apex-ui-engineer.md        screen Luau, focus chains, pooled lists, cleanup
│   ├── apex-ui-ux-designer.md     flows, tokens, states, input, accessibility
│   ├── apex-vfx-director.md       read, six-beat arc, layers, color+shape code
│   ├── apex-vfx-engineer.md       pooling, replication, cleanup, distance culling
│   ├── apex-voxel-artist.md       grid math, meshing, atlas, micro readability
│   └── apex-weapon-designer.md    weapon silhouette, grip, viewmodel, anchors, tiers
├── references/
│   ├── 00-art-direction.md        anti-slop foundation, references, palettes, value
│   ├── 01-animation.md            R15/R6, timing, combat, creatures, IK, 2D
│   ├── 02-vfx.md                  particles, beams, trails, arcs, budgets
│   ├── 03-level-design.md         metrics, blockout, beats, sightlines, streaming
│   ├── 04-modeling.md             scale, topology, UVs, PBR, Blender pipeline
│   ├── 05-2d-art-ui.md            icons, thumbnails, tokens, states, motion
│   ├── 06-game-feel.md            hitstop, camera, sound, feedback, tuning
│   ├── 07-tech-art.md             replication, pooling, preloading, profiling
│   ├── 08-qa-rubric.md            Apex Score, slop audit, gates, ship checklist
│   ├── 09-lighting-and-color.md   lighting technology, key/fill/rim, mood recipes
│   ├── 10-character-art.md        R15 rigs, skinning, accessories, faces, budgets
│   ├── 11-combat-systems.md       authority, hit detection, prediction, bosses
│   ├── 12-environment-and-terrain.md  terrain, biomes, foliage, water, weather
│   ├── 13-audio-design.md         layers, spatial sound, mixing, music, ambience
│   ├── 14-ui-ux-systems.md        IA, HUD, menus, input modes, accessibility
│   ├── 15-production-and-scope.md scope, milestones, review, shipping
│   ├── 16-reference-study.md      teardowns, style recipes, study drills
│   ├── 17-diagnostics.md          triage, measurement, regression, false fixes
│   ├── 18-platform-limits.md      verified mesh, texture, audio, UI, streaming caps
│   ├── 19-worked-example.md       one boss arena end-to-end: all eight passes
│   ├── 20-voxel-and-blocky-art.md grid, palette, meshing, micro-scale, blocky rigs
│   ├── 21-pets-and-companions.md  archetypes, follow, rig, rarity, visible caps
│   ├── 22-items-icons-and-rarity.md   icons, silhouettes, rarity, inventory
│   ├── 23-slop-field-guide.md     named failure patterns, causes, fixes, tests
│   ├── 24-2d-animation.md         sprite sheets, timing charts, cutout, flipbooks
│   ├── 25-hud-and-combat-ui.md    hierarchy, health, cooldowns, damage numbers
│   ├── 26-rendering-and-fake-shaders.md  materials, UV motion, overdraw, budgets
│   ├── 27-camera-and-cinematography.md   rigs, collision, framing, cutscenes
│   ├── 28-audio-implementation.md pooling, buses, music sync, ducking
│   ├── 29-micro-stud-maps.md      dioramas, scale arithmetic, proxies, micro lighting
│   ├── 30-artifacts-and-collectibles.md  relic identity, reveal, pedestals, sets
│   ├── 31-systems-and-data.md     authority, schema, remotes, saves, drops, receipts
│   ├── 32-networking-and-replication.md  remotes, validation, rate limits, prediction, physics, streaming
│   ├── 33-monetization-and-policy.md  offers, store truth, paid random odds, receipts, entitlements
│   ├── 34-localization-and-input.md   localization, accessibility settings, input parity, focus, safe areas
│   ├── 35-liveops-and-analytics.md    event windows, remote config, kill switches, cross-server, telemetry
│   ├── 36-narrative-quests-and-onboarding.md  premise, factions, naming, copy, quests, FTUE, onboarding
│   └── recipes/
│       ├── vfx-recipes.md         18 copy-ready effects with settings
│       ├── animation-recipes.md   21 frame tables at 30 fps + VFX timing
│       ├── 2d-animation-recipes.md   sprite cycles, attacks, UI pop, flipbooks
│       ├── map-recipes.md         8 blockouts with coordinates
│       ├── micro-map-recipes.md   diorama, village, workshop, terrarium, gallery
│       ├── ui-recipes.md          panels, menus, inventory, mobile, motion
│       ├── hud-recipes.md         combat HUD, boss bar, damage numbers, toasts
│       └── audio-recipes.md       impact stacks, footsteps, UI kit, mix
├── patterns/
│   ├── README.md                  install, boundaries, test protocol
│   ├── CameraBoom.luau            fan-probe boom collision, release-smoothed
│   ├── CameraShake.luau           trauma-based shake that decays
│   ├── ComboMachine.luau          phases, buffering, cancel windows
│   ├── CooldownButton.luau        vertical-wipe cooldown overlay with seconds
│   ├── DamageNumbers.luau         pooled world-space damage numbers
│   ├── HitValidator.luau          range, angle, line of sight, cooldown
│   ├── ImpactFX.luau              pooled impact burst with light
│   ├── Inventory.luau             validated stack/uid inventory, atomic moves, request replay
│   ├── LootRoller.luau            validated weighted drops, quantities, pity, odds
│   ├── ObjectPool.luau            fixed-size pooling with reset
│   ├── OnboardingDirector.luau    onboarding step state machine, skip/replay, snapshot
│   ├── PetFollower.luau           client-side formation follow with catch-up
│   ├── QuestLog.luau              event-driven quest state machine, prerequisites, turn-in
│   ├── RateLimiter.luau           per-key token bucket, bounded keys, fail-closed clock
│   ├── SoundKit.luau              pooled world/UI one-shots, steal by expiry
│   ├── SpriteAnimator.luau        frame-accurate sprite-sheet playback
│   ├── UIButton.luau              button with all visual states
│   ├── VoxelDebris.luau           pooled anchored cube debris, no physics
│   └── WaveDirector.luau          wave/intermission state machine with spawn copies
├── assets/
│   ├── palettes.json              six palettes + five lighting presets
│   └── templates/                 twenty-seven specs: art bible, animation, VFX,
│                                  map, micro-map, model, UI, HUD, combat, audio,
│                                  camera, lighting, production, pet, item, sprite,
│                                  voxel, artifact, systems, quest, economy,
│                                  network contract, monetization, accessibility,
│                                  boss, live-ops event, narrative/onboarding
├── plugin/
│   ├── ApexForge.server.lua       Studio plugin source (audit, greybox, FX lab, style, harden)
│   └── dist/Apex.rbxmx            prebuilt plugin, ready to drop into Studio's Plugins folder
├── scripts/
│   ├── build_plugin.mjs           package and install the Studio plugin
│   ├── verify_bundle.mjs          validate files, links, agents, JSON, Luau, Roblox API
│   ├── fetch_api_dump.mjs         download the API dump used for API-grounding checks
│   ├── check_luau.mjs             compile every Luau file and fenced lua/luau block
│   ├── test_patterns.mjs          run every tests/*.spec.luau with the Luau CLI
│   └── package_skill.mjs          build the distributable .skill archive
├── tests/
│   ├── harness.luau               assertion helper shared by the runtime specs
│   ├── ComboMachine.spec.luau     phases, buffering, cancel window, long frames
│   ├── Inventory.spec.luau        stacking, uids, atomic moves, request replay, restore
│   ├── LootRoller.spec.luau       weights, quantities, pity, RNG fail-closed, odds
│   ├── ObjectPool.spec.luau       capacity, LIFO reuse, reset failures, clear, destroy
│   ├── OnboardingDirector.spec.luau  steps, clamping, skip, restore
│   ├── QuestLog.spec.luau         prerequisites, events, repeatables, restore
│   ├── RateLimiter.spec.luau      token bucket, refill, eviction, clocks
│   └── WaveDirector.spec.luau     waves, intermissions, clocks, restore
└── evals/                         twenty-nine prompts + rubric for regression testing
```

---

## Prompt v5: what is inside

[`prompt/APEX_PROMPT.md`](prompt/APEX_PROMPT.md) is the complete operating manual for an AI that decides, designs, builds, secures, tests, and ships Roblox games — art direction, production engineering, design disciplines, and how to behave as a tool-using coding agent.

### What is inside

| Part | Contents |
|---|---|
| **Quick Card + Core 50** | The ten-line summary and 50 non-negotiables — read first, never skipped |
| **§0 Router** | A request-to-section lookup table, including a "the user says… → go here" routing table |
| **§1–§4** | Identity and mission · operating protocol (agent rules, safety, evidence ladder, tool/task protocol, question policy, response rules) · truth system and 60-second API verification · the core loop and fast paths |
| **§5–§6** | The 12-line contract with filled art and engineering examples · movement, combat, economy, data-budget, and bandwidth math with worked checks |
| **§7 Law tables** | Engine laws, Luau/runtime laws, security laws, data laws, budget defaults, DataStore error-code handling table, what an exploiter can and cannot do, engine gotchas |
| **§8 Teardown** | Reference Spec Card protocol and a worked corridor example |
| **§9 Disciplines** | Maps · voxel worlds · 3D and Blender · micro-scale models · creatures and pets · animation · VFX · lighting · 2D art and thumbnails · UI · HUD · audio · onboarding and the first session · game feel, controls, and camera · combat design · economy and monetization · accessibility, input parity, and localization |
| **§10 Engineering** | Service model · architecture · Luau code standard · networking · character systems · data, economy, and persistence · security checklist · performance · toolchain · testing and debugging · shipping and telemetry · **verified API ledger** · **recipes A–L** · **failure library** · complete starter skeleton with a unit test · ten genre blueprints · sixteen task playbooks · code-review severity P0–P3 |
| **§11–§13** | Build sheets and definition of done · anchored art and engineering rubrics · anti-slop, anti-hallucination, and stale Roblox knowledge lists |
| **§14–§17** | Output formats (design, build, debug, review, explain, plus a filled short-code-task example) · slash modes · vague-request policy · pre-send gates and a twelve-question self-test with answers |
| **§18–§20** | The signature look · the standalone short form · the glossary |

### Recipes A–L (code patterns, all `--!strict`)

| # | Pattern | # | Pattern |
|---|---|---|---|
| A | Token-bucket rate limiter | G | Session-locked profile store (lock, load retries, autosave, lock renewal, `BindToClose` flush, release) |
| B | Server-side hitscan validation | H | Idempotent purchase grant (`ProcessReceipt`, receipt recorded in the same profile write as the grant) |
| C | Connection cleanup | I | Character lifecycle (separate player-level and character-level connection tables) |
| D | Leaderstats (display only) | J | Cross-platform action binding + glyph switching (`ContextActionService`, `LastInputTypeChanged`) |
| E | Streaming-region preload | K | Teleport flow (save → `TeleportOptions:SetTeleportData` → `TeleportAsync` → validate `GetJoinData`) |
| F | DataStore session checklist | L | v1 → v2 migration as a pure function, with its Jest Lua spec |

### What v5 added over v4

- **Master Edition reading protocol** — Tier 0 Quick Card + Core 50, Tier 1 §19 Short Form, Tier 2 full reference.
- **Core 50** — ten new non-negotiables: extend existing patterns, state owner/lifetime/cleanup, atomic logged currency flows, clamp before allocating, no client-writable gameplay truth, loops need cancel and failure paths, pure logic ships tested, comments explain why, mobile-first, zero-follow-up finish.
- **§2.6** — checklist tracking and context hygiene for agent sessions.
- **§9.13–§9.17** — onboarding and the first session, game feel/controls/camera, combat design, economy and monetization design, accessibility/input parity/localization.
- **§10.11** — verified API ledger extended with input, safe-area, purchase, teleport, pathfinding, and policy APIs.
- **§10.12 G–L** — six production recipes: profile store, receipt handler, character lifecycle, cross-platform input, teleport flow, pure migration with spec.
- **§14.7** — a filled end-to-end worked example for a short code task (daily reward exploit fix).
- **§15 / §17.1 / §19 / §20** — new slash modes (`/onboard`, `/feel`, `/combat`, `/economy`, `/a11y`, `/eval`), self-test expanded to twelve questions, short form updated, glossary expanded.

### Accuracy

- Engine laws, limits, error codes, and API names in the prompt were audited against the official Roblox Creator Hub documentation (December 2026). Roblox docs win when they disagree — verify changed caps and new APIs before relying on them.
- Number and API claims carry a tier: `LAW` (engine/official fact), `MEASURED` (read from source), `HEURISTIC` (a default that works), `TUNE` (must be tested on target hardware).
- Unknown APIs are written `VERIFY API: <name>`; unknown values are written `TUNE — verify in Studio`. Nothing is invented to fill a gap.

Full usage notes, install patterns, and the relationship between the prompt and the skill are in [`prompt/README.md`](prompt/README.md). Version history is in [`CHANGELOG.md`](CHANGELOG.md).

---

## The skill: what is inside

`SKILL.md` is the workflow Claude follows. It frames the genre, camera, platform, core verb, hero moment, and performance ceiling; writes an **Art Direction Contract**; names three references and one anti-reference; blockouts at correct scale; works in pass order (silhouette → value → color → material → light → FX → animation → juice); runs the **slop audit**; tests on the real camera and target device; and ships the artifact plus a spec that can be rebuilt from.

### Specialist agent team

`agents/` holds **45 specialist role prompts** plus a roster, preset pods, a routing matrix, and a shared handoff envelope in [`agents/README.md`](agents/README.md). Each file is a complete reviewing or making role: mission, invocation rules, method, deliverable contract, hard fails, and named handoffs.

Use the smallest pod that covers the risk: one lead plus one critic for a single asset, clip, effect, screen, or spec; 3–5 for a focused system; typically 8–12 core owners, up to 14 when the slice genuinely spans combat, VFX, UI, audio, and world art. Never spawn the whole roster to look thorough. If your environment runs subagents, use the agent file as the specialist prompt; if not, adopt the role directly. Every handoff returns `VERDICT`, `EVIDENCE`, `DECISIONS`, `ARTIFACT`, `HANDOFFS`, and `UNTESTED`.

### References

`references/` holds 37 self-contained reference files (`00-art-direction.md` through `36-narrative-quests-and-onboarding.md`) plus 8 copy-ready recipe files. `SKILL.md` maps each task to the one or two files it needs. Start with `00-art-direction.md` for any full scene; read `15-production-and-scope.md` first for a full game and cut scope before making art; read `18-platform-limits.md` before any asset upload.

### Production patterns

`patterns/` contains nineteen dependency-free Luau modules that encode the contracts in the references: `ComboMachine`, `HitValidator`, `ImpactFX`, `CameraShake`, `CameraBoom`, `ObjectPool`, `UIButton`, `PetFollower`, `SpriteAnimator`, `DamageNumbers`, `VoxelDebris`, `CooldownButton`, `SoundKit`, `LootRoller`, `RateLimiter`, `Inventory`, `QuestLog`, `WaveDirector`, and `OnboardingDirector`.

They are starting points, not a framework. Read [`patterns/README.md`](patterns/README.md) for install paths, server/client boundaries, and the test protocol. The five server-side state modules (`RateLimiter`, `Inventory`, `QuestLog`, `WaveDirector`, `OnboardingDirector`) are deliberately in-memory models: your service still owns remotes, profiles, persistence, session locks, and receipts.

The eight pure-Luau modules (`ComboMachine`, `LootRoller`, `RateLimiter`, `Inventory`, `ObjectPool`, `QuestLog`, `WaveDirector`, and `OnboardingDirector`) have executable runtime specs in `tests/`, run by `scripts/test_patterns.mjs` with the official Luau CLI; see [Pattern runtime tests](#pattern-runtime-tests). The other eleven depend on Roblox instances, services, or schedulers and are checked statically plus by the Studio protocol in `patterns/README.md`.

### Templates and palettes

`assets/templates/` contains twenty-seven fill-in specs: art bible, animation, VFX, map, micro-map, model, UI, HUD, combat, audio, camera, lighting, production, pet, item, sprite, voxel, artifact, systems, quest, economy, network contract, monetization, accessibility, boss, live-ops event, and narrative/onboarding. `assets/palettes.json` holds six palettes and five lighting presets.

### The Studio plugin

`plugin/ApexForge.server.lua` is a dependency-free Studio plugin that adds an **Apex** toolbar:

| Tool | What it does |
|---|---|
| **Audit** | Scans the open place for part/material/light/particle/sound/overdraw risks and scores it 0–100. Selects the offenders. |
| **Greybox** | Builds a correctly scaled 128×128 arena with four spawns, lanes, ramps, cover, and high ground. |
| **FX Lab** | Drops tuned impact, slash, explosion, pickup, aura, and dash effects at the camera focus or selected part. |
| **Stress test** | Spawns ten impacts at once to expose the frame-time cost. |
| **Style** | Applies complete lighting, atmosphere, bloom, color-correction, and sun-ray presets. |
| **Align 4** | Snaps selected parts and models to a 4-stud grid. |
| **Measure** | Reports size in studs, meters, and avatar-height ratio. |
| **Harden** | Turns decorative selection into non-query, non-touch, shadowless, massless geometry. |

Install either by copying `plugin/dist/Apex.rbxmx` into your Roblox Plugins folder, or from source (the `--install` shortcut copies it to `%LOCALAPPDATA%\Roblox\Plugins` on Windows and `~/Documents/Roblox/Plugins` on macOS; on other platforms pass `--out path/to/Apex.rbxmx` and copy it into your Plugins folder):

```powershell
node scripts/build_plugin.mjs --install
```

Then restart Studio (or **Plugins → Reload Plugins**) and click **Apex** in the toolbar. Every editing action creates an undo waypoint, so `Ctrl+Z` works. The plugin never deletes existing geometry.

### Evals

`evals/` contains twenty-nine realistic prompts, a shared rubric (`evals/rubric.json`), and pass criteria. Use them as regression tests after editing a reference, a recipe, a pattern, an agent, or the plugin:

1. Read [`evals/README.md`](evals/README.md).
2. Run a case prompt with the skill loaded.
3. Score the result with the rubric.
4. A case passes at an Apex Score of **85+** with no hard fails.

---

## Validate the bundle

All scripts are dependency-free Node 20+ scripts, and each accepts `--help` or `-h` for usage. Usage errors exit with code 2; verification failures exit with code 1. `package.json` exposes shortcuts: `npm run verify`, `npm run verify:api`, `npm run syntax`, `npm run test:patterns`, `npm run package:skill`, `npm run build:plugin`, and `npm run install:plugin`.

### Bundle and content checks

```powershell
node scripts/verify_bundle.mjs
```

The verifier checks required files, frontmatter, relative markdown links and heading anchors, backticked bundle paths, agent roster names/handoffs/depth, template structure, eval sections, pattern documentation, JSON assets, placeholder text, and closed code fences. It requires every tracked file under `agents/`, `references/`, `patterns/`, `assets/templates/`, `evals/`, `scripts/`, and `tests/` to be listed in its `required` set. It also checks delimiter and block balance in every `.luau` and `.lua` file and fails if a pattern uses `Instance.new` after its constructor (hot-path allocation).

### Roblox API grounding

Fetch the current API dump, then run the same verifier. With a dump present at `.forge/api-dump.json`, the verifier checks that every class, service, enum, and emitter property used by the plugin and the Luau patterns exists in the current Roblox API, that every `Class.member`, `Enum.item`, and `apex-*` agent name cited in markdown resolves, and that classes and services used in markdown code blocks are real.

```powershell
node scripts/fetch_api_dump.mjs      # community mirror -> .forge/api-dump.json (gitignored)
node scripts/verify_bundle.mjs       # full checks, including API grounding
```

`npm run verify:api` runs both commands in sequence. `--dump path/to/api-dump.json` points the verifier at a different file; a missing or malformed `--dump` file fails verification. Without the default dump, API grounding is reported as skipped with warnings rather than passed. `fetch_api_dump.mjs` makes up to three attempts (two retries with backoff) for network failures, body read failures, timeouts, and HTTP 408/429/5xx responses, and writes nothing unless the download parses with non-empty `Classes` and `Enums` arrays.

### Luau syntax

`scripts/check_luau.mjs` compiles every `.luau` and `.lua` file and every fenced `lua` or `luau` block in the markdown with the official Luau CLI (`luau-compile --null`). It proves syntax only; it does not type-check Roblox APIs or execute code. Put `luau-compile` on `PATH`, or pass its location:

```powershell
node scripts/check_luau.mjs --compiler path/to/luau-compile
```

### Pattern runtime tests

`scripts/test_patterns.mjs` executes every `tests/*.spec.luau` with the official Luau CLI (`luau`, not `luau-compile`) and requires each spec to exit 0 with one `PASS  <Name> (<N> checks)` line whose name matches the file and whose count is above zero. A failing assertion, an error, a timeout (30 s per spec), stderr output, a missing or duplicate marker, or a non-zero exit fails the run. Put `luau` on `PATH`, or pass its location (or set `LUAU`):

```powershell
node scripts/test_patterns.mjs --luau path/to/luau
```

The specs exercise real Luau for the eight pure-Luau pattern modules:

| Spec | Module | Contract exercised |
|---|---|---|
| `tests/ComboMachine.spec.luau` | `ComboMachine` | phase order on long frames, buffered presses and cancel window, one-step-per-update, cancel/reset, callback reentrancy |
| `tests/Inventory.spec.luau` | `Inventory` | construction validation, first-fit stacking, unique uids, atomic add/remove/move, `uid_conflict`, uid adoption, `requestId` replay, strict restore, `onChanged` |
| `tests/LootRoller.spec.luau` | `LootRoller` | table validation, weighted boundaries, integer quantities, RNG fail-closed, pity, published odds, `rollMany`, `destroy` |
| `tests/ObjectPool.spec.luau` | `ObjectPool` | constructor validation, lazy bounded factory, capacity `nil`, LIFO reuse, idempotent release, throwing reset/factory recovery, `clear(true)` Instance destruction |
| `tests/OnboardingDirector.spec.luau` | `OnboardingDirector` | step validation, start/record/skip/reset, one-step clamping, hint keys, `allowSkip`, strict restore |
| `tests/QuestLog.spec.luau` | `QuestLog` | definition and prerequisite cycles, status flow, clamped event progress, repeatables, notifications, strict restore |
| `tests/RateLimiter.spec.luau` | `RateLimiter` | atomic consumption, continuous refill, denial without spend, LRU eviction, clock rollback/failure, reset/clear, `destroy` |
| `tests/WaveDirector.spec.luau` | `WaveDirector` | wave validation, intermission timing (custom/default/zero), monotonic clamping, clock failure, spawn copies, strict restore |

These tests run the pure modules on the Luau CLI; they do not load Roblox instances, services, or schedulers, so the other eleven patterns and every in-engine integration still need the Studio checks in [`patterns/README.md`](patterns/README.md).

### Packaging and plugin

```powershell
node scripts/package_skill.mjs           # writes dist/roblox-apex.skill (SKILL.md at the archive root)
node scripts/build_plugin.mjs            # writes plugin/dist/Apex.rbxmx
node scripts/build_plugin.mjs --install  # also copies it into the Roblox Plugins folder (Windows/macOS)
```

### Checked at the v5.0.0 release (2026-12-23)

| Check | Result |
|---|---|
| Bundle verifier with a fresh Roblox API dump | 0 failures, 0 warnings |
| Luau syntax with the Luau 0.751 CLI | 29 Luau files and 64 fenced lua/luau blocks compile, 0 failures |
| Pattern runtime specs with the Luau 0.751 CLI | 8 specs, 2,294 runtime checks passed, 0 failures |
| Studio plugin build | output is byte-identical to the committed `plugin/dist/Apex.rbxmx` |
| Skill archive | `.skill` archive builds with `SKILL.md` at its root; `prompt/`, `tests/`, and `scripts/` are included; `plugin/dist/`, dot-directories, and previous `.skill`/`.zip` archives are excluded |

Roblox updates its API continuously. Re-run the fetch and verifier before relying on the API ledger for a new project. CI ([`.github/workflows/verify.yml`](.github/workflows/verify.yml)) defines two jobs on every push and pull request: **verify** checks out the repository into a `roblox-apex/` subdirectory so the skill-folder check matches the frontmatter name regardless of how the GitHub repository name is capitalized, runs on Node 20 and 22, fetches the current API dump, executes the bundle verifier with API grounding, builds and uploads the `.skill` archive as per-Node workflow artifacts (`roblox-apex_skill_node_20` and `roblox-apex_skill_node_22`), builds the plugin, and confirms the prebuilt `.rbxmx` is current; **syntax** downloads the Luau 0.751 CLI, compiles every file and fenced block with `scripts/check_luau.mjs`, and runs the eight pattern specs with `scripts/test_patterns.mjs`.

---

## Design principles

- **Every visible thing has a job:** gameplay, story, readability, or feel. If it has none, delete it.
- **Specificity beats volume.** One correctly tuned effect is worth ten generic bursts.
- **Evidence beats adjectives.** "Neon cyberpunk" is not art direction; a palette, a shape language, and a reference are.
- **Measure before decorating.** A symptom without a reproduction is a guess.
- **Contrast is quality.** If everything glows, nothing glows.
- **Show the constraint.** Studs, frames, particle counts, and frame budgets are part of the design.
- **Server decides, client presents.** Every remote is validated; no client-writable gameplay truth.
- **Never claim a test you did not run.** State assumptions and what still needs a human eye.

## Limits

The skill and prompt do not publish assets, import meshes, or run playtests. They cannot hear your audio mix or see your monitor's color calibration. They write the contract, the spec, the Luau, the blockout, the audit, and the failure list — and they say what could not be verified instead of pretending.

No Luau interpreter is bundled. `scripts/verify_bundle.mjs` checks structure, API names when a dump is supplied, bundle consistency, relative links, heading anchors, and required files. `scripts/check_luau.mjs` compiles every Luau file and fenced lua/luau block with the official Luau CLI when you provide it, which proves syntax. `scripts/test_patterns.mjs` executes the eight pure-Luau module specs in `tests/` on the same CLI, which proves those contracts on the CLI's runtime — not Roblox instances, DataStore, replication, rendering, or any live game. The remaining eleven patterns, the Studio plugin, and the full game still need a Studio run on the lowest target device before trusting any claim.

Roblox is a moving target. Re-run the verifier after a Studio update, and check the official Creator Hub documentation when the prompt and the docs disagree.

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md). In short: run the verifier, keep truth tiers honest, never invent an API or a test, and update the required-file list in `scripts/verify_bundle.mjs` when you add a tracked file.

## License

MIT — see [`LICENSE`](LICENSE). Use it, fork it, ship games with it.
