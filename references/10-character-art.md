# 10 — Character art, rigging, and skinning

A character is the most scrutinized asset in the game. The player stares at it for hours, at every angle, in every light. A bad prop is forgettable; a bad character is a permanent embarrassment.

This reference covers the R15 hierarchy, rigging, skinning, accessories, faces, weapons, first-person arms, creatures, and the QA that catches the failures players notice instantly.

## 1. The character contract

```text
Role:        hero / NPC / enemy / boss / creature / crowd
Rig:         R15 / R6 / custom / quadruped / flyer
Height:      studs, next to a 5-stud reference avatar
Silhouette:  the one shape that reads at 40 studs
Palette:     skin/base, cloth, metal, accent
Materials:   3 families max
Topology:    deforming loops, joint density
Skinning:    weights per joint, hard/soft edges
Face:        static decal / dynamic head / none
Accessories: which slots, which are cosmetic vs. functional
LOD:         what drops at 40 / 120 studs
Budget:      triangles, textures, bones, tracks
```

If you cannot describe the silhouette in one sentence, the design is not done.

**Hard caps (verified):** 20,000 triangles per mesh object; 4,000 per rigid accessory; one material per mesh object; four bone influences per vertex. A standard Marketplace character body is 15 mesh objects with a **10,742-triangle total** budget, and its textures cap at 2048. A custom game character can exceed the body budget, but it still cannot exceed 20k per mesh. Full table: `references/18-platform-limits.md`.

## 2. The R15 hierarchy you actually touch

You do not need to memorize every joint, but you must know the chain you animate and attach to.

- `HumanoidRootPart` — the root; moves the character.
- `LowerTorso` / `UpperTorso` — the spine chain (`Waist` Motor6D).
- `Head` + `Neck` — look-at and head snap.
- `LeftUpperArm` → `LeftLowerArm` → `LeftHand` (`LeftShoulder`, `LeftElbow`, `LeftWrist`).
- `RightUpperArm` → `RightLowerArm` → `RightHand`.
- `LeftUpperLeg` → `LeftLowerLeg` → `LeftFoot` (`LeftHip`, `LeftKnee`, `LeftAnkle`).
- `RightUpperLeg` → `RightLowerLeg` → `RightFoot`.

Rules:

- Animate **joints**, not parts. Move the shoulder, let the arm follow.
- The root moves the whole character; do not translate limbs to fake locomotion.
- `Motor6D.C0`/`C1` define rest pose; changing them per frame is a rig hack, not animation.
- Keep the rig at the correct scale before animating; scaling after invalidates foot plants.

## 3. Rigging

### 3.1 R15 vs. R6

| | R15 | R6 |
|---|---|---|
| Parts | 15 | 6 |
| Joints | 15 Motor6D | 6 Motor6D |
| IK | supported | limited |
| Layered clothing | yes | no |
| Facial animation | dynamic heads | no |
| Best for | new work, realism, expressive | retro, simple, nostalgic |

Use R15 for new games unless the retro constraint is the point. Do not mix rigs in one game.

### 3.2 Custom rigs

- Build the skeleton first, in the final scale.
- Name bones semantically (`Root`, `Spine_01`, `Arm_L_Upper`), not `Bone.001`.
- Keep the rest pose neutral (A-pose or T-pose) and document it.
- Limit bones to what the game animates; unused bones cost memory and confuse animators.
- Test the rig in Studio before skinning: rotate every joint and look for collapse.

### 3.3 Creatures

- Quadruped: four-beat gait, spine flex, shoulder/hip counter-rotation, tail lag.
- Flyer: fast downstroke, slower upstroke, body bob opposite the wings, wing membrane stretch.
- Serpent/tentacle: animate the base, let the tip lag with 2–3 overlapping waves.
- Giant: slow anticipation, long recovery, debris and camera shake on footfall.
- Swarm: shared direction, individual phase offset; never identical.

## 4. Skinning

Skinning is where good models become broken characters.

- Weight every vertex; zero-weight vertices collapse to the origin.
- Use 2–4 influences per vertex, not 12.
- Put the bend at the joint, not on the joint face. 3–5 loops across elbows, knees, shoulders, hips, neck.
- Paint weights on the **inside** of the bend first; that is where collapse happens.
- Keep hard edges on armor plates rigid; soft edges on cloth and skin.
- Test at extreme angles (90–120°) before export.
- Test with the actual animation, not just a static pose.

**Common failures:**

| Failure | Cause | Fix |
|---|---|---|
| Elbow collapses | too few loops, weights split at the face | add loops, move weight transition |
| Shoulder candy-wraps | weights twist along the arm | smooth weights, add a twist bone |
| Hip tears | weights jump across the crotch | blend weights, add inner-thigh loops |
| Armor bends like rubber | rigid plate weighted to two bones | weight plate to one bone, hide seam |
| Skirt clips legs | no cloth bones / no collision | add skirt bones or shorten |
| Face stretches | head weighted to neck/chest | weight head fully to head bone |

## 5. Accessories and attachments

Roblox accessories attach through named `Attachment` objects on the character.

Common slots:

- `HatAttachment`, `HairAttachment`
- `FaceFrontAttachment`, `FaceCenterAttachment`
- `NeckAttachment`
- `RightCollarAttachment`, `LeftCollarAttachment`
- `RightShoulderAttachment`, `LeftShoulderAttachment`
- `BodyFrontAttachment`, `BodyBackAttachment`
- `WaistCenterAttachment`, `WaistFrontAttachment`, `WaistBackAttachment`
- `RightGripAttachment`, `LeftGripAttachment`

These are the **runtime** accessory attachment names (no underscore). The character-body *import* pipeline is different: source mesh objects named with the `_Att` suffix (for example `FaceFront_Att`) are converted to `Attachment` objects on import. A hat on `BodyBackAttachment` is still a bug.

Rules:

- Match the attachment name to the slot; a hat on `BodyBackAttachment` is a bug.
- Keep accessory meshes low-poly; they multiply with every player.
- Test accessories on the smallest and largest avatar scales.
- Layered clothing replaces body geometry; classic clothing is a texture. Do not mix expectations.
- Hide default accessories on NPCs or they will wear random hats.

## 6. Faces and expression

- **Static decal:** cheapest, fine for stylized crowds and retro.
- **Dynamic head:** expressive, expensive, and requires compatible assets. Use for heroes and key NPCs.
- **No face:** valid for masked/robot characters; commit to it.
- Facial animation should support the line, not replace it. A blink loop and a brow move cover most needs.
- Test faces at gameplay distance; micro-expression is lost at 20 studs.

## 7. Weapons and held props

- The `Tool` uses a `Handle` and a `RightGrip` `Motor6D`; the grip is the contract.
- Model the weapon at final scale with the grip at the origin.
- Align the grip to the hand, not the hand to the grip.
- Two-handed weapons need both hands planted; use IK or key both arms.
- The weapon tip is the readable point; give it an arc and overshoot in animation.
- Muzzle/attachment points must be `Attachment` objects named for the FX system.

## 8. First-person arms

- Use a separate viewmodel rig and camera; never reuse the third-person body.
- Keep the weapon lower-right or lower-center; never cover the crosshair.
- Hide the world body or it will clip into the camera.
- Head bob is subtle (0.05–0.15 studs); large bob causes motion sickness.
- Test at every FOV the player can set.
- The viewmodel needs its own lighting so it reads indoors and outdoors.

## 9. Character budgets

| Asset | Triangles (mobile) | Triangles (PC) | Textures |
|---|---|---|---|
| Hero character (all parts) | 5k–10k | 10k–25k | 1024–2048 |
| Standard Marketplace body | ≤ 10,742 total | ≤ 10,742 total | ≤ 2048 |
| Enemy | 3k–8k | 8k–15k | 512–1024 |
| Crowd NPC | 1k–3k | 3k–6k | 256–512 |
| Accessory (rigid) | 100–800 | 300–1.5k | 256–512; hard cap 4k tris |
| Weapon | 1k–3k | 3k–6k | 512–1024 |

These are ceilings. A 4k hero with a strong silhouette beats a 20k hero with muddy detail. A custom hero may exceed the 10,742 Marketplace body budget; it may not exceed 20k in any single mesh.

## 10. Character QA

- [ ] Scale matches the 5-stud reference avatar.
- [ ] Silhouette reads in black at 40 studs.
- [ ] Every joint bends without collapse at 90–120°.
- [ ] No zero-weight vertices.
- [ ] Accessories use the correct attachment slots.
- [ ] Face reads at gameplay distance.
- [ ] Weapon grip aligns with the hand.
- [ ] First-person viewmodel does not clip.
- [ ] Mesh objects are split by material; no mesh relies on multiple materials.
- [ ] Total body is within the 10,742 Marketplace budget, or the custom overage is documented.
- [ ] Accessories are ≤ 4,000 triangles; textures ≤ 2048 on Marketplace items.
- [ ] Every vertex has ≤ 4 influences.
- [ ] Triangle and texture budgets met.
- [ ] LOD/render fidelity set.
- [ ] Animation plays without pop, slide, or floating.
- [ ] Character reads in grayscale and with sound off.
- [ ] Character holds up on a phone at low brightness.
