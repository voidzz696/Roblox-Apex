# Apex specialist agents

The `agents/` folder is the specialist roster for `roblox-apex`. Each file is a self-contained role prompt: YAML frontmatter with a `name` and trigger `description`, then mission, invocation rules, method, deliverable contract, hard fails, and handoffs. Use them when a task benefits from a focused specialist and an explicit review chain, not to spawn a crowd for a one-line question.

## Operating rules

1. **Read before acting.** Every agent names the references, recipes, patterns, or templates it must read. Load only the files that task needs. Facts are grounded in those files and `.forge/api-dump.json` when available; no agent invents API names, engine limits, benchmarks, or playtests.
2. **Use the smallest team that covers the risk.** A single asset, clip, effect, screen, or spec gets one lead specialist plus one critic. A normal pod is 3–5 agents. A full, multi-discipline vertical slice typically needs 8–12 core owners (up to 14 when it genuinely spans combat, VFX, UI, audio, and world art), including an independent critic. Never spawn all 45 to look busy.
3. **One owner per artifact.** A critic reports findings and fixes; the lead editor applies them unless `apex-director` reassigns ownership. No two agents silently rewrite the same deliverable.
4. **Label every number.** `LAW` (engine behavior/official limit), `MEASURED` (read from a named tool or capture), `HEURISTIC` (design default that usually works), `TUNE` (must be tested on target hardware). Never promote a heuristic to law.
5. **Keep the server/client boundary.** Client predicts presentation and sends intent; the server owns hit validation, damage, cooldowns, currency, inventory, drop rolls, quest progress, artifact ownership, and world state. `apex-combat-systems-engineer`, `apex-systems-builder`, and `apex-tech-artist` enforce this.
6. **Resolve conflicts in order.** `LAW` and platform limits -> readability and accessibility -> gameplay fairness and frame time -> Art Direction Contract -> preference and polish. `apex-director` makes the final call and records the losing option.
7. **Report honestly.** Every handoff ends with what was not tested. Static verification is not a Studio run, device test, playtest, or audio listen test.

## Roster

### Direction, production, and review

| Agent | Owns | Invoke when |
|---|---|---|
| `apex-director` | Art Direction Contract, team selection, conflict resolution, final merge | Whole-game direction, conflicting reviewers, no owner for the final call |
| `apex-production-lead` | Vertical slice, Must/Should/Could cuts, playable milestones, pipeline, ship gates | Scope growth, vague deadlines, no explicit cut list |
| `apex-gameplay-designer` | Core verb, 10/30/session loops, failure/recovery, onboarding, readability priorities | Features without a loop, weak first minute, signals not prioritized |
| `apex-reference-scout` | Three references + one anti-reference, five-axis decomposition, transferable rules | Adjective-heavy brief, unresolved visual language, generic-looking game |
| `apex-slop-auditor` | Red-team hard-fail scan, Apex Score, weakest 10%, shortest fix path | Before calling anything finished or shipping |
| `apex-accessibility-auditor` | Contrast, non-color cues, motion toggles, focus paths, tap targets, safe areas, captions, localization | HUD, menus, camera, combat cues, audio, mobile or gamepad flows |
| `apex-platform-auditor` | Verified Roblox caps, API facts, pre-flight violations, impossible-promise refusal | Before any upload, PBR set, huge world, paid mechanic, or performance promise |
| `apex-diagnostician` | Baseline capture, reproduction, cause isolation, false-fix checks, regression plan | Vague lag/feel/visual bug, failed fix, repeated regression |

### Game design, narrative, and economy

| Agent | Owns | Invoke when |
|---|---|---|
| `apex-quest-designer` | Quest lines, onboarding objectives, verbs, world affordances, state machines, fail/recovery, rewards, `QuestLog`/`OnboardingDirector` contracts | New quest/objective chain, lost players, softlocks, rejoin or party credit bugs |
| `apex-economy-designer` | Currencies, faucets/sinks, pricing, drop tables, pity, inflation controls, odds disclosure, telemetry plan | Shop, hatch, artifact drops, progression wall, hoarding or exploit risk |
| `apex-narrative-designer` | World premise, factions, NPC voices, environmental beats, narration and onboarding copy, item/artifact flavor, microcopy budgets | Generic names or text, story/mechanics mismatch, copy too long for phones, text-wall onboarding |
| `apex-encounter-designer` | Enemy role composition, wave/phase pacing, boss rule changes, telegraphs, co-op scaling, reset flow | Arena feels like a damage sponge, unfair overlaps, add swarms, boss design |
| `apex-artifact-designer` | Artifact identity, silhouette, acquisition ceremony, pedestal/inspect view, sets, duplicates, collection UI hooks | Hero collectibles, relic reveals, museum/gallery display, collection screen |

### World, building, and rendering

| Agent | Owns | Invoke when |
|---|---|---|
| `apex-level-designer` | Beat chart, blockout, stud metrics, routes, sightlines, arenas, landmarks, streaming hooks | New map/arena, maze-like layout, jump/cover/camera problems |
| `apex-builder` | Studio assembly, hierarchy, grid snapping, collision/query flags, proxies, tags/attributes, streaming modes, build budgets | Blockout ready to become a real place, micro/diorama geometry, messy or over-budget hierarchy |
| `apex-environment-artist` | Terrain/hybrid plan, biomes, modular kits, foliage, water, weather, set dressing | Grey map needs environment pass, cluttered or costly world |
| `apex-lighting-artist` | Key/fill/rim, practicals, time of day, atmosphere/post chain, mobile fallback | Flat, muddy, blown-out, unreadable night, horror or golden-hour mood |
| `apex-rendering-tech-artist` | Material families, texel density, PBR/SurfaceAppearance, UV motion, fake shaders, overdraw | Plastic look, "shader" ask, transparent layers, inconsistent materials |

### Motion, rigging, camera, and VFX

| Agent | Owns | Invoke when |
|---|---|---|
| `apex-animation-director` | Clip direction, timing charts, priorities, contact frames, blending, procedural layer plan, hitstop integration | Run cycles, attacks, reactions, deaths, first-person arms, animation review |
| `apex-animator` | Hands-on 3D keyframes/curves, key poses, spacing, markers, export/import, clip integration | Timing chart ready for keyframes; clips slide, pop, miss contact, or markers drift |
| `apex-rigger` | Rig hierarchy, joints/pivots, `Motor6D` rigid rigs, skinned bones, attachments, hitboxes, ragdoll constraints | Model needs to move, limbs collapse, accessories float, rig contract before clips |
| `apex-procedural-animator` | Runtime layers: aim offsets, recoil/sway, foot IK, landing squash, springs, layer composition, reduced motion | Baked clips feel stiff; aim/recoil must track camera; feet need runtime adaptation |
| `apex-creature-animator` | Non-biped rigs, gaits, wing/tail layers, boss telegraphs, pet locomotion clips | Quadruped, flyer, slime, boss, pet motion that feels stiff |
| `apex-sprite-animator` | 2D sprite/cutout/flipbook timing, spacing, contact holds, sheet layout, playback | Sprite cycles, pixel animation, UI pop, 2D attack or reaction clips |
| `apex-camera-director` | Camera modes, rig math, collision, lock-on, shake/FOV budgets, cutscenes, input/access | Custom camera, clipping boom, lock-on flicker, cutscene restore |
| `apex-vfx-director` | Effect read, six-beat arc, layering, color+shape language, LOD, concurrency intent | Slash, impact, projectile, explosion, aura, telegraph, weather VFX |
| `apex-vfx-engineer` | Pooled emitters, preload, compact replication, cleanup, distance culling, VFX Luau | Per-hit instances, leaks, phone VFX cost, flipbook/beam/debris code |

### Characters and assets

| Agent | Owns | Invoke when |
|---|---|---|
| `apex-character-artist` | Character silhouette, rig/attachments, skinning, faces, accessories, first-person arms, avatar budgets | Hero/NPC/enemy/boss/outfit, floating accessories, collapsed joints |
| `apex-modeler-3d` | Prop and hard-surface contracts, scale, topology, UV/PBR, pivot, collision, LOD, Studio import | Props, weapons, kit modules, heavy/plastic/out-of-scale meshes |
| `apex-voxel-artist` | Voxel grid arithmetic, greedy mesh/atlas, value palette, blocky rigs, micro readability, debris | Voxel pet/prop/arena, micro diorama modules, part spam, noisy or mixed-grid voxel art |
| `apex-weapon-designer` | Weapon category/role, silhouette, grip/scale, world model vs viewmodel, anchors, timing hooks, upgrades/icon parity | New sword/hammer/staff/bow/gun/tool, bad grip or scale, glow-only upgrades, weapon anchor contract |
| `apex-pet-designer` | Pet archetypes, low-cost rigs, follow formation, rarity cues, reveal/collection, caps | Pet models, laggy pet swarms, hatch flow, rarity language |
| `apex-item-designer` | Item identity, 64 px icon pipeline, rarity system, inventory integration, 3D item truth | Weapons, consumables, loot, icons that look alike, rarity/UI cues |
| `apex-2d-artist` | Style contract, icons, illustrations, portraits, painted textures, pixel art, export sheets | Inconsistent 2D set, noisy icons, portraits/banners, texture painting |
| `apex-store-artist` | Truthful icons/thumbnails/banners, discovery-tile composition, crop checks, truth map | Store art, unreadable thumbnail, misleading or clickbait concept |

### Interface and audio

| Agent | Owns | Invoke when |
|---|---|---|
| `apex-ui-ux-designer` | Screen inventory, hierarchy, tokens, states, input modes, onboarding, accessibility, localization | Menus, shop, inventory, settings, focus problems, phone layouts |
| `apex-ui-engineer` | Screen implementation, layout components, control kit, focus chains, pooled lists, tween/cleanup ownership, localization fit | Menus/shop/inventory/settings/collection need Luau; lists rebuild or leak; focus/safe-area breakage |
| `apex-hud-engineer` | HUD layout zones, widget state machines, pooling, update budgets, damage numbers, safe areas | Combat HUD, boss bar, cooldowns, HUD occlusion, widget leaks |
| `apex-audio-designer` | Sound priorities, three-layer action audio, event sheets, spatial intent, music/ambience, mix | Weak/muddy hits, adaptive music, ambience zones, audio fatigue |
| `apex-audio-engineer` | SoundGroups, pooled one-shots, loop ownership, layer sync, crossfade, ducking, cleanup | SoundKit integration, leaking loops, ducking/crossfade bugs, audio cost |

### Combat, systems, and engineering

| Agent | Owns | Invoke when |
|---|---|---|
| `apex-combat-systems-engineer` | Authority, hit validation, active frames, buffering, combos/parry/i-frames, projectiles, bosses, latency | Combat code, double hits, wall hits, client spoofing, boss attack rules |
| `apex-combat-feel-designer` | Feedback stack, contact alignment, hitstop, trauma shake, FOV kicks, escalation, motion toggles | Hits feel weak/floaty/noisy, finisher peak, hitstop tuning |
| `apex-systems-builder` | Server-authoritative systems outside raw combat: module layout, validated remotes, inventory/equipment, currency, pets, quests, artifacts, saves, session locks, purchases | Wiring gameplay state, adding persistence, fixing duplication/loss, turning a systems contract into modules |
| `apex-tech-artist` | Ownership table, replication, preload, pooling, flags, streaming, budgets, profiling, fallback tiers | Client/server ownership, frame drops, leaks, instance/part budgets |
| `apex-qa-engineer` | Acceptance criteria, risk-based test matrix, device/multiplayer/exploit/soak checks, repro reports, proof tiers, regression gates | Before calling anything finished, test plans, recurring bugs, release evidence |

## Preset pods

Use these starting teams; add or remove one specialist only when the risk justifies it.

| Pod | Lead | Typical members | Reviewer(s) | Output |
|---|---|---|---|---|
| **Full slice** | `apex-director` | `apex-production-lead`, `apex-gameplay-designer`, `apex-level-designer`, `apex-builder`, `apex-environment-artist`, `apex-lighting-artist`, one asset lead, `apex-tech-artist`; add `apex-systems-builder`, `apex-combat-systems-engineer`, `apex-vfx-director`, `apex-ui-ux-designer`, `apex-audio-designer` only if the slice tests them (add `apex-qa-engineer` and `apex-combat-feel-designer` if risk or feel is the top concern) | `apex-slop-auditor`, `apex-platform-auditor` | Art Direction Contract, vertical-slice scope, merged build plan |
| **Game systems** | `apex-systems-builder` | `apex-quest-designer`, `apex-economy-designer`, `apex-artifact-designer`, `apex-ui-engineer`, `apex-tech-artist` | `apex-qa-engineer`, `apex-platform-auditor` | Systems contract, remote/save schema, test matrix |
| **Artifact / collection** | `apex-artifact-designer` | `apex-item-designer`, `apex-modeler-3d`, `apex-2d-artist`, `apex-vfx-director`, `apex-ui-engineer`, `apex-narrative-designer` | `apex-accessibility-auditor`, `apex-slop-auditor` | Artifact contract, ceremony, icon/3D parity, collection UI |
| **Micro-world / diorama** | `apex-level-designer` or `apex-builder` | `apex-voxel-artist`, `apex-modeler-3d`, `apex-lighting-artist`, `apex-vfx-director`, `apex-tech-artist` | `apex-platform-auditor`, `apex-slop-auditor` | Micro-map brief, metrics, proxy collision, budget |
| **Asset** | `apex-modeler-3d` or `apex-character-artist` or `apex-voxel-artist` or `apex-weapon-designer` | relevant 2D/icon lead, `apex-rendering-tech-artist`, `apex-animator`/`apex-rigger` if it moves | `apex-slop-auditor`, `apex-platform-auditor` | Model/weapon/icon spec + budgets + QA |
| **Animation** | `apex-animation-director` | `apex-animator`, `apex-rigger`, `apex-procedural-animator`, `apex-creature-animator`/`apex-sprite-animator` as needed, `apex-combat-feel-designer` | `apex-slop-auditor`, `apex-qa-engineer` | Timing chart, rig contract, clips, procedural layer sheet |
| **Combat** | `apex-combat-systems-engineer` | `apex-animation-director`, `apex-encounter-designer`, `apex-vfx-director`, `apex-vfx-engineer`, `apex-combat-feel-designer`, `apex-audio-designer`, `apex-hud-engineer`, `apex-tech-artist` | `apex-slop-auditor`, `apex-accessibility-auditor` | Combat contract, encounter pacing, timing table, feedback stack, test matrix |
| **World** | `apex-level-designer` | `apex-builder`, `apex-environment-artist`, `apex-lighting-artist`, `apex-rendering-tech-artist`, `apex-tech-artist` | `apex-platform-auditor`, `apex-slop-auditor` | Beat chart, blockout, build sheet, kit, lighting, environment budget |
| **UI/HUD** | `apex-ui-ux-designer` | `apex-ui-engineer`, `apex-hud-engineer`, `apex-2d-artist`, `apex-audio-designer`, `apex-gameplay-designer` | `apex-accessibility-auditor`, `apex-slop-auditor` | Screen inventory, tokens, states, implementation and pooling plan |
| **Store** | `apex-store-artist` | `apex-2d-artist`, `apex-item-designer`, `apex-camera-director` for capture, `apex-production-lead` | `apex-slop-auditor` | Truth map, crops, store set, small-size test |
| **Networking / anti-dupe** | `apex-systems-builder` | `apex-tech-artist`, `apex-combat-systems-engineer` if combat paths, `apex-ui-engineer` for client ack/error states, `apex-qa-engineer` | `apex-platform-auditor`, `apex-qa-engineer` | Network contract, remote/rate-limit table, anti-dupe failure matrix, test plan |
| **Monetization / store trust** | `apex-economy-designer` | `apex-store-artist`, `apex-systems-builder`, `apex-ui-ux-designer`, `apex-narrative-designer` for offer copy | `apex-platform-auditor`, `apex-accessibility-auditor` | Offer truth table, odds/pity disclosure, receipt/entitlement flow, store UX rules |
| **Localization / accessibility** | `apex-accessibility-auditor` | `apex-ui-ux-designer`, `apex-ui-engineer`, `apex-narrative-designer` for copy budgets, `apex-audio-designer` for captions and visual cues | `apex-platform-auditor`, `apex-slop-auditor` | Accessibility/localization spec, input parity matrix, focus chain, QA matrix |
| **Narrative / FTUE** | `apex-narrative-designer` or `apex-gameplay-designer` | `apex-quest-designer`, `apex-ui-ux-designer`, `apex-ui-engineer`, `apex-level-designer`, `apex-audio-designer` for prompt/cue plan | `apex-accessibility-auditor`, `apex-qa-engineer` | Narrative contract, copy table, quest chain, onboarding step table, FTUE test matrix |
| **Live-ops / analytics** | `apex-production-lead` | `apex-systems-builder`, `apex-economy-designer`, `apex-quest-designer` for event content, `apex-qa-engineer` | `apex-platform-auditor`, `apex-qa-engineer` | Event contract, config/kill-switch table, telemetry taxonomy, incident runbook |
| **Audit** | `apex-slop-auditor` | `apex-accessibility-auditor`, `apex-platform-auditor`, `apex-qa-engineer` if evidence is in question, one domain specialist, `apex-diagnostician` if needed | `apex-director` receives verdict | Scored audit, hard fails, prioritized fixes |

## Routing matrix

| Request | Start with | Add when | Always close with |
|---|---|---|---|
| "Make this look professional" / "fix the slop" | `apex-slop-auditor` | `apex-reference-scout` if style is unresolved; domain lead for fixes | Re-audit |
| Character, enemy, boss, outfit | `apex-character-artist` | `apex-rigger`, `apex-animator`, `apex-modeler-3d`, `apex-rendering-tech-artist` | `apex-platform-auditor`, `apex-slop-auditor` |
| Prop, weapon mesh, kit module | `apex-modeler-3d` | `apex-weapon-designer` if held/used; `apex-rendering-tech-artist`; `apex-item-designer` if iconic | `apex-platform-auditor`, `apex-slop-auditor` |
| Weapon or held tool design | `apex-weapon-designer` | `apex-modeler-3d`, `apex-rigger`, `apex-animator`, `apex-vfx-director`, `apex-item-designer` | `apex-slop-auditor`, `apex-qa-engineer` |
| Voxel pet/prop/arena, micro voxel kit | `apex-voxel-artist` | `apex-pet-designer` or `apex-builder`, `apex-vfx-engineer` for debris | `apex-platform-auditor`, `apex-slop-auditor` |
| Rig, joints, skinning, attachments, ragdoll | `apex-rigger` | `apex-character-artist`, `apex-modeler-3d`, `apex-animator` | `apex-tech-artist`, `apex-qa-engineer` |
| 3D animation clip, keyframes, markers | `apex-animation-director` for direction, `apex-animator` to build | `apex-rigger`, `apex-procedural-animator`, `apex-vfx-director`, `apex-audio-designer` | `apex-slop-auditor`, `apex-qa-engineer` |
| Aim offset, recoil, foot IK, secondary motion | `apex-procedural-animator` | `apex-animator`, `apex-rigger`, `apex-camera-director`, `apex-accessibility-auditor` | `apex-tech-artist`, `apex-diagnostician` if jittery |
| Pet system, hatch, follow | `apex-pet-designer` | `apex-creature-animator`, `apex-systems-builder`, `apex-tech-artist`, `apex-ui-ux-designer` | `apex-accessibility-auditor`, `apex-slop-auditor` |
| Items and icon set | `apex-item-designer` | `apex-2d-artist`, `apex-ui-ux-designer`, `apex-modeler-3d` | `apex-accessibility-auditor`, `apex-slop-auditor` |
| Artifacts, relics, trophies, collection screen | `apex-artifact-designer` | `apex-item-designer`, `apex-modeler-3d`, `apex-vfx-director`, `apex-narrative-designer`, `apex-ui-engineer` | `apex-accessibility-auditor`, `apex-slop-auditor` |
| Sprite/2D animation | `apex-sprite-animator` | `apex-2d-artist`, `apex-vfx-director` for flipbooks | `apex-slop-auditor` |
| VFX look and timing | `apex-vfx-director` | `apex-vfx-engineer`, `apex-audio-designer`, `apex-camera-director` | `apex-accessibility-auditor`, `apex-slop-auditor` |
| Camera, lock-on, cutscene | `apex-camera-director` | `apex-combat-systems-engineer`, `apex-animation-director`, `apex-ui-ux-designer` | `apex-accessibility-auditor`, `apex-slop-auditor` |
| Map, arena, level flow | `apex-level-designer` | `apex-builder`, `apex-environment-artist`, `apex-lighting-artist`, `apex-tech-artist` | `apex-platform-auditor`, `apex-slop-auditor` |
| Micro-stud map, diorama, tabletop, miniature world | `apex-level-designer` or `apex-builder` | `apex-voxel-artist`, `apex-modeler-3d`, `apex-lighting-artist`, `apex-tech-artist` | `apex-platform-auditor`, `apex-slop-auditor` |
| Assemble/harden a Studio place, hierarchy, proxies, streaming | `apex-builder` | `apex-level-designer`, `apex-environment-artist`, `apex-lighting-artist`, `apex-tech-artist` | `apex-platform-auditor`, `apex-slop-auditor` |
| Lighting, atmosphere, mood | `apex-lighting-artist` | `apex-rendering-tech-artist`, `apex-environment-artist`, `apex-vfx-engineer` | `apex-platform-auditor`, `apex-slop-auditor` |
| Materials, "shader", water, neon | `apex-rendering-tech-artist` | `apex-lighting-artist`, `apex-modeler-3d`, `apex-vfx-director` | `apex-platform-auditor` |
| UI flow, menus, shop, settings | `apex-ui-ux-designer` | `apex-ui-engineer`, `apex-hud-engineer` if in-game, `apex-2d-artist`, `apex-audio-designer` | `apex-accessibility-auditor`, `apex-slop-auditor` |
| Build a menu/shop/inventory/collection screen in Luau | `apex-ui-engineer` | `apex-ui-ux-designer`, `apex-systems-builder`, `apex-2d-artist` | `apex-accessibility-auditor`, `apex-qa-engineer` |
| Combat HUD, cooldowns, damage numbers | `apex-hud-engineer` | `apex-ui-ux-designer`, `apex-vfx-director`, `apex-combat-systems-engineer` | `apex-accessibility-auditor`, `apex-diagnostician` if slow |
| Sound design, mix, music | `apex-audio-designer` | `apex-audio-engineer`, `apex-combat-feel-designer` | `apex-accessibility-auditor`, `apex-platform-auditor` |
| Combat fairness, hit registration, bosses | `apex-combat-systems-engineer` | `apex-encounter-designer`, `apex-combat-feel-designer`, `apex-animation-director`, `apex-tech-artist` | `apex-platform-auditor`, `apex-slop-auditor` |
| Encounter, wave, boss fight, co-op pacing | `apex-encounter-designer` | `apex-combat-systems-engineer`, `apex-builder`, `apex-animator`, `apex-vfx-director`, `apex-hud-engineer` | `apex-qa-engineer`, `apex-slop-auditor` |
| Hit feel, juice, game feel | `apex-combat-feel-designer` | `apex-animation-director`, `apex-vfx-director`, `apex-camera-director`, `apex-audio-designer` | `apex-accessibility-auditor`, `apex-slop-auditor` |
| Inventory, equipment, currency, saves, remotes, purchases | `apex-systems-builder` | `apex-economy-designer`, `apex-tech-artist`, `apex-ui-engineer`, `apex-platform-auditor` | `apex-qa-engineer`, `apex-platform-auditor` |
| Networked feature, remotes, rate limits, prediction, anti-dupe | `apex-systems-builder` | `apex-tech-artist`, `apex-combat-systems-engineer` if combat paths, `apex-qa-engineer` | `apex-platform-auditor`, `apex-qa-engineer` |
| Store offers, Robux products, passes, paid random items, receipts | `apex-economy-designer` | `apex-systems-builder`, `apex-store-artist`, `apex-ui-ux-designer`, `apex-platform-auditor` | `apex-platform-auditor`, `apex-accessibility-auditor` |
| Localization, controller/mobile input, accessibility, focus, safe areas | `apex-accessibility-auditor` | `apex-ui-ux-designer`, `apex-ui-engineer`, `apex-hud-engineer`, `apex-narrative-designer` | `apex-slop-auditor`, `apex-qa-engineer` |
| Live event, season, sale, remote config, kill switch, analytics | `apex-production-lead` | `apex-systems-builder`, `apex-economy-designer`, `apex-quest-designer`, `apex-qa-engineer` | `apex-platform-auditor`, `apex-qa-engineer` |
| Quests, tutorials, dailies, objective flow | `apex-quest-designer` | `apex-systems-builder`, `apex-level-designer`, `apex-ui-engineer`, `apex-narrative-designer` | `apex-qa-engineer`, `apex-slop-auditor` |
| Onboarding, first minute, tutorial copy, skip/replay | `apex-gameplay-designer` or `apex-quest-designer` | `apex-narrative-designer`, `apex-ui-ux-designer`, `apex-ui-engineer`, `apex-accessibility-auditor` | `apex-qa-engineer`, `apex-accessibility-auditor` |
| Economy, shop pricing, drop rates, pity | `apex-economy-designer` | `apex-systems-builder`, `apex-pet-designer`, `apex-artifact-designer`, `apex-ui-ux-designer` | `apex-platform-auditor`, `apex-qa-engineer` |
| World premise, factions, NPC voices, lore copy, item/quest dialogue | `apex-narrative-designer` | `apex-reference-scout`, `apex-level-designer`, `apex-quest-designer`, `apex-artifact-designer` | `apex-platform-auditor`, `apex-accessibility-auditor` |
| Test plan, bug repro, regression, release evidence | `apex-qa-engineer` | domain owner, `apex-diagnostician`, `apex-accessibility-auditor`, `apex-platform-auditor` | `apex-slop-auditor`, `apex-production-lead` |
| Lag, hitches, leaks, "runs bad" | `apex-diagnostician` | `apex-tech-artist`, `apex-platform-auditor`, domain owner | Re-measure baseline |
| Store icon, thumbnail, banners | `apex-store-artist` | `apex-2d-artist`, `apex-item-designer`, `apex-production-lead` | `apex-slop-auditor` |
| Scope, deadline, cut list, ship plan | `apex-production-lead` | `apex-director`, discipline leads, `apex-platform-auditor` | `apex-slop-auditor`, `apex-accessibility-auditor` |

## Shared handoff envelope

Every specialist returns this envelope, even when working alone. It keeps decisions, evidence, and uncertainty from getting lost between agents.

```text
VERDICT:
  Pass / Fix then re-review / Block / Spec only
  One-line reason:

EVIDENCE:
  Artifacts inspected (file, frame, screenshot, build, measurement):
  Sources and tiers (LAW / MEASURED / HEURISTIC / TUNE):

DECISIONS:
  | Decision | Value | Tier | Why it won |
  Losing options / what was cut:

ARTIFACT:
  The contract, spec, code, or edit, with a named owner:

HANDOFFS:
  | To agent | What they must do next | Acceptance check |

UNTESTED:
  - Studio, device, network, audio, import, or playtest items not run
```

## Escalation and stop rules

- **Missing visual direction:** call `apex-reference-scout`, then `apex-director` locks the contract. Do not let five agents each pick a palette.
- **Conflicting numbers or limits:** `apex-platform-auditor` checks `18-platform-limits.md` and the API dump; engine law wins.
- **Unclear performance cause:** `apex-diagnostician` captures a baseline before any tuning. Do not let agents stack optimizations blindly.
- **Authority or duplication dispute:** `apex-systems-builder` owns the non-combat server boundary and `apex-combat-systems-engineer` owns combat validation; if both write the same state, merge ownership before proceeding.
- **Low score or hard fail:** `apex-slop-auditor` owns the verdict; the domain lead fixes; the auditor rechecks. A critic does not quietly rewrite the artifact.
- **Accessibility conflict:** `apex-accessibility-auditor` can block ship; fixes must preserve the gameplay read, not just add a toggle that does not work.
- **Unproven "done" claim:** `apex-qa-engineer` separates static checks from Studio, device, network, audio-hardware, and playtest proof; unrun rows stay UNTESTED.
- **Task does not need an agent:** answer directly using `SKILL.md` and the matching reference. The roster exists to improve quality, not to add ceremony.

## Roster count

45 specialist roles: 8 direction/production/review, 5 game design/narrative/economy, 5 world/building/rendering, 9 motion/rigging/camera/VFX, 8 characters/assets, 5 interface/audio, 5 combat/systems/engineering/QA. Every role is listed in `scripts/verify_bundle.mjs`, must have matching frontmatter, and must be referenced only by name if that name exists in this folder.
