# 23 — The slop field guide

Slop is not "bad art." Slop is a **default decision made without a job**. It has a name, a cause, and a fix. This guide exists so you can name the pattern in one line, fix the cause instead of the symptom, and re-test with a specific check.

> Use it after the pass order in `SKILL.md`, before the Apex Score. If a response contains one of these patterns and does not name and fix it, the audit is incomplete.

## How to use it

1. **Name the pattern.** "This is floaty run," not "the animation needs work."
2. **Find the cause.** Foot contact, priority, budget, hierarchy, contrast.
3. **Apply the fix.** The smallest change that removes the cause.
4. **Run the test.** A screenshot, a 0.25× playback, a frame-time capture, a 64 px shrink.

A fix that adds decoration is not a fix. A fix that changes the decision is.

## 1. Animation slop

| Pattern | Symptom | Real cause | Fix | Test |
|---|---|---|---|---|
| Floaty run | Feet slide; character glides | No contact phase, wrong stride | Plant the foot for the full contact; match stride to WalkSpeed | 0.25× side view, foot-lock |
| Wet-noodle arms | Limbs stop dead at the end | No overlap or follow-through | Let the hand/weapon lag 2–3 frames behind the shoulder | 0.25× playback |
| Everything at Action4 | Nothing can override anything | Priority stack collapsed | Use the lowest priority that solves the problem | Trigger a hit reaction mid-attack |
| Same timing every hit | Every attack has identical weight | Copy-pasted frame counts | Wind-up/contact/recovery ratios per weapon | Frame table diff |
| Statue idle | Character looks frozen | No breath, no weight shift | 1.2–2.4 s bob, 2–3° weight shift | 10 s loop recording |
| Transition pop | Pose snaps between clips | No fade or mismatched pose | 0.1–0.2 s fade; match the first/last pose | Record the transition |
| Root-motion fake | Limbs translate to fake movement | Moving joints instead of root | Move the root; animate the joints | Foot slide check |
| 60 fps clip in a 30 fps game | Wasted keys, heavier file | Wrong export convention | Author at 30 fps for character clips | Export inspector |
| Death flop | Body collapses in one frame | No collapse staging | Collapse → settle → hold | Side view, 1× |
| Emote spam | Emotes interrupt combat | No cancel priority | Cancel windows; lower priority than combat | Input test during attack |

## 2. VFX slop

| Pattern | Symptom | Real cause | Fix | Test |
|---|---|---|---|---|
| Particle soup | A wall of sparks with no read | No focal layer | 3 layers max: core, debris, linger | 150 px screenshot |
| One-frame pop | Effect appears and vanishes | No arc | Anticipation → impact → linger → dissipate | 0.25× playback |
| Rainbow burst | Every color at once | No palette role | Two colors plus one reserved accent | Grayscale |
| Telegraph eater | Attack warning hidden by VFX | Overdraw over the danger zone | Shrink, offset, or fade the effect near the telegraph | Gameplay camera |
| Per-hit allocation | Frame spikes on impact | `Instance.new` at the moment of impact | Pool parts and emitters | MicroProfiler |
| Bloom on everything | White mush, no focal point | No value plan | Reserve bloom for the hero surface | Toggle bloom |
| Trail on every limb | Overdraw, motion blur | Decoration instead of read | One trail per weapon or pet | Count transparent layers |
| Silent impact | Hit feels weak | No layered sound | Transient / body / tail at 0 / 20 / 80 ms | Phone speaker |

## 3. Map and level slop

| Pattern | Symptom | Real cause | Fix | Test |
|---|---|---|---|---|
| Hallway of props | Player walks forward, nothing decides | No beat chart | Spawn → decision → fight → reward → exit | Trace the path |
| Flat lighting | Everything has the same value | No key/fill plan | Three values: floor, wall, focal | Grayscale |
| Doorway scale error | Doors feel like mouse holes | No avatar reference | Build next to a 5-stud avatar | Walk through |
| Invisible walls | Player stops on nothing | Collision does not match visuals | Match collision to the visible surface | Traverse the edge |
| Landmark nowhere | Player gets lost | No sightline plan | Three landmarks visible from the path | Screenshot at spawn |
| Copy-paste modules | Every room is the same | No kit rhythm | Vary module height, damage, and light | Contact sheet |
| Dead space | Large empty areas | No affordance | Cut, shrink, or give it a job | Walk-time map |
| Streaming pop | Geometry appears late | No streaming plan | Set radius, model mode, and preload | Slow network test |

## 4. Model and material slop

| Pattern | Symptom | Real cause | Fix | Test |
|---|---|---|---|---|
| Beveled blob | Shape reads as a lump | No silhouette | Blockout in black first | Black render at 40 studs |
| 20k prop | Hero detail on a background asset | No budget | Split by material, bake detail, LOD | Triangle count |
| Texture wallpaper | Pattern repeats at the wrong scale | Wrong texel density | 64–128 px/stud; tile large surfaces | Close-up |
| Same grunge everywhere | Stone, cloth, and metal share dirt | No material story | Wear logic per family | Material board |
| Default Plastic everywhere | The scene looks untextured | No material choice | 3–6 families, each with a role | Screenshot |
| Wrong scale | Prop floats or dwarfs the avatar | No reference | Overlay the 5-stud avatar | Side-by-side |
| One material, five looks | Import fails or looks flat | Engine rule: one material per mesh | Split meshes or atlas | Import test |
| Floating accessory | Hat hovers over the head | Wrong attachment | Use real slot names | Equip test |

## 5. UI and 2D slop

| Pattern | Symptom | Real cause | Fix | Test |
|---|---|---|---|---|
| HUD vomit | Every corner is full | No hierarchy | One primary action per screen | 150 px shrink |
| Rainbow buttons | Nothing is primary | Accent used everywhere | One accent for the primary action | Grayscale |
| Tiny tap targets | Mobile players miss | Desktop-first sizes | 44 px minimum; 48 px preferred | Thumb test |
| Color-only state | Colorblind players fail | One channel | Shape + label + icon + sound | Colorblind simulation |
| No focus path | Gamepad users stuck | No `SelectionOrder` | Build the focus chain in visual order | Controller-only test |
| Text on busy art | Unreadable labels | No scrim | Solid panel or scrim behind text | Contrast check |
| Twelve fonts | The UI looks assembled | No type scale | Two families, four sizes | Type contact sheet |
| Static menu | Opening feels dead | No motion or states | 0.08–0.2 s transition + states | Record open/close |

## 6. Lighting and audio slop

| Pattern | Symptom | Real cause | Fix | Test |
|---|---|---|---|---|
| Neon everywhere | Nothing glows | No focal hierarchy | Reserve emissive for the hero surface | Grayscale |
| Pure black shadows | Detail disappears | No bounce | Ambient/fill; lift the shadow floor | Shadow detail |
| A shadow light per bulb | Frame time collapses | Too many shadow casters | 1–2 shadow lights; the rest fill | MicroProfiler |
| Post stack soup | The scene looks filtered | Effects added without order | Atmosphere → Bloom → ColorCorrection → SunRays → DOF | Toggle each |
| Music over cues | Player misses the hit | No ducking | Duck music 3 dB under gameplay cues | Phone speaker |
| One sound per action | Every hit feels the same | No layers | Transient / body / tail | Solo each layer |
| 3D loops everywhere | CPU and memory climb | No concurrency cap | Cap 3D loops; cull distant | Count active sounds |
| Accidental silence | Tension goes flat | No silence design | Plan where the game stops | Playtest |

## 7. Pet and item slop

| Pattern | Symptom | Real cause | Fix | Test |
|---|---|---|---|---|
| Humanoid per pet | Ten pets tank the hub | Physics and state per pet | `AnimationController` for cosmetics | 10-pet test |
| Pets stack | One visual blob | One follow target | Formation slots | Screenshot |
| Recolor = variant | Collection feels cheap | No silhouette or material change | Variant matrix | Lineup at 64 px |
| Rarity = border color | Colorblind players can't read tier | One channel | Frame shape + label + sound | Grayscale |
| Icon needs a paragraph | Player can't identify it | No silhouette | Shrink to 64 px and simplify | 64 px test |
| Legendary glow only | Rarity is a filter | Same mesh, bigger bloom | Change silhouette or material | Side-by-side |

## 8. Narrative, quest, and onboarding slop

Story and teaching fail in clichés as predictable as neon bloom. Name the pattern, then fix the decision.

| Pattern | Symptom | Real cause | Fix | Test |
|---|---|---|---|---|
| Lore dump at spawn | Players tap through or quit before acting | Story delivered as text wall instead of action | One spawn-frame cue + one verb prompt + environmental beat | Fresh tester takes first action <5 s; no modal |
| Chosen-one generic | World feels like every other RPG | No player role tied to the core verb | Rewrite fantasy as "you are the one who ___" with a concrete action | Player can repeat the goal in one sentence |
| Faction by tint | Two factions look the same | Color used as only identity | Distinct silhouette, material, and behavior cue | Grayscale + 40-stud read |
| Apostrophe soup | Names are unreadable or unlocalizable | Random fantasy letter strings | Sound rules + concrete nouns + pronunciation notes | Five people pronounce the name alike |
| Objective without affordance | Players walk past the goal | Quest text names a thing the world does not show | Match prompt, marker, prop, sound, and tracker to one location | First-time player finds target unaided |
| Counter without meaning | "Collect 50 pelts" feels like a chore | No teaching, twist, or payoff across the count | Make the count teach a verb or escalate pressure | Player can explain why the count exists |
| Tracker spam | HUD shows five goals, none primary | No objective priority | One active objective, max two secondary | Screenshot at 150 px has one clear next verb |
| Text-wall tutorial | Players skim and fail the verb | Teaching by paragraph | Prompt = icon + 1–3 word verb + input glyph + immediate feedback | Player performs verb without reading help |
| Unskippable ceremony | Players spam skip | Reveal/tutorial serves the designer, not the player | Skip from 0 s; replay in help/settings | Complete/hatch twice without frustration |
| Fake urgency | Players distrust events/shop | Copy invents scarcity or timers | Use only server-truth time/limits; remove hype | Compare copy against server config |
| Copy mechanics drift | Text promises what code does not do | Copy written without reading mechanics | Consistency pass against events and systems contract | Reviewer checks each claim against build |
| Unlocalizable copy | German/Russian text clips or fragments | Concatenated strings, idioms, no budgets | Keys + placeholders + char budgets + longest-locale test | Pseudo-localization and longest real locale |
| Phantom progress | Counter jumps or resets on rejoin | Client-side counting or duplicate events | Server events, capped targets, idempotent snapshot | Rejoin, death, duplicate-event test |
| Onboarding modal at spawn | First minute is reading, not playing | Onboarding treated as a notice | Start with safe action; teach by doing | Time to first input measured from join |

## 9. Systems, monetization, live-ops, and accessibility slop

| Pattern | Symptom | Real cause | Fix | Test |
|---|---|---|---|---|
| Client-trusted currency | Exploiters mint items/coins | Value decided on the client | Server validates intent and owns balances | Forged remote test changes nothing |
| Unbounded remote | Server memory grows / exploit spam | No rate limit or validation | Payload bounds, per-player token bucket, reason codes | Spam/malformed calls rejected without mutation |
| Double grant on replay | Rewards duplicate on retry/rejoin | No idempotency key or receipt | requestId/receipt cache + persist before ack | Replay + disconnect test |
| Item teleport | Inventory/quest state jumps between servers | Last-writer-wins without session lock | Session fencing or single-server ownership; conflict rule | Two-session test |
| Hidden odds | Players mistrust paid random items | Odds/pity not disclosed or differ from config | Generate disclosure from server table; show pity | Compare UI text to server config |
| Receipt before persist | Paid item lost or duplicated on failure | Acknowledging purchase before saving grant | Persist grant + receipt, then grant; retry-safe | Simulated persistence failure |
| Reset timers on rejoin | Limited offer becomes infinite or disappears | Timer derived from client clock or session start | Fixed UTC end from server clock; never reset | Rejoin and restart test |
| Fake discount / social proof | Short-term conversion, long-term distrust | Invented "was" price or fake buyers | Remove; show real price/history or nothing | Copy audit against catalog |
| Kill-switch-less event | Bad config cannot be stopped live | No remote switch/rollback | Server config version, kill switch, rollback owner | Toggle off; earned claims stay |
| Broadcast-as-truth grant | Cross-server race grants twice | Messaging hint treated as authority | Durable claim check on owning server | Two-server duplicate test |
| Unpooled UI list | Menu stutters or leaks on open/close | Rebuild hundreds of cells every frame/open | Virtualize/pool rows; disconnect connections | 100+ item open/close soak |
| Color-only state | Colorblind players miss stun/rarity/ready | One channel | Shape + icon + label + sound backup | Grayscale + sim |
| Tiny target / focus trap | Phone/gamepad players cannot act | Desktop-first sizing, no selection chain | ≥44 px targets, visible focus, safe initial focus, restore after modal | Touch/gamepad-only run |
| Caption-less cue | Deaf/muted players miss warnings | Audio-only telegraph | Visual + captions; sound-off still readable | Mute test |
| Shake with no off | Motion-sensitive players quit | No reduced-motion path | Toggle removes shake/bob/FOV kick; keep essential feedback | Toggle + reduced-motion run |
| Hard-coded English | Locales clip or show keys | Strings in scripts/art | Keyed strings, placeholders, pseudo-localization | Longest locale at phone width |
| Ellipsized verb | Player cannot tell what button does | Auto-truncate action label | Size button for text; never ellipsize verbs | Translated screenshot |

## 10. Naming a new pattern and scoring it

When a real failure is not in this guide, add it with the same four fields:

```text
Name:     two to four words, concrete ("Phantom Progress", not "UI issue")
Symptom:  what the player/reviewer observes
Cause:    the decision that created it (not "bad code")
Fix:      smallest change that removes the cause
Test:     observable check that fails on the old version and passes after
```

Then map it to the rubric so it changes a score instead of becoming an opinion:

| Pattern type | Primary rubric category | Hard fail? |
|---|---|---|
| Unreadable silhouette, palette noise, value collapse | Readability / Palette | No (score deduction) |
| Plastic default, floating props, wrong scale | Material / Modeling | Yes if no scale reference or default random palette |
| Floaty motion, contact missing, death flop | Animation | Yes if no contact frame or recovery |
| Burst with no arc, hitbox occlusion, per-hit allocation | VFX / Performance | Yes if no arc/timing/read or unmeasured performance claim |
| Hallway map, sightline loss, dead space | Level flow | Yes if no beat chart or sightline plan |
| Color-only state, no focus, tiny target, text-wall onboarding | UI/2D / Accessibility | Yes for listed accessibility and narrative/onboarding failures |
| Client-authoritative value, double grant, hidden odds | Specificity / Honesty (systems rubric) | Yes — value-bearing server-authority hard fails |
| Unmeasured FPS/playtest claim | Honesty | Yes |

**Severity for findings:** BLOCKER = core verb unplayable or value at risk (S1/S2); MAJOR = frequent friction or readability loss (S3); MINOR = rare polish (S4). A finding without a location, owner, and retest is a vibe, not an audit result.

## 11. The 10-minute audit

Run this before calling anything done:

1. Shrink the main screenshot to **150 px**. Does the focal point survive?
2. Desaturate it. Does the value plan survive?
3. Play the main animation at **0.25×**. Does contact hold?
4. Mute the audio. Do the critical cues still read?
5. Turn off post effects. Does the scene still compose?
6. Open the menu with a **controller only**. Can you reach everything?
7. Shrink an item icon to **64 px**. Can you name it?
8. Put **10 pets** on screen. Does the frame time hold?
9. Count the materials, lights, and transparent layers. Are they budgeted?
10. Name every effect's job in one sentence. Delete the ones that fail.
11. Open the first-minute flow as a fresh player: can you act within 5 s without reading a paragraph? Skip it and replay it; does state stay honest?
12. Forge a remote call with a bad type or duplicate request. Did currency/inventory/quest state stay unchanged?
13. Check the store/event copy against the server config: do odds, pity, timers, and limits match?
14. Mute audio and switch to grayscale. Are warnings, rarity, and interaction cues still visible?
15. Check focus with a controller from the main menu through shop, inventory, confirmation, and back. Does focus ever vanish, trap, or start on Buy?

If you cannot answer one, you have not finished the audit. A 10-minute check is cheaper than a shipped slop.
