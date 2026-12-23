# 15 — Production, scope, and shipping

Great art that never ships is a hobby. This reference is about turning taste into a finished Roblox game: scope, milestones, pipelines, review, playtesting, and the discipline to cut.

The core skill is **saying no** to the right things early.

## 1. The production contract

```text
Fantasy:       one sentence
Loop:          the 30-second loop and the 30-minute loop
Vertical slice: the smallest build that proves the fantasy
Milestones:    three, with dates and exit criteria
Scope ceiling: what is explicitly out
Assets:        hero / supporting / crowd / cut
Team:          who owns art, code, audio, UI, QA
Risk:          the one thing most likely to kill the project
```

If the vertical slice is not fun, more content will not save it.

## 2. Scope

### 2.1 The three-tier cut

Rank every feature:

1. **Must** — the fantasy fails without it.
2. **Should** — it improves the game but can ship later.
3. **Could** — polish and nice-to-haves.

Build only Must until the slice is fun. Add Should after the loop is proven. Could is a post-launch list.

### 2.2 Scope traps

- A second biome before the first is fun.
- Ten enemies before one enemy feels good.
- A shop before the core loop earns currency.
- A cinematic before the camera is good.
- A battle pass before retention is proven.
- Custom rigs before the animation pipeline works.

### 2.3 Vertical slice contents

A slice is not a demo of every system. It is one complete loop:

- Spawn → learn → fight → reward → exit.
- One hero asset, one enemy, one ability, one reward.
- Real lighting, real UI, real audio.
- 10 minutes of play, polished to ship quality.

## 3. Milestones

| Milestone | Exit criteria |
|---|---|
| Prototype | loop works, no art, testers want another run |
| Vertical slice | one loop at ship quality, performance on target |
| Content complete | all Must features, placeholder art allowed |
| Polish | no S1/S2 bugs, art pass, audio pass, UI pass |
| Ship | gates in `08-qa-rubric.md` pass |

Each milestone has a **demo**, not a status report. If you cannot play it, it is not done.

## 4. Asset pipeline

### 4.1 Naming

```text
SM_Env_Wall_12x16_A
SK_Character_Miner
WP_Sword_Rusty_A
FX_Impact_Physical
UI_Icon_Fire
SFX_Hit_Heavy_01
MUS_Combat_Loop
```

Prefix by type, then zone/system, then piece, then variant. Consistency is a love letter to the next developer.

### 4.2 Source control

- Keep source files (`.blend`, `.psd`, `.spp`, `.fbx`) outside Roblox.
- Version with Git; use Rojo to sync code.
- Do not store large binaries in Git without LFS.
- Commit small, name clearly, never commit a broken place file.
- Tag builds; keep a changelog.

### 4.3 Asset freeze

- Freeze hero assets two weeks before ship.
- Freeze UI text one week before ship.
- Only bug fixes after freeze; no new features.
- Every freeze exception needs an owner and a date.

## 5. Review ritual

Run a weekly review with the same five questions:

1. What is the hero moment this week?
2. What is the ugliest thing on screen?
3. What is the slowest thing in the loop?
4. What did a first-time player misunderstand?
5. What are we cutting?

Review the build, not the plan. Screenshots and clips, not adjectives.

### 5.1 The council review

For a big pass, review from six seats:

- **Art director:** does it read, and is it intentional?
- **Animator:** weight, contact, overlap, slide.
- **VFX artist:** arc, readability, overdraw, cleanup.
- **Level designer:** path, sightline, affordance, flow.
- **Tech artist:** budget, replication, streaming, leak.
- **Player:** what do I do next, and do I care?

If two seats disagree, the player wins.

## 6. Playtesting cadence

- Weekly from the first playable, even if ugly.
- 5 first-time players per round; not friends who know the game.
- 15 minutes each; no help for the first 5.
- Record; watch the recording, not the survey.
- One change per round; do not shotgun fixes.

Metrics that matter early:

| Metric | Healthy |
|---|---|
| Time to first action | < 5 s |
| Time to first reward | < 20 s |
| Tutorial completion | > 80% |
| First-session length | 8–15 min |
| "What is the goal?" correct | > 80% |
| Rage quits | < 20% |

## 7. Bug triage

| Severity | Definition | Action |
|---|---|---|
| S1 | crash, data loss, exploit, unplayable | stop shipping; fix now |
| S2 | progression blocked, softlock, severe lag | fix before ship |
| S3 | major feel/readability issue | fix before ship if possible |
| S4 | minor polish, rare edge case | backlog |

- Do not ship with an open S1 or S2.
- Do not "fix" an S3 by adding particles.
- Keep a public bug board; triage weekly.

## 8. Performance management

- Set the frame budget on day one (60 FPS target, 30 floor).
- Profile every milestone, not at the end.
- Track parts, particles, lights, sounds, textures, memory.
- Test on the lowest supported device.
- A performance regression is a bug, not a polish task.

## 9. Shipping

Before launch:

- [ ] Vertical slice quality is the whole game's quality.
- [ ] No open S1/S2 bugs.
- [ ] Performance gates pass on target devices.
- [ ] 10-minute soak with no leak.
- [ ] Streaming works on a cold join.
- [ ] All assets preload.
- [ ] All effects clean up.
- [ ] All UI states and focus paths work.
- [ ] Thumbnail, icon, and description are accurate.
- [ ] Controls are shown contextually.
- [ ] Mute, reduced motion, and text scale exist.
- [ ] Build has a version and a changelog.
- [ ] You can explain the core loop in one sentence.

## 10. Live ops

- Ship a small update on a predictable cadence.
- Fix S1/S2 within a day; communicate.
- Watch retention and session length, not just visits.
- Add content that uses existing systems before adding new ones.
- Keep the art direction contract; do not let seasonal content break the palette.
- Sunset features that confuse new players.

## 11. Postmortem

After shipping, write five lines:

```text
What worked:
What failed:
What the player did that we did not expect:
What we will cut next time:
What we will protect next time:
```

The goal is not to feel good about the launch. The goal is to make the next one better.

## 12. Scope and capacity math

Scope is an arithmetic problem before it is an artistic one. A slice that cannot fit in the calendar is a wish, not a plan.

```text
Person-days available = people x working days x focus factor
Focus factor           = 0.6-0.7 (meetings, review, fixes, context switching)  HEURISTIC
Reserve                = 20-30% of person-days for integration and bugs       HEURISTIC
Review reserve         = ~10% for playtest, audit, and rework                 HEURISTIC
```

**Worked example — 4-week, 3-person slice (HEURISTIC):**

```text
Gross:      3 people x 20 days = 60 person-days
Focus:      60 x 0.65 = 39 usable person-days
Reserve:    39 x 0.25 = ~10 days for integration/bugs; 29 days for new work
Allocation: hero character + rig (7), one enemy + two attacks (4),
            blockout + one combat room + lighting (8), VFX + feel pass (3),
            HUD + one menu (3), audio layers (2), tools/specs/docs (2) = 29
```

If the Must list is **more than 70%** of usable capacity before integration, cut a Must or move the milestone. Do not discover the overflow in week three.

| Discipline | One day of evidence (HEURISTIC) | Slice unit that usually fits |
|---|---|---|
| Modeling | one reviewed prop blockout to clean mesh, or one hero mesh pass | one hero prop, or two supporting props |
| Rigging/skinning | one R15 rig checked at 90–120° or one attachment pass | one rigged character |
| Animation | two or three timing-checked clips, or one attack polish pass | one 3-clip set (idle/move/attack) |
| VFX | one effect arc + pooled variant + cleanup test | two to three effects |
| Level/build | one beat-chart section built and walked | one arena or one map loop |
| UI/UX | one screen with all states + focus chain | one menu or one HUD layout |
| Audio | one layered action set, or one ambience bed | one action set + one UI set |
| Systems | one server module + rejection cases + snapshot checks | one value-bearing flow |
| QA | one test matrix section run on one environment | one device pass over the loop |

**Scope cut ladder.** When capacity is short, cut in this order (HEURISTIC):

1. Extra biomes and zones.
2. Alternate weapons, pets, or skins that duplicate a verb.
3. Side quests and collectibles not tied to the slice loop.
4. Extra shop tabs, currencies, or progression meters.
5. Voice-over, bespoke cinematics, and long lore cards.
6. PvP, leaderboards, trading, and social systems.
7. Cosmetic-only polish passes.

Never cut: the core verb's readability, the first-minute onboarding path, server authority and save integrity, the accessibility floor, or the target-device performance check.

## 13. Milestone evidence and pipeline

Each milestone must produce a **playable demo** and the evidence to judge it.

| Milestone | Playable proof | Evidence attached | Rejected if |
|---|---|---|---|
| Prototype | loop works from spawn to reward and back | 2-minute capture, first-session timing sheet, known-broken list | only slides or a scripted demo |
| Vertical slice | one full loop at ship quality | fresh-save recording, frame-time capture on lowest target, audit score, cut list | "we will polish later" with no spec |
| Content complete | every Must feature and asset exists | content checklist, save migration test, full state coverage | placeholder art with no owner/date |
| Polish | S1/S2 closed, states/audio/UI complete | bug board counts, regression set, accessibility and localization checks | open S1/S2 or unrun device rows hidden |
| Ship | gates in `08-qa-rubric.md` pass | ship checklist, version + changelog, monitoring owner, rollback plan | unverified claim, open hard fail |

**Pipeline handoff contracts:**

| Handoff | Sender provides | Receiver returns | Proof |
|---|---|---|---|
| Brief → blockout | frame, metrics, beat chart, scale reference | walkable greybox with spawns/checkpoints | screenshot + traversal notes |
| Blockout → build | module footprint, proxy list, collision groups | named hierarchy, streaming modes, part budget | build sheet + walk test |
| Model → rig | clean topology, pivot, scale, material families | joint list, attachment names, pose limits | 90–120° deformation check |
| Rig → animation | bone names, controller type, hitbox parts | timing chart, markers, loop/contact rules | 0.25× playback |
| Animation → VFX/audio | contact frame, active window, cancel frames | synchronized effect/sound cue table | frame-by-frame strip |
| Any → integration | asset + spec + test + one knob | acceptance result, rejection codes, soak check | evidence tier label |

**Definition of done for any artifact (HEURISTIC threshold):**

- [ ] It exists in the build or file, not only in the plan.
- [ ] It has a spec another developer can rebuild from.
- [ ] It passes its named acceptance test, or the test is marked UNTESTED with an owner.
- [ ] It has one owner and one named tuning knob.
- [ ] No open S1/S2 bug touches it.
- [ ] It survives the 150 px / grayscale / muted-audio checks where applicable.

**Freeze dates (HEURISTIC):** hero models and rigs freeze two weeks before ship; environment kit one week; UI layout and player-facing text one week (translation may need more); only S1/S2 fixes after freeze. Every exception names an owner, a date, and what it threatens.

## 14. Playtest session script

Five first-time players is enough to expose most usability blockers; it is **not** a retention study and never justifies a statistical claim.

### 14.1 15-minute session

| Time | Facilitator does | Observer notes |
|---|---|---|
| 0:00–1:00 | Read the neutral consent/recording script; no game explanation. | Device, build version, prior Roblox experience (if offered). |
| 1:00–6:00 | Say nothing. Do not point, hint, or react. | Time to first input, first reward, first confusion, first death, any hesitation >10 s. |
| 6:00–12:00 | Ask "keep going, say what you are thinking" once if needed. | What they read, what they ignore, what they try that does not work, recovery behavior. |
| 12:00–15:00 | Stop play; ask the five open questions below. | Verbatim answers, especially "What was the goal?" |

**Ask after play:** What was the goal? What did you do first? What felt good? What felt unfair? What would you change? Would you play tomorrow, and why?

**Never ask:** "Did you like the particles?" / "Was the tutorial clear?" / "Did you think the combat was juicy?" Leading questions manufacture false positives.

### 14.2 Playtest report contract

```text
Session:        build / date / device / players (n=)
Observed:       timestamp -> behavior -> what the player did next
Friction:       top 3 blockers with evidence and severity (S1-S4)
Win:            the moment the player understood or enjoyed the intended fantasy
Comprehension:  goal recall yes/no; first verb recalled correctly yes/no
Timing:         first action __ s; first reward __ s (MEASURED from recording)
Action:         one variable to change next round + owner + acceptance test
Limits:         sample size, segment bias, what this session cannot prove
```

Rules: run weekly from the first playable; change **one variable** per round; watch the recording, not the survey; keep the raw clip/timestamps; compare against the previous session's observations.

## 15. Risk, bug, and launch runbooks

### 15.1 Risk register

| Risk | Trigger | Mitigation | Owner | Kill criterion |
|---|---|---|---|---|
| Scope creep | a new Must appears after sprint start | cut ladder + one-in/one-out rule | `apex-production-lead` | Must count >70% of capacity |
| Hero asset slips | model/rig misses two checkpoints | split hero into usable blockout tier and polish tier | asset lead | no rig check 5 days before slice demo |
| Mobile frame budget | frame spikes with effects on | lower effect caps, merge voxels, cut unpooled VFX | `apex-tech-artist` | p95 miss on lowest device with no cut plan |
| Value exploit / data loss | dupe, lost save, double grant | server authority, idempotency, session lock, snapshot tests | `apex-systems-builder` | any client-trusted value path |
| Policy mismatch | paid odds/UI/store copy vs rules | policy checklist + current-doc review | `apex-platform-auditor` | unresolved hard limit or disclosure |
| Bad onboarding | testers stall before first reward | one-verb teaching, target timing, skip/replay | `apex-gameplay-designer` | <80% reach first reward without help |
| Broken save | rejoin after mid-action | persist before ack, recovery rules | `apex-systems-builder` | one reproducible data-loss path |
| Audio/read loss | critical cue only by sound/color | visual backup + captions + grayscale check | `apex-accessibility-auditor` | any single-channel critical cue |

### 15.2 Bug severity in practice

| Severity | Examples | Ship rule |
|---|---|---|
| S1 | save wipe on rejoin; item duplication; client sets currency; crash on join | Stop; fix and verify with replay/soak test |
| S2 | quest can softlock; shop purchase grants nothing but charges; HUD unreadable in combat on phone; streaming drops floor collision | Block ship; fix before polish |
| S3 | hit reaction clips a shoulder; one menu has no gamepad focus; VFX blooms hide a boss tell in a frequent phase | Fix before ship when capacity allows; document if deferred |
| S4 | rare idle frame seam; one tooltip typo; cosmetic prop z-fights at a distant corner | Backlog; fix in normal cadence |

Bug report fields: id, severity, build/place version, environment, preconditions, numbered repro, expected vs actual, evidence (timestamp/clip/log), suspected owner, workaround. One bug per report.

### 15.3 Launch runbook (HEURISTIC)

| When | Gate | Evidence | Owner |
|---|---|---|---|
| T-14 days | hero assets, systems contracts, and store offers frozen | freeze list + signed exceptions | `apex-production-lead` |
| T-10 days | feature complete; content locked; localization string export sent | build with all Must features | `apex-production-lead` |
| T-7 days | UI/copy freeze; device matrix run; accessibility audit closed | test matrix with proof tiers | `apex-qa-engineer` |
| T-3 days | store icons/thumbnails/descriptions verified truthful; policy flags checked | store truth map + policy checklist | `apex-store-artist`, `apex-platform-auditor` |
| T-1 day | ship checklist signed; rollback owner and live config kill switch tested | versioned build + changelog | `apex-production-lead` |
| Launch day | monitor join failures, error codes, and crash reports | smoke pass on live build | QA + systems owner |
| T+1 day | hotfix/triage review; first-session data reviewed | incident log / patch notes | `apex-director`, `apex-production-lead` |

## 16. Production failure patterns

| Pattern | Symptom | Real cause | Fix | Test |
|---|---|---|---|---|
| Slice avoids the verb | demo shows systems, not the core loop | building features instead of proving fun | cut to spawn → learn → fight → reward → exit | stranger plays 10 min |
| Art before loop | beautiful props in an unfun room | skipped prototype gate | greybox and measure first | playable prototype capture |
| Silent scope growth | ship date slips weekly | no Must count or cut list | one-in/one-out; log scope changes | weekly diff of Must list |
| Review theater | meetings with no changes | reviewing plans, not the build | review a clip/screenshot each week | 3 fixes with owners after each review |
| Vanity metrics | report cites visits only | no first-session/session metric | instrument funnel and watch recordings | first-reward completion tracked |
| Polish on dead feature | rock-solid system nobody uses | no playtest signal before polish | delete or cut; ask why it exists | remove it; measure loop without it |
| Bug ping-pong | same bug returns | fix without repro or regression test | repro + root cause + regression row | rerun original + adjacent case |
| Late platform surprise | upload/limit fail near ship | limits checked at upload time | pre-flight before production | `platform-auditor` pre-flight table |
| Onboarding by memo | players ask what to do | tutorial teaches by text, not action | one verb + affordance + feedback | fresh tester acts without help |
| Ship-day scramble | untested store/copy/config | no launch runbook | freeze calendar + runbook | T-1 gate review |

## 17. Production QA

- [ ] The vertical slice proves the fantasy.
- [ ] Scope is ranked Must/Should/Could.
- [ ] Capacity math shows Must work ≤70% of usable person-days, with integration reserve.
- [ ] Milestones have playable exit criteria and required evidence.
- [ ] Assets follow the naming scheme.
- [ ] Source files are versioned.
- [ ] A weekly review happens with the build.
- [ ] Playtests are recorded and watched; first-action and first-reward timings are measured from recordings.
- [ ] Bugs are triaged by severity; no open S1/S2 at ship.
- [ ] Performance is tracked every milestone on the lowest target device.
- [ ] The ship checklist passes.
- [ ] The launch runbook has owners and dates.
- [ ] A postmortem is written.
