# 28 — Audio implementation in Roblox

`references/13-audio-design.md` decides what the game sounds like. This reference decides how it runs: which objects own which sounds, how they are pooled, how music layers stay in sync, how ducking works without fighting itself, and how to keep audio from leaking or spiking.

## 1. The implementation contract

```text
Bus:          master / music / SFX / UI SoundGroups
Owners:       client (UI, local feedback) vs server (world, replication)
World:        RollOffMode, min/max distance, emitter host
2D:           SoundService descendants, no spatial rolloff
Pool:         one-shot counts, steal policy, cleanup
Music:        loop points, layer sync, crossfade duration
Ducking:      trigger, depth in dB, attack/release, who restores
Preload:      SoundIds loaded before combat
Budgets:      concurrent sounds, 3D loops, memory
```

If a sound has no owner, it will leak on respawn. If a bus has no group, the player cannot mute it.

## 2. Object model

```text
SoundService
├── SoundGroups/          (created in Studio; one per bus)
│   ├── Music
│   ├── SFX
│   └── UI
└── Folder (2D sounds)
Sound (3D)                parented to a BasePart or Attachment
Sound (2D)                parented to SoundService or a descendant
SoundEffect               child of a Sound or SoundGroup
```

| Object | Job | Watch |
|---|---|---|
| `Sound` | one clip, spatial or 2D | parent decides 3D vs 2D |
| `SoundGroup` | bus volume, shared effects | a Sound belongs to one group |
| `SoundEffect` | reverb, EQ, distortion, pitch shift | effects on groups apply to every child |
| `TweenService` | fades, ducking, crossfades | cancel/restart safely |
| `ContentProvider` | preloading | load before the first play |

- A `Sound` is **3D only when parented under a `BasePart` or `Attachment`**. A `Sound` in `SoundService` or `PlayerGui` is 2D.
- One-shot world sounds need an emitter host. `patterns/SoundKit.luau` pools hidden anchored parts and never creates hosts during combat.
- A `SoundGroup` has one `Volume`; route every sound to exactly one bus so the settings menu can mute it.
- Put UI and music in `SoundService` (or a folder there) so they survive character respawns and streaming.

## 3. Sound property sheet

| Property | Use |
|---|---|
| `SoundId` | `rbxassetid://…`; empty until loaded |
| `Volume` | per-sound level; keep headroom, mix with groups |
| `PlaybackSpeed` | pitch + duration; also changes `TimeLength` effectively |
| `Looped` | music, ambience, loops |
| `TimePosition` | seek; sync layers before or after `Play` |
| `Playing` | read state; `Play()` / `Stop()` / `Pause()` / `Resume()` |
| `RollOffMode` | `Inverse`, `Linear`, `LinearSquare`, `InverseTapered` |
| `RollOffMinDistance` | full volume inside this radius |
| `RollOffMaxDistance` | silent beyond this radius |
| `SoundGroup` | bus routing |
| `PlayOnRemove` | play then destroy with `Debris`; avoid in pooled systems |

- `PlaybackSpeed` changes pitch; do not use it to time-stretch music.
- Set `RollOffMinDistance` to roughly the visual reach of the event and `RollOffMaxDistance` to 2–4× that, then verify on a phone speaker.
- `Inverse` is the default all-rounder; `Linear` reads better for UI-like positional cues; square curves feel abrupt.
- `SoundService.RolloffScale` is a global multiplier; prefer per-sound distances unless the whole game needs rebalancing.

## 4. One-shots: pool, don't create

- Preallocate **12–16 world slots** and **6–8 UI slots** on mobile; double on PC if measured.
- On play: acquire a free slot, set `SoundId`, configure, move the emitter, `Play()`. Never `Instance.new("Sound")` on impact.
- If the pool is full, cut the sound **closest to finishing**, not the oldest. It removes the least remaining audio.
- Free a slot on `Ended`, and also with a time-based fallback. A sound that fails to load never fires `Ended` and would leak a slot forever.
- `SoundKit` uses `os.clock()` expiry, one per-frame sweep across all slots, and a fallback duration when `TimeLength == 0`. If the asset is not loaded yet (`IsLoaded == false`), a `Loaded:Once` listener extends the expiry once the real length arrives; a sound that is already loaded with `TimeLength == 0` (failed or silent asset) keeps the fallback expiry instead of leaking the slot. `playWorld`/`play2D` validate the `SoundId` before acquiring a slot, so a bad call never preempts a playing sound. Per-play options fall back to constructor defaults, and each play resets `SoundGroup` so a one-off routing override cannot leak to the next sound that reuses the slot.
- Do not put loops in a one-shot pool. Loops are owned by the system that starts them (ambience zone, weapon hum, boss phase) and must stop on death, respawn, and zone exit.

```lua
-- One-shot with fallback expiry (the idea behind SoundKit)
sound.SoundId = id
sound.Volume = volume
sound.PlaybackSpeed = basePitch * (1 + (math.random() * 2 - 1) * variance)
sound:Play()

local length = sound.TimeLength
if length <= 0 then
    length = 1.5 -- unloaded or failed; free the slot anyway
end
slot.expiresAt = os.clock() + length / math.max(0.05, sound.PlaybackSpeed) + 0.1
```

## 5. Music: layers, loops, crossfades

### 5.1 Layered music

- Author **2–4 stems** with identical length, tempo, and loop points: base, tension, combat, stinger bed.
- Start all stems in the same frame with `Looped = true`, `Volume = 0` except the base, then tween volumes. Never start a layer mid-song.
- To stay in sync after a seek, set `TimePosition` on every stem to the same value before playing.
- Stingers are one-shots on the Music bus; they duck nothing unless explicitly designed to.
- Verify the loop seam with the Music bus soloed. A 20 ms gap is audible on headphones.

### 5.2 Crossfade

```text
outgoing: volume → 0 over 0.6–1.5 s, then Stop()
incoming: TimePosition = 0; Play(); volume 0 → target over the same window
overlap:  equal-power or linear; keep both on the Music bus
```

- Do not cut music on a hard scene transition unless the cut is the point.
- Keep one crossfade owner. Two systems fading the same SoundGroup will fight.

### 5.3 Ducking

- Duck the Music group by **3–6 dB** under critical cues or voice, attack **0.05–0.15 s**, hold for the cue, release **0.3–0.8 s**. In linear gain, 3 dB is a factor of 0.71 and 6 dB is 0.50, so the duck factor is 0.29–0.50.
- Keep the **player-set level** and the **duck factor** separate; never read the ducked `Volume` back as the base. Use a **generation token** so overlapping triggers do not restore early:

```lua
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local musicGroup = SoundService:WaitForChild("Music") :: SoundGroup
local playerLevel = musicGroup.Volume -- saved setting; only the settings menu writes this
local duckFactor = 1
local generation = 0

local function applyMusicVolume(duration)
    TweenService:Create(musicGroup, TweenInfo.new(duration), {
        Volume = playerLevel * duckFactor,
    }):Play()
end

local function setMusicLevel(level) -- call from the settings slider
    playerLevel = math.clamp(level, 0, 1)
    applyMusicVolume(0.1)
end

local function duck(factor, hold) -- factor 0.5 ≈ 6 dB, 0.71 ≈ 3 dB
    generation += 1
    local mine = generation
    duckFactor = math.clamp(factor, 0, 1)
    applyMusicVolume(0.1)
    task.delay(hold, function()
        if mine == generation then
            duckFactor = 1
            applyMusicVolume(0.5)
        end
    end)
end
```

- `factor` is a linear multiplier, not a raw volume subtraction; the same code then works at any master volume. A slider move during a duck updates `playerLevel` without cutting the duck short.
- Do not duck UI clicks or footsteps. Ducking is for speech, major stingers, and critical telegraphs.

## 6. Spatial audio configuration

| Event | Min distance (studs) | Max distance (studs) | Mode |
|---|---|---|---|
| Footstep | 3–5 | 25–35 | Inverse |
| Melee impact | 5–8 | 40–60 | Inverse |
| Explosion | 12–20 | 120–200 | InverseTapered |
| Boss roar | 20–30 | 200+ | Inverse |
| Pickup (2D) | n/a | n/a | SoundService |
| Ambience bed (2D) | n/a | n/a | SoundService |

- World sounds that matter to gameplay (boss wind-up, off-screen ultimate) need a **2D layer** as well, typically quieter and on a different bus. A 3D cue behind the camera is not a cue.
- Roblox `SoundService` exposes `OcclusionEnabled`, `DiffractionEnabled`, and `AcousticSimulationEnabled`. They improve walls and corners but cost CPU: enable deliberately, measure on the lowest device, and never rely on them instead of rolloff and mix discipline.
- `Sound` with `RollOffMode = Inverse` at very low `RollOffMinDistance` can be deafening at point-blank; set the minimum to the event's visual radius, not `0`.
- `SoundGroup` effects (reverb, EQ) apply to all sounds in that group. Put a cave reverb on a separate `SFX_Cave` `SoundGroup`, route that zone's sounds to it, and leave the global SFX bus dry.

## 7. Loading and cleanup

- Preload critical `Sound` instances with `ContentProvider:PreloadAsync({ soundInstance, ... })` during the loading screen. Preload by instance when the sounds already exist; preload asset IDs only when you cannot hold the instances.
- After preload, confirm `sound.IsLoaded` for the handful of cues that must fire on frame 0.
- Stop loops on `CharacterRemoving` / death / zone change; disconnect their connections; clear the owning table.
- When a streamed-out part is removed, its child `Sound` goes with it. Music, UI, and cross-zone cues belong in `SoundService`.
- Destroy pooled folders on player teardown; do not leave orphan emitters in the workspace.
- If a sound is replaced by `SoundId = newId`, call `Stop()` first and reset `TimePosition` to 0.

## 8. Mixing and settings

- Four sliders: Master, Music, SFX, UI. Map them to `SoundGroup.Volume` values; save per player.
- A slider at 0 must silence that bus completely, not rely on the master.
- On/off toggles for music and SFX should be separate; do not force players to mute everything to silence music.
- Do not boost sources past 0 dBFS to compensate for a quiet mix; raise the group, lower the outlier.
- Test on a phone speaker, headphones, and muted. If gameplay fails muted, visual cues are missing.

## 9. Performance budgets

| Metric | Mobile | PC |
|---|---|---|
| Concurrent one-shots | 12–16 | 24–32 |
| 3D loops | 6–8 | 12–16 |
| UI sounds per second | 4–6 | 6–8 |
| Sound assets in memory | < 30 MB | < 80 MB |
| Acoustic simulation | off unless measured | optional |
| Per-frame allocations in audio update | 0 | 0 |

- One update loop for all pools. Sweep expiry in that single loop, not a timer or `task.wait` loop per sound.
- Do not play a sound whose `Volume` is 0. Fade in first or skip it.
- Audio spikes often come from many simultaneous first-plays: preload and stagger by 10–30 ms if a burst is intentional.

## 10. QA checklist

- [ ] Every sound routes to exactly one bus; all four sliders work and save.
- [ ] One-shots come from a preallocated pool; pool exhaustion recycles the nearest-to-finishing slot.
- [ ] Fallback expiry frees slots when a sound fails to load.
- [ ] Loops stop on death, respawn, and scene change.
- [ ] Music stems share length and loop points and start in the same frame.
- [ ] Crossfades have one owner and finish with the old track stopped.
- [ ] Ducking uses a generation token and restores to the pre-duck level.
- [ ] Critical 3D cues have a 2D layer.
- [ ] `RollOffMinDistance` matches the event's visual reach.
- [ ] Acoustic simulation is enabled only where measured.
- [ ] Critical sound instances are preloaded and `IsLoaded` before combat.
- [ ] Concurrent sound counts are inside budget on the lowest phone.
- [ ] UI and music live in `SoundService` and survive respawn/streaming.
- [ ] The game is playable with sound off.
