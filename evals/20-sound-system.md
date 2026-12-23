# Case 20 — Audio system that survives a busy boss fight

**Focus:** Sound object model, pooling, concurrency, music layers, ducking, spatial config, preloading, cleanup.

## Prompt

```text
Use roblox-apex. Design the audio implementation for a phone-first co-op boss
fight: melee hits, boss roars, explosions, a three-stem adaptive music track,
ducking under boss callouts, UI sounds, and a mute/settings menu. The current
game creates a new Sound on every hit, has no buses, the music layers drift out
of sync, and sounds leak after respawn. Give me the object model, property
values, pooling rules, music sync and crossfade, ducking logic, spatial
settings, preload list, cleanup, budgets, and QA. No per-hit Instance.new, no
unpooled one-shots, and no claim of listening tests you did not run.
```

## Must include

- An **implementation contract**: buses, owners, pool, music, ducking, preload, budgets.
- **Object model**: `SoundService`, `SoundGroup` buses, 3D vs 2D parenting.
- **Property sheet** with real names: `RollOffMode`, `RollOffMinDistance`, `RollOffMaxDistance`, `PlaybackSpeed`, `Looped`, `TimePosition`, `SoundGroup`.
- **Pooling**: preallocated world/UI slots, steal nearest-to-finishing, fallback expiry when `TimeLength == 0`.
- **Music**: identical-length stems, same-frame start, sync via `TimePosition`, crossfade owner.
- **Ducking**: 3–6 dB, generation token, attack/release, restore to player-set level.
- **Spatial table**: min/max distances per event type; 2D layer for critical off-screen cues.
- **Preload**: `ContentProvider:PreloadAsync`, `IsLoaded` check before combat.
- **Cleanup**: stop loops on death/respawn/zone exit; music/UI in `SoundService`.
- **Budgets**: concurrent one-shots, 3D loops, UI sounds/s, memory.
- Honest note about what needs a phone-speaker, headphone, or mute test.

## Must avoid

- `Instance.new("Sound")` at the moment of impact.
- Sounds with no `SoundGroup` or no cleanup owner.
- Restarting music layers mid-song to change intensity.
- Ducking without a token, so overlapping triggers restore early.
- `RollOffMinDistance = 0` on a loud impact.
- Putting music on a part that streams out.
- Claiming a listening test that was not run.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Performance | Pooled one-shots, concurrency caps, zero per-hit allocation |
| Specificity | Property names, distances, dB, seconds, and counts are concrete |
| Animation | Ducking attack/release and music crossfades are timed |
| Palette | Mix buses and priority tiers are coherent |
| Honesty | Separates design from unrun listening/device tests |

## Pass bar

Apex Score ≥ 85, no hard fails, and the plan can be implemented with `SoundKit.luau` plus one music controller without per-hit allocation.
