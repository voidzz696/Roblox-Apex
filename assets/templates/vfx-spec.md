# VFX Spec — [Effect Name]

## Identity

| Field | Value |
|---|---|
| Job | damage / heal / buff / movement / environment / UI |
| Owner | client (cosmetic) / server (state) |
| Trigger | animation marker / gameplay event / ambient |
| Duration | ___ s |
| Cooldown | ___ s |
| Max concurrent | ___ |

## Read

**What the player must understand in 100 ms:**

**Direction and source:**

**Scale relative to the avatar:** small / medium / hero

**Color language:** core / edge / accent. What shape backs up the color?

**What it must NOT obscure:** hitbox / crosshair / health bar / path.

## Arc

| Beat | Time | Layer | Notes |
|---|---|---|---|
| Anticipation | | | |
| Flash | | | |
| Core | | | |
| Debris | | | |
| Linger | | | |
| Consequence | | | |

## Layers

| Layer | Type | Settings |
|---|---|---|
| Core | ParticleEmitter / Beam / Trail / Mesh | |
| Body | ParticleEmitter | |
| Debris | ParticleEmitter | |
| Light | PointLight / SpotLight | |
| Distortion | Camera / ColorCorrectionEffect / DepthOfField | |
| Sound | 3 layers max | |

## Emitter settings

| Property | Value |
|---|---|
| Texture | |
| Rate / Emit | |
| Lifetime | |
| Speed | |
| SpreadAngle | |
| Acceleration | |
| Drag | |
| Size | |
| Transparency | |
| Color | |
| LightEmission | |
| LightInfluence | |
| Orientation | |
| Shape | |
| Rotation / RotSpeed | |
| ZOffset | |

## Budget

| Metric | Value |
|---|---|
| Peak live particles | |
| Transparent layers | |
| Dynamic lights | |
| Sounds | |
| Textures | |
| Mobile variant | |

## LOD / culling

- At 80 studs:
- At 150 studs:
- At 300 studs:
- Mobile:
- Cleanup:

## Sync

| Frame / time | Animation | VFX | Sound |
|---|---|---|---|
| contact | | | |
| +2 frames | | | |
| +0.2 s | | | |

## QA

- [ ] 100 ms read with sound off.
- [ ] Grayscale read.
- [ ] Arc present.
- [ ] Peak on contact frame.
- [ ] No full-screen flash > 2 frames.
- [ ] Culled at distance.
- [ ] Cleans up.
- [ ] 60 FPS with 10–20 copies.
- [ ] Uses the game's color language.
- [ ] Distinct from other damage types.

## Notes / iteration log

| Date | Change | Why |
|---|---|---|
| | | |
