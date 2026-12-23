# Animation recipes

Frame tables at **30 fps**. Poses are described from the character's perspective. Tune the counts to the game's pace; keep the relationships (anticipation < contact < recovery).

## R15 base setup

- Rig: R15, default proportions, `HumanoidRootPart` at hip height.
- Camera: third-person gameplay view for all checks.
- Priorities: locomotion `Movement`, attacks `Action`, reactions `Action2`, death `Action3`.
- Markers: `Hit` on the contact frame, `FootLeft`/`FootRight` on foot plants, `FX` on the VFX frame.
- Contact frame is the single source of truth for damage, sound, VFX, hitstop.

## 1. Idle — 90 frames (3 s loop)

| Frame | Pose | Notes |
|---|---|---|
| 0 | Weight on left leg, right knee soft | loop start |
| 22 | Chest rises, shoulders lift 1° | inhale |
| 45 | Weight shifts slightly right, head drifts 2° | contrapposto |
| 68 | Chest falls, shoulders settle | exhale |
| 90 | Back to frame 0 | no visible seam |

- Keep the feet planted. Move the hips/spine, not the root.
- Add a second, slower sine (6–8 s) to the head so it does not sync with breathing.
- Weapon idle: muzzle lowers slightly on exhale; trigger finger relaxed.

## 2. Walk — 32 frames (1.07 s loop)

| Frame | Pose | Notes |
|---|---|---|
| 0 | Left heel contact, right toe off | arms opposite |
| 4 | Down: left knee bends, hips lowest | weight accepted |
| 8 | Passing: right leg swings under body | hips highest |
| 12 | Up: left toe pushes, right heel reaches | |
| 16 | Right heel contact, left toe off | mirror of 0 |
| 20 | Down: right knee bends | |
| 24 | Passing: left leg swings under | |
| 28 | Up: right toe pushes | |
| 32 | Loop to 0 | |

- Hip height bobs ~0.15–0.25 studs. More reads as a cartoon.
- Arms swing opposite the legs; elbows stay slightly bent.
- Head stays level; do not bob the camera with the hips.
- At `WalkSpeed = 16`, this 32-frame cycle is 1.07 s, so each step covers ~8.5 studs. A 1.1 s cycle needs ~8.8. Recompute if you change the frame count.

## 3. Run — 20 frames (0.67 s loop)

| Frame | Pose | Notes |
|---|---|---|
| 0 | Left foot contact, body leaning 8° | arms bent 90° |
| 3 | Compression, left knee bends | lowest hip |
| 5 | Push-off, left leg extends | |
| 8 | Airborne, both feet off, right knee drives | highest hip |
| 10 | Right foot contact | mirror |
| 13 | Compression | |
| 15 | Push-off | |
| 18 | Airborne, left knee drives | |
| 20 | Loop | |

- Forward lean 8–15°; more for sprint.
- Arms drive front-to-back, not across the body.
- Add a 1–2 frame shoulder counter-rotation.
- At `WalkSpeed = 24`, stride ~8 studs per step. Recompute if you change speed.

## 4. Jump — 24 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Idle/run | |
| 4 | Anticipation: knees bend, arms back | 4–6 frames |
| 6 | Launch: legs extend, arms up | contact with ground ends |
| 10 | Rise: knees tuck slightly, arms up | |
| 16 | Apex: legs trail, body stretched | |
| 22 | Fall: legs reach for ground, arms out | |
| 24 | Transition to fall loop | |

- The launch frame must match the physics impulse. If the character leaves the ground before the pose extends, it looks like a teleport.
- Use `Humanoid.JumpPower`/`JumpHeight` to tune the arc, not the animation alone.

## 5. Land — 12 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Feet contact, legs straight | |
| 2 | Compression: knees bend, hips drop | deepest |
| 5 | Rebound: legs extend, arms settle | |
| 8 | Settle: small overshoot | |
| 12 | Idle/run | |

- Add dust and a small camera dip on frame 2.
- Heavy landing: 18–24 frames, one knee down, weapon hand plants.

## 6. Light attack 1 — 20 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Guard | |
| 4 | Anticipation: weapon back, shoulder opens | 4–6 frames |
| 6 | Contact: weapon across the body, hips rotate | marker `Hit` |
| 8 | Follow-through: weapon overshoots, torso continues | |
| 12 | Recovery: weapon returns, feet reset | cancel window 12–18 |
| 20 | Guard | |

- The contact pose must have a clear silhouette: weapon separated from the body.
- The hips lead the swing; the arm follows.
- Add a 1–2 frame overshoot on the weapon tip.

## 7. Light attack 2 — 22 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Guard | |
| 4 | Anticipation: weapon low/outside | direction changes from attack 1 |
| 7 | Contact: rising diagonal | marker `Hit` |
| 9 | Follow-through | |
| 13 | Recovery | cancel 13–19 |
| 22 | Guard | |

- Change the arc: if attack 1 is horizontal, attack 2 is diagonal/rising.
- Keep the feet planted; rotate the hips, not the whole character.

## 8. Finisher — 32 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Guard | |
| 8 | Deep anticipation: weapon overhead, weight back | 8–10 frames |
| 10 | Contact: full-body slam, front foot plants | marker `Hit` |
| 13 | Follow-through: weapon down, torso folded | |
| 20 | Recovery: pull weapon out, step back | cancel 20–26 |
| 32 | Guard | |

- This is the hero moment: add a 2–3 frame hitstop, camera impulse, and the largest VFX.
- The recovery must be long enough to be punishable.

## 9. Heavy attack — 40 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Guard | |
| 12 | Full wind-up: weapon behind, spine twisted | 10–16 frames |
| 14 | Contact: explosive rotation, both feet grounded | marker `Hit` |
| 17 | Follow-through: weapon wraps, body over-rotates | |
| 24 | Recovery: reset stance, breathe | cancel 30–36 |
| 40 | Guard | |

- Heavy attacks sell weight through **recovery**, not just a bigger swing.
- Add a 1–2 frame whole-body hold on contact.

## 10. Hit react (light) — 12 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Neutral/current | |
| 2 | Snap: head turns away from the hit, shoulder lifts | 2 frames |
| 4 | Hold: torso follows, arms react | |
| 8 | Settle: return toward neutral | |
| 12 | Neutral | |

- Directional: react away from the hit vector, not always backward.
- Do not let the reaction cancel the damage; damage is already applied on the contact frame.

## 11. Hit react (heavy) — 22 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Neutral | |
| 2 | Snap: whole body folds, head whips | |
| 5 | Stagger: back foot slides, arms flail | |
| 12 | Foot plant: catch balance, weapon low | |
| 18 | Recover: rise, guard up | |
| 22 | Neutral | |

- Add a 2–3 frame hitstop at frame 2.
- The foot slide must match the knockback distance, or it looks like ice.

## 12. Death — 48 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Hit | |
| 4 | Stagger: knees buckle, arms drop | |
| 10 | Knees hit ground | |
| 18 | Fall forward/side | |
| 26 | Ground contact, small bounce | |
| 36 | Settle, limbs relax | |
| 48 | Hold | |

- Ragdoll only if the game supports it; otherwise animate the fall.
- Keep the death readable from the gameplay camera; do not hide the body under geometry.

## 13. Block — 14 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Guard | |
| 3 | Raise: forearms cross, weight back | |
| 6 | Hold: compact silhouette | |
| 10 | Lower: return | |
| 14 | Guard | |

- Block must be visually distinct from idle at a glance: smaller silhouette, arms in front.
- On impact, add a 2-frame pushback and a spark at the guard.

## 14. Parry — 12 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Guard | |
| 2 | Deflect: sharp outward flick, wrist rotates | |
| 4 | Flash: hold the deflect pose | |
| 8 | Recover: return to guard | |
| 12 | Guard | |

- The parry window is frames 2–4. The pose must be distinct from block.
- Add a bright accent, hitstop, and a metallic sound.

## 15. Dodge — 20 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Guard | |
| 3 | Crouch: weight drops, arms tuck | |
| 6 | Launch: push off, body low | |
| 10 | Roll/dash: compact, weapon tucked | |
| 14 | Rise: plant foot, guard up | |
| 20 | Guard | |

- If it is a roll, the character's root moves; if it is a dash, the root stays low and slides. Pick one.
- Add i-frames only in the middle 40–60% of the clip.

## 16. Wave — 45 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Idle | |
| 6 | Raise arm, open hand | |
| 12 | Wave out | |
| 18 | Wave in | |
| 24 | Wave out | |
| 30 | Wave in | |
| 36 | Lower arm | |
| 45 | Idle | |

- Two waves, not five. The hold at the end makes it readable.
- Add a small head tilt and a smile if the rig supports it.

## 17. Boss slam — 60 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Idle | |
| 10 | Raise both arms, chest opens, roar | telegraph starts |
| 24 | Hold: arms overhead, weight back | 14-frame hold |
| 28 | Slam: arms down, body folds | fast |
| 32 | Impact: fists on ground, shockwave | marker `Hit` |
| 40 | Recover: push up, arms shake | |
| 60 | Idle | |

- The telegraph must be readable from every angle; add a ground ring and a sound cue.
- The impact frame is the biggest camera/VFX moment in the fight. Do not waste it on a small spark.

## 18. Quadruped run — 24 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Front-left contact | |
| 6 | Back-right contact | |
| 12 | Front-right contact | |
| 18 | Back-left contact | |
| 24 | Loop | |

- The spine flexes; the shoulders and hips counter-rotate.
- The body bobs twice per cycle; the head stabilizes.
- Tail and ears lag 2–3 frames.

## 19. First-person idle — 120 frames (4 s loop)

| Frame | Pose | Notes |
|---|---|---|
| 0 | Weapon low-right, relaxed | |
| 30 | Slight rise, muzzle drifts 0.5° | breathing |
| 60 | Settle, finger adjusts | |
| 90 | Slight lower, shoulder relaxes | |
| 120 | Loop | |

- Keep the crosshair clear. Do not let the weapon cover the center.
- Add a separate sprint bob and a landing dip; blend by speed.

## 20. Reload — 60 frames

| Frame | Pose | Notes |
|---|---|---|
| 0 | Weapon ready | |
| 8 | Mag release, weapon tilts | |
| 18 | Mag out, hand moves down | |
| 30 | Mag in, palm seats it | |
| 42 | Charging handle/bolt | |
| 52 | Shoulder, settle | |
| 60 | Ready | |

- The reload is a personality moment. Add a small inspect flourish if the game's tone allows.
- Sync the sound to the mag-out, mag-in, and charge frames.

## 21. 2D run cycle — 8 frames

| Frame | Pose | Notes |
|---|---|---|
| 1 | Contact left | |
| 2 | Down | |
| 3 | Passing | |
| 4 | Up | |
| 5 | Contact right | |
| 6 | Down | |
| 7 | Passing | |
| 8 | Up | |

- At 12 fps, this is a 0.67 s cycle. At 8 fps, 1.0 s.
- Add a 1-frame smear on the fastest leg if the style allows.
- The body bobs 1–2 px; the head stays stable.

## 22. VFX timing map

Use the animation's contact frame as the anchor:

| Animation frame | Event |
|---|---|
| 0 | wind-up FX (charge, dust, sound start) |
| anticipation peak | audio whoosh, small secondary motion |
| contact | damage, hitstop, impact FX, camera impulse, sound body |
| contact + 1–3 | debris, light fade, damage number |
| recovery start | linger/smoke, guard reset |
| end | cleanup, return to locomotion |

If the VFX and the contact frame disagree by more than 1–2 frames, the hit feels wrong. Fix the timing before adding more particles.
