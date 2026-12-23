# 18 — Platform limits and asset specs

Roblox is not a generic game engine. Every asset passes through upload validation, a texture budget, a triangle cap, an audio import limit, or a replication rule. A beautiful spec that violates one of these is not shippable.

This reference is the **fact layer**: verified engine and platform limits, the design response to each, and the pre-flight checks that catch a violation before upload. Use it with `04-modeling.md`, `10-character-art.md`, `13-audio-design.md`, and `14-ui-ux-systems.md`.

> Limits change. The numbers below were verified against the Roblox Creator documentation and the local API dump on 2026-12-10. Re-check the linked page before a large production commitment. If a limit cannot be verified, write “unverified” instead of inventing a number.

## 1. Scale and units

| Fact | Value | Consequence |
|---|---|---|
| 1 stud | 0.28 m | A 5-stud character is 1.4 m; a 20-stud door is 5.6 m |
| Default avatar height | ≈5 studs | The only scale reference that matters in every screenshot |
| Default WalkSpeed | 16 studs/s | A 1-second stride covers 16 studs |
| Default JumpPower | 50 | ≈6.4 studs of jump height, ≈0.51 s airtime, ≈8.1 studs horizontal |
| Default gravity | 196.2 studs/s² | Tune jump arcs against this, not against a guessed number |
| Terrain voxel | ≈4 studs | Terrain detail below 4 studs is not representable |
| Standard R15 body | 15 mesh objects | A “character mesh” is a set, not a single object |

Design in studs, document in studs, and convert to meters only in the final spec. Mixing the two is how doors end up 2 m tall next to a 1.4 m avatar.

## 2. Mesh and model hard limits

| Limit | Value | Source |
|---|---|---|
| Triangles per mesh object | **20,000** | [General modeling specifications](https://create.roblox.com/docs/art/modeling/specifications) |
| Triangles per rigid accessory | **4,000** | [Rigid accessory specifications](https://create.roblox.com/docs/avatar/rigid-accessories/specifications) |
| Materials per mesh object | **1** | [Texture specifications](https://create.roblox.com/docs/art/modeling/texture-specifications) |
| Bone influences per vertex | **4** | [General modeling specifications](https://create.roblox.com/docs/art/modeling/specifications) |
| UV sets | **1**, all UVs inside 0:1 | [Texture specifications](https://create.roblox.com/docs/art/modeling/texture-specifications) |
| Geometry | Watertight, no exposed holes/backfaces, no n-gons, non-zero volume | [General modeling specifications](https://create.roblox.com/docs/art/modeling/specifications) |

### 2.1 The design response

- **20k cap:** split a hero into logical mesh objects (body, coat, weapon, hair) or bake microdetail into a normal map. Never ship a 20k prop that is 3 studs tall.
- **4k accessory cap:** silhouette first. An accessory is read at 20–40 studs, not in a turntable. Spend the budget on the outline, not on stitching.
- **One material per mesh:** split by material family. Five materials means five mesh objects, not one mesh with five looks. Atlas textures when the meshes share a family.
- **Four influences:** weight paint deliberately. Extra influences do not survive the upload, and the result is a collapse you did not author.
- **Watertight/no n-gons:** check before export. A non-watertight mesh may import and then fail validation or collide unpredictably.
- **Single UV set:** do not plan a second UV channel for lightmaps or decals. Bake the look into one atlas.

### 2.2 Mesh budgets that leave headroom

These are production targets, not engine caps. They assume a phone-first game and several assets on screen.

| Asset | Mobile target | PC target | Texture |
|---|---|---|---|
| Hero character (all parts) | 5k–10k | 10k–25k | 1024–2048 |
| Enemy | 3k–8k | 8k–15k | 512–1024 |
| Crowd NPC | 1k–3k | 3k–6k | 256–512 |
| Weapon | 1k–3k | 3k–6k | 512–1024 |
| Hero prop | 800–2k | 2k–5k | 512–1024 |
| Small prop | 150–600 | 600–1.5k | 256–512 |
| Environment module | 200–1k | 1k–3k | 512 |
| Foliage card | 2–8 tris | 2–8 tris | 256–512 |

A character made of five 4k mesh objects is a 20k character; the 20k cap is per mesh, not per character. Budget the whole character, then split it.

## 3. Avatar-specific limits

| Limit | Value | Source |
|---|---|---|
| Character body mesh objects | **15** | [Character body specifications](https://create.roblox.com/docs/avatar/character-bodies/specifications) |
| Total body triangle budget | **10,742** | Character body specifications |
| Dynamic head | 4,000 tris | Character body specifications |
| Torso (upper + lower) | 1,750 tris | Character body specifications |
| Each arm / leg | 1,248 tris | Character body specifications |
| Advanced R15 optional bones | up to **37** | Character body specifications |
| Marketplace body/accessory texture | ≤ **2048×2048** | Character body specifications |
| Avatar height (Classic) | ≈4.75 studs | Rigid accessory specifications |
| Avatar height (Slender) | ≈5.25–6.25 studs | Rigid accessory specifications |
| Avatar height (Normal) | ≈5.75–6.5 studs | Rigid accessory specifications |

Rules that follow from the table:

- Do not treat a 10k body as a failure. It is close to the published ceiling.
- Do not add 37 bones because they exist. Every bone must be animated or it is memory and rigging risk.
- Do not paint a 4k texture for a Marketplace accessory. It will be downscaled.
- Match the body scale (Classic / Normal / Slender) before modeling accessories. A hat fitted to Classic floats on Normal.

### 3.1 Attachment names

In-game accessories attach through named `Attachment` objects. The names below are the runtime contract:

```text
HatAttachment              HairAttachment
FaceFrontAttachment        FaceCenterAttachment
NeckAttachment             BodyFrontAttachment
BodyBackAttachment         WaistFrontAttachment
WaistCenterAttachment      WaistBackAttachment
RightShoulderAttachment    LeftShoulderAttachment
RightCollarAttachment      LeftCollarAttachment
RightGripAttachment        LeftGripAttachment
```

The **import** pipeline is different: source mesh objects named with the `_Att` suffix (for example `FaceFront_Att`) are converted to `Attachment` objects when importing a character body. Do not confuse the source naming convention with the runtime attachment name.

## 4. Texture specs

| Limit / rule | Value | Source |
|---|---|---|
| Supported upload formats | `.png`, `.jpg`, `.tga`, `.bmp` | [Texture specifications](https://create.roblox.com/docs/art/modeling/texture-specifications) |
| Maximum standalone texture | 4096×4096 | Texture specifications |
| PBR UV texture space | 1024×1024 per map set | Texture specifications |
| Marketplace body/accessory texture | 2048×2048 | Character body / rigid accessory specs |
| Recommended for 5×5 studs | 256×256 | Texture specifications |
| Recommended for 10×10 studs | 512×512 | Texture specifications |
| Recommended for 20×20 studs | 1024×1024 | Texture specifications |
| Normal map format | OpenGL tangent-space | Texture specifications |
| Roughness / metalness / emissive | 8-bit grayscale | Texture specifications |

### 4.1 Texel density arithmetic

Texel density is pixels per stud. A 1024 texture on an 8-stud face is 128 px/stud. A 512 texture on the same face is 64 px/stud. Pick one density for a zone and hold it:

```text
texel density = texture resolution / surface size in studs
```

At gameplay distance, 64–128 px/stud is enough for most surfaces. A 2048 texture on a 2-stud prop is wasted memory; a 256 texture on a 20-stud wall is wallpaper. Use tiling materials and trim sheets for large architecture instead of one giant unique atlas.

### 4.2 PBR map rules

- Every map in a `SurfaceAppearance` should be the same resolution as the color map. Mixed sizes are resampled and can shift.
- Author at 1024 for hero props; 512 for standard props; 256 for small props and crowds.
- `SurfaceAppearance.AlphaMode` default is **`Overlay`**, not `Opaque`. Use:
  - `Overlay` to reveal `MeshPart.Color` through transparency (skin tints, decals).
  - `Transparency` for hard-edged cutouts such as foliage and lace; set `MeshPart.Transparency = 0` so opaque regions keep depth sorting.
  - `TintMask` when the alpha channel should control where `SurfaceAppearance.Color` applies.
  - `Opaque` only when you have enabled the beta and need to ignore the alpha channel.
- `EmissiveStrength` on Marketplace items must stay between 0 and 40.
- One `SurfaceAppearance` per mesh object. Multiple materials mean multiple mesh objects or a texture atlas.

## 5. Audio import limits

| Limit | Value | Source |
|---|---|---|
| File size | **< 20 MB** | [Audio assets](https://create.roblox.com/docs/audio/assets) |
| Duration | **< 7 minutes** | Audio assets |
| Sample rate | **≤ 48 kHz** | Audio assets |
| Channels | Mono, stereo 2.0, 3.0, or 5.1 | Audio assets |
| Formats | `.mp3`, `.ogg`, `.wav`, `.flac` | Audio assets |

Design responses:

- A 12-minute music loop is not uploadable. Split it into a 3–4 minute loop plus intensity stems, or loop a shorter bed with variation.
- A 20 MB ambient bed is usually a 48 kHz stereo WAV that should have been a 44.1 kHz OGG. Compress before upload.
- Do not upsample a 22 kHz source to 48 kHz and call it remastered.
- Keep transient layers short; a 2-second tail on every footstep becomes mud at 16 concurrent sounds.

## 6. UI and safe area

`ScreenGui` exposes the platform-safe-area contract directly:

| Property / enum | Use |
|---|---|
| `ScreenInsets = DeviceSafeInsets` | Keep UI out of the device notch and rounded corners |
| `ScreenInsets = CoreUISafeInsets` | Keep UI inside the core UI safe area (topbar and core overlays) |
| `ScreenInsets = TopbarSafeInsets` | Respect the topbar only |
| `ClipToDeviceSafeArea` | Clips descendants to the safe area; use with care |
| `IgnoreGuiInset` | Full-screen backgrounds only, never text or buttons |

Rules:

- Put interactive controls inside `CoreUISafeInsets` or add equivalent padding.
- Tap targets ≥ 44 px; 48 px is the working target. This is a design rule, not an engine cap.
- Body text 4.5:1 contrast; large text 3:1; icons 3:1.
- Test 360×640, 768×1024, 1920×1080, and 21:9. Test with the topbar visible.
- Never put a critical action under a notch, the topbar, or the mobile home indicator.
- Use `UIScale` for global scale, not per-element font inflation.

## 7. World, streaming, and replication

These are recommendations with verified API names, not engine caps:

| Concern | Setting | Guidance |
|---|---|---|
| Streaming | `Workspace.StreamingEnabled` | On for large or open worlds; test with slow network |
| Streaming radius | `StreamingTargetRadius` | 512–1024 studs; larger for open world, smaller for dense arenas |
| Minimum radius | `StreamingMinRadius` | 64–128 studs |
| Model streaming | `ModelStreamingMode` | Set per model; do not rely on defaults for persistent or quest geometry |
| Mesh collision | `CollisionFidelity` | `Box`/`Hull` for props; `PreciseConvexDecomposition` only where traversal needs it |
| Render cost | `RenderFidelity` | `Precise` for hero assets; `Automatic` for most; `Performance` for distant props |
| Query/touch | `CanQuery` / `CanTouch` | Off for decorative geometry |
| Shadows | `CastShadow` | Off for small props and anything that does not ground itself |

Replication rules that prevent “it looked fine in Studio” bugs:

- Server owns damage, currency, cooldowns, and hit results. The client may predict presentation.
- Cosmetic bursts belong on the client. Do not replicate a part per hit from the server.
- `UnreliableRemoteEvent` is for high-frequency, loss-tolerant presentation data, not for purchases or damage.
- `RemoteEvent` traffic is not free; batch and throttle.
- `workspace:GetServerTimeNow()` is the shared clock for server-side cooldown windows. Do not compare client `os.clock()` to server time.

## 8. Animation and rig limits

Verified API facts:

- `AnimationTrack.Speed` is read-only; use `AnimationTrack:AdjustSpeed(speed)`.
- `Humanoid:LoadAnimation` is deprecated; use `Animator:LoadAnimation(animation)`.
- `AnimationTrack.Priority` accepts `Enum.AnimationPriority` values; use the lowest priority that solves the problem.
- `AnimationTrack:GetMarkerReachedSignal(name)` is the correct way to fire gameplay events from a clip.
- A vertex can have at most 4 bone influences.
- An advanced R15 rig supports up to 37 optional bones, but every extra bone must earn its place.

Budget rules:

- 3–5 active animation tracks per character is a healthy target; more means blending is doing work you should bake.
- Do not run full-rate animators on 100 distant NPCs. LOD or disable.
- A 30 fps clip is the working convention for Roblox character animation. Match the clip's frame count to the intended duration.

## 9. Pre-flight checklist

Run this before any upload or “done” claim:

- [ ] Every mesh is ≤ 20,000 triangles; every rigid accessory is ≤ 4,000.
- [ ] Every mesh has one material; multi-material assets are split or atlased.
- [ ] Geometry is watertight, has volume, and has no n-gons.
- [ ] UVs are inside 0:1 and use one UV set.
- [ ] Every vertex has ≤ 4 influences and no zero-weight vertices.
- [ ] Character body is within 10,742 triangles total and matches a body scale.
- [ ] Marketplace textures are ≤ 2048; PBR maps are authored at 1024/512/256.
- [ ] `SurfaceAppearance.AlphaMode` is deliberate; cutouts use `Transparency` with `MeshPart.Transparency = 0`.
- [ ] Audio is < 20 MB, < 7 minutes, ≤ 48 kHz, and a supported format.
- [ ] UI respects `ScreenInsets`; tap targets are ≥ 44 px; contrast is checked.
- [ ] Streaming is on where needed and the radius is deliberate.
- [ ] Damage, currency, cooldowns, and hit results are server-authoritative.
- [ ] Every limit that shaped the design is written in the spec, not just obeyed silently.

If a user asks for an asset that violates a hard limit, do not silently comply. State the limit, give the closest conforming design, and show the trade-off. That is the difference between a render and a shippable Roblox asset.
