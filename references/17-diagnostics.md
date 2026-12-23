# 17 — Diagnostics and debugging

Most "bad art" is a measurable problem wearing a taste problem's clothes. The scene is flat because the key has no direction. The hit feels weak because the contact frame is three frames late. The map feels generic because the landmark is missing, not because the palette is wrong.

This reference is the triage manual. Use it when something is broken, when a pass made things worse, or when the user says "it feels off" and cannot name why.

## 1. The triage loop

Do not start with a fix. Start with a reproduction.

1. **Reproduce** — get the exact camera, device, input, and state where the problem appears.
2. **Describe** — write the symptom in one sentence without a cause.
3. **Measure** — capture the number that would prove or disprove the cause.
4. **Isolate** — remove or freeze one variable at a time.
5. **Fix** — change one thing.
6. **Verify** — re-run the same reproduction. Capture before/after.
7. **Record** — write the cause and the fix in the changelog.

If you cannot reproduce it, you cannot verify the fix. A guess that happens to improve the screenshot is not a diagnosis.

## 2. The baseline capture

Before changing anything, capture the same five frames:

| Capture | Why |
|---|---|
| Gameplay camera, default FOV | the view the player actually has |
| Grayscale | value structure without color |
| 150 px thumbnail | the store-page read |
| Mobile / lowest target | the real budget |
| 10-second clip with audio | timing, feel, and mix |

Also record:

- device and graphics level;
- FPS and frame time (not just "smooth");
- part count, particle count, light count, sound count;
- ping and packet loss if the issue is networked;
- the exact place version or commit.

A before/after without the same camera and device is marketing, not evidence.

## 3. Visual and readability symptoms

| Symptom | Likely cause | Fix | Verify |
|---|---|---|---|
| Scene reads as a grey mush | no value hierarchy; midtones everywhere | set 3 values: dark 60%, mid 30%, light 10%; make the focal point the lightest gameplay surface | grayscale + squint |
| Player cannot find the path | no leading line, landmark, or light | add one path light, one landmark, and a threshold at each turn | 10-second first-time walk |
| Everything competes | equal contrast, equal saturation, equal detail | choose one focal point; reduce contrast and detail elsewhere | 150 px test |
| Character is a silhouette | subject darker than background, no rim | lift key on the hero, add rim, separate value from background | 20-stud screenshot |
| Scene looks like separate assets | no shared motif, scale, or material family | pick 3 material families and one repeated motif | wide shot |
| Colors feel accidental | too many hues; no temperature split | 60/30/10, warm key / cool shadow or inverse | palette extraction |
| Detail disappears on phone | detail scale too small; texture too high-frequency | enlarge forms, reduce texture frequency, test at 150 px | phone screenshot |
| Scene looks flat despite lighting | no shadow shape; ambient too high | lower ambient, set key direction, add one shadow-casting light | toggle key on/off |

## 4. Lighting symptoms

| Symptom | Likely cause | Fix |
|---|---|---|
| Flat, even, "Roblox default" | default `Lighting` values, no key direction | set `ClockTime`, `GeographicLatitude`, `Brightness`, `Ambient`, `OutdoorAmbient` deliberately |
| Orange cast everywhere | warm sun + warm atmosphere + warm grade | neutralize one layer; keep one warm source |
| Crushed black shadows | no fill, dark ambient, `GlobalShadows` on | raise `OutdoorAmbient` slightly; add a low fill or bounce |
| Neon looks like paint | no bloom threshold, no light emission, no fixture | set `LightEmission`, add `SurfaceLight`/`PointLight`, raise bloom threshold |
| Light leaks through walls | voxel/`Future` leak, thin walls | thicken walls, add hidden blocker, reduce range |
| Shadows crawl or shimmer | low shadow softness, large shadow map, many casters | raise `ShadowSoftness`, cut shadow-casting lights |
| Interior reads as a void | no source, no bounce, no threshold | add a practical, a low fill, and a lit back wall |
| Fog looks like milk | `Density` and `Haze` too high | lower density, use `Offset`, desaturate |
| Mobile is darker than desktop | tone mapping and device brightness differ | test on device; raise exposure slightly, do not guess |

## 5. Animation symptoms

| Symptom | Likely cause | Fix |
|---|---|---|
| Feet slide | stride length does not match `WalkSpeed` | measure step distance; adjust clip length or speed |
| Jump looks like a teleport | launch pose fires after the physics impulse | move the launch pose to the impulse frame |
| Hit feels weak | contact frame does not match damage/VFX/sound | align all four to the same frame; add 1–2 frame hitstop |
| Animation pops | blend time too short, priorities conflict | lengthen fade, fix priority, check track weights |
| Character floats | root motion or hip height wrong | plant feet, check `HumanoidRootPart` height, remove fake root offset |
| Arms clip torso | no shoulder swing, no overlap | rotate shoulder, add clavicle motion, test at 90° |
| Weapon clips hand | grip not aligned | align grip to hand, not hand to grip |
| Death looks like a ragdoll bug | animation and ragdoll both active | pick one; disable the other |
| Run feels weightless | no compression, no counter-rotation | add down pose, shoulder counter-rotation, 1–2 frame overlap |

## 6. VFX symptoms

| Symptom | Likely cause | Fix |
|---|---|---|
| Effect is a single puff | no arc, no secondary motion | anticipation → core → debris → linger; stagger layers |
| Effect hides the telegraph | too large, too bright, too long, screen-space | reduce core size, shorten flash, keep the hitbox edge clear |
| Effect looks like every other effect | same color and shape language | assign a per-damage color, shape, and sound |
| Effect tanks FPS | too many live particles, overdraw, per-hit allocation | pool, cap, reduce transparency layers, add LOD |
| Effect lingers after death | no cleanup or lifetime | lifetime, `Debris`, pool release, stop on death |
| Effect is invisible on mobile | too small, too transparent, too fast | enlarge core, raise contrast, slow the read by 1–2 frames |
| Trail is a rubber band | too few segments, wrong attachment | raise segments, attach to the weapon tip, curve the path |
| Beam flickers | attachment motion or texture mode | smooth attachments, set `TextureMode`, reduce `TextureSpeed` |

## 7. Level and environment symptoms

| Symptom | Likely cause | Fix |
|---|---|---|
| Player gets lost | no landmark, no sightline, no threshold | add one landmark visible from most of the zone; light the path |
| Map feels like a hallway | no decision, no reward, no verticality | add a beat chart: spawn → decision → fight → reward → exit |
| Cover feels useless | cover height wrong or too far from the threat | low cover 4 studs, high cover 7–8; place within a dash |
| Jump feels impossible | gap exceeds the jump arc | measure horizontal jump (~8.1 studs at default) and add margin |
| Terrain looks like melted plastic | 4-stud voxel detail pushed too far | use parts for hard edges, terrain for landmass |
| Biome transition is jarring | hard cut with no threshold | use a ridge, river, tunnel, gate, or fog bank; change 2–3 variables |
| Props block the camera | set dressing in the travel lane | dress edges and interaction points; keep lanes clear |
| Zone feels empty | no set dressing at the point of interaction | cluster detail where the player looks, not uniformly |

## 8. Modeling symptoms

| Symptom | Likely cause | Fix |
|---|---|---|
| Prop looks tiny/huge | no scale reference | place next to a 5-stud avatar, a door, or a hand |
| Model reads as a blob | weak silhouette | exaggerate the hero shape; remove detail that does not change the outline |
| Model looks low-poly in a bad way | flat shading, no bevels, no normal breakup | add bevels, smooth groups, and a deliberate faceted style |
| Armor bends like rubber | rigid plate weighted across a joint | weight the plate to one bone; hide the seam |
| Textures look blurry | texel density too low | raise texel density on hero surfaces; atlas repeats |
| Textures look noisy | detail scale too small | enlarge wear, reduce high-frequency noise |
| Collision catches on nothing | collision fidelity too high | simplify collision, set `CanQuery`/`CanTouch` deliberately |
| Mesh disappears at distance | LOD or streaming | set render fidelity and streaming mode; test cold join |

## 9. UI symptoms

| Symptom | Likely cause | Fix |
|---|---|---|
| Player cannot find the action | weak hierarchy, too many equal buttons | one primary action; accent only that |
| Text is unreadable on phone | too small, low contrast, busy background | 14 px minimum body, 4.5:1, add a scrim |
| Buttons are hard to tap | targets under 44 px, edge placement | 48 px targets, thumb zone, safe areas |
| Gamepad focus is lost | no `SelectionOrder`, no visible focus | set `GuiService.SelectedObject`, visible ring, `ButtonB` back |
| UI covers the fight | HUD in the center or over the crosshair | move to edges; keep the center clear |
| UI janks | per-frame layout, hundreds of frames | pool list items, set properties once, `CanvasGroup` fades |
| Text clips in another language | English-only width | leave 30–40% extra; test the longest string |
| Color is the only signal | colorblind failure | add icon, shape, text, or sound |

## 10. Audio symptoms

| Symptom | Likely cause | Fix |
|---|---|---|
| Hit sounds weak | one layer, no body, no tail | transient + body + tail; align to contact |
| Audio clips | too many sounds, no bus, no headroom | route buses, cap concurrency, normalize sources |
| Player cannot hear the telegraph | music/SFX masking | duck music, raise cue, add visual cue |
| Sound plays through walls | no occlusion | attenuate and dull by occlusion; do not just lower volume |
| Footsteps repeat | one sample | 3–4 variations, slight pitch/volume variation |
| Music loop clicks | bad loop point | fix the seam; crossfade 1–2 s |
| Sound persists after death | no cleanup | stop loops on death/respawn; `Debris` one-shots |
| Mix is flat | everything at the same level | set a hierarchy: gameplay cue > music > ambience > UI |

## 11. Performance and network symptoms

| Symptom | Likely cause | Fix |
|---|---|---|
| Frame time spikes on impact | per-hit allocation, too many particles, new parts | pool, pre-create, cap, profile the spike |
| Slow join | too many instances, unbatched assets | enable streaming, preload critical assets, reduce part count |
| Memory grows over time | leaked connections, sounds, effects | disconnect, `Debris`, pool release, soak test |
| Network queue grows | too many remotes, large payloads | batch cosmetic events, send ids/numbers, use unreliable for cosmetics |
| Rubber-banding | client authority or prediction conflict | server authority, reconcile presentation only |
| Hit registration feels unfair | server position differs from client view | add history/rewind or generous validation; clamp rewind |
| Mobile thermal throttle | sustained overdraw and lights | cut transparent layers, shadow casters, and post effects |

**Measurement floor:** 60 FPS = 16.7 ms per frame; 30 FPS = 33.3 ms. A "60 FPS" claim without a frame-time capture is not a measurement. Profile the worst 10-second window, not the average menu.

## 12. Regression protocol

After a fix, run the same five checks:

- [ ] Same camera, same device, same input.
- [ ] The original symptom is gone.
- [ ] No new symptom appeared in the same frame.
- [ ] The fix holds at 150 ms latency, if networked.
- [ ] The fix holds on the lowest target device.
- [ ] The fix holds with sound off and in grayscale.
- [ ] No new instance, connection, or tween leaks after 60 seconds.

If the fix only works in the editor and not in a live client, it is not fixed.

## 13. False fixes

These feel like progress and usually make the diagnosis harder:

- Adding bloom to fix flat lighting.
- Adding particles to fix a missing impact frame.
- Adding camera shake to fix weak animation.
- Adding fog to hide bad geometry.
- Adding saturation to fix weak value structure.
- Adding more UI to fix unclear UI.
- Adding more props to fix an empty map.
- Raising the budget to fix an unoptimized effect.
- Blaming the engine before profiling the scene.

## 14. Diagnostics QA

- [ ] The symptom is reproducible from a written recipe.
- [ ] The cause is stated as a mechanism, not a vibe.
- [ ] One variable changed at a time.
- [ ] Before/after captured from the same camera and device.
- [ ] Frame time measured, not estimated.
- [ ] The fix did not trade readability for polish.
- [ ] The fix did not move the problem to mobile.
- [ ] The fix is recorded with its cause.
- [ ] The remaining unknowns are stated honestly.
