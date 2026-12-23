# Case 01 — Heavy fire slash

**Focus:** VFX, animation timing, readability, budget.

## Prompt

```text
Use roblox-apex. Build the heavy attack VFX for a fire greatsword in a
third-person action RPG. Phone-first, 4-player co-op. The swing is 40 frames
at 30 fps, contact on frame 14. The effect must read at 20 studs, must not
cover the boss telegraph, and must run at 60 FPS with four players attacking.
Give me the Luau, the emitter settings, and the sound design.
```

## Must include

- An **arc**: anticipation, contact, debris, linger, cleanup, with seconds or frames.
- **Contact on frame 14**, not "when it hits."
- **Layer table** with texture category, rate/emit, lifetime, speed, size, transparency, color, light emission, and budget.
- A **color language** for fire that differs from the game's other damage types.
- **Read at 20 studs**: core silhouette, no full-screen flash, does not cover the crosshair or telegraph.
- **Mobile variant**: what is halved or removed.
- **Cleanup/pooling** and a max-concurrent count.
- **Sound layers**: transient, body, tail, with variation.
- A short **spec block** that another artist could reproduce.
- Honest note about what was not tested in Studio.

## Must avoid

- A single `ParticleEmitter:Emit()` with no timing.
- Pure white/red default colors with no palette.
- A full-screen flash longer than two frames.
- More than ~120 peak particles on mobile with no LOD.
- "Add camera shake" on every part of the swing.
- Claiming a frame-rate test that was not run.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| VFX | Arc peaks exactly on frame 14; fire reads in grayscale; secondary layers do not obscure the hitbox |
| Animation | The VFX follows the actual blade path and recovery, not a generic burst |
| Readability | One dominant shape at 20 studs; telegraph remains visible |
| Performance | Explicit mobile budget and distance culling |
| Specificity | Every layer has numbers; the spec is copy-ready |

## Pass bar

Apex Score ≥ 85, no hard fails, and at least one clearly named anti-reference (e.g., "not a generic orange ball explosion").
