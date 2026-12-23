# 13 — Audio design

Sound is the cheapest, highest-impact polish in Roblox, and the most neglected. A grey box with good sound feels expensive. A beautiful map with silence feels dead.

This reference covers the sound design stack, spatial audio, mixing, music, ambience, UI audio, and the performance rules that keep it all running.

## 1. The audio contract

```text
Mood:        one sentence
Priority:    what must always be audible (gameplay cues)
Layers:      transient / body / tail per action
Space:       close, mid, far; reverb and rolloff
Music:       loop, intensity layers, crossfade
Ambience:    per biome / zone
Silence:     where the game intentionally stops
Mix:         master / music / SFX / UI / voice buses
Budget:      concurrent sounds, memory, 3D loops
Accessibility: subtitles, visual cues, mute
```

If the player cannot tell what happened with their eyes closed, the audio is doing its job.

## 2. The three-layer action sound

Every impactful action is three sounds, offset in time:

| Layer | Content | Timing |
|---|---|---|
| Transient | click, crack, whoosh, snap | 0 ms |
| Body | thud, boom, crunch, splash | 0–30 ms |
| Tail | debris, ring, reverb, air | 40–120 ms |

Rules:

- The transient tells the player **what**; the body tells them **how hard**; the tail tells them **where**.
- Do not stack three sounds at 0 ms; it becomes a click.
- The tail carries scale. A big hit has a longer tail, not a louder transient.
- Layer count is a design decision. Three is usually enough.

## 3. Sound design by event

| Event | Layers | Notes |
|---|---|---|
| Light hit | sharp transient + short body | bright, 0.15–0.25 s |
| Heavy hit | transient + deep body + debris tail | 0.4–0.8 s, low end |
| Explosion | crack + sub boom + debris + rumble | delay tail 0.08–0.15 s |
| Slash | whoosh + metallic ring | ring follows contact |
| Footstep | scuff + weight | vary per surface |
| Jump | cloth/effort + land | land is the loud one |
| Pickup | chime + sparkle | pitch rises with rarity |
| Heal | soft swell + shimmer | gentle, not triumphant |
| UI click | short, dry, quiet | never fatiguing |
| Boss roar | layered growl + room shake | unique per phase |

## 4. Spatial audio

3D sounds must be parented to a `BasePart` or `Attachment` in the world.

```lua
local sound = Instance.new("Sound")
sound.SoundId = "rbxassetid://SOUND_ID"
sound.Volume = 0.6
sound.RollOffMode = Enum.RollOffMode.InverseTapered
sound.RollOffMinDistance = 8
sound.RollOffMaxDistance = 120
sound.Parent = attachment
sound:Play()
```

Rules:

- `RollOffMode`: `InverseTapered` for most world sounds, `Linear` for controlled zones, `LinearSquare` for tight falloff.
- `RollOffMinDistance` is where the sound is full volume; `RollOffMaxDistance` is where it dies.
- Do not use 3D sound for UI or music.
- Attenuate by occlusion when possible; a sound through a wall should be duller, not just quieter.
- Cap concurrent 3D sounds; a battlefield of 40 loops will clip and cost.

## 5. Mixing

Roblox has no full mixer, but `SoundGroup` gives you buses.

- Create `Master`, `Music`, `SFX`, `UI`, `Voice` groups under `SoundService`.
- Route every sound to a group; never leave sounds on the default group in a large game.
- Set `SoundGroup.Volume` from the settings menu.
- Duck music during dialogue and boss intros with a tween, not a cut.
- Keep gameplay cues above music. If the player cannot hear the telegraph, the mix is wrong.
- Use `SoundService:SetSoundEnabled(false)` for a hard mute, and restore it for accessibility.

**Loudness discipline:**

- Normalize source files before import; a quiet file forces the whole mix down.
- Leave headroom; clipping is permanent.
- Transient peaks can be louder than sustained beds.
- Test on a phone speaker, not just headphones.

## 6. Reverb and space

- Use `ReverbSoundEffect` on a group for caves, halls, and tunnels.
- Small room: short decay, low wet. Cave: long decay, high wet.
- Change reverb at thresholds (door, cave mouth), not gradually across open space.
- Do not put reverb on UI or critical gameplay cues.

## 7. Music

- One loop per mood, not one track for the whole game.
- Layer intensity: explore → combat → boss.
- Crossfade over 1–2 s, not a hard cut.
- Let silence do work. Constant music is exhausting.
- Stingers for discovery, danger, and reward; keep them short.
- Loop points must be seamless; test the seam.

Adaptive music pattern:

```text
Explore stem   always playing, low
Combat stem    fades in over 1.5 s on aggro
Boss stem      replaces combat, unique per boss
Victory sting  one-shot, ducks music 30% for 2 s
```

## 8. Ambience

- Each biome/zone gets an ambience bed: wind, water, insects, crowd, machinery.
- Ambience is low and wide; it should not mask cues.
- Add occasional one-shots (bird, drip, creak) to break repetition.
- Silence is an ambience. Use it before a scare or a reveal.
- Crossfade ambience at biome thresholds.

## 9. UI and feedback audio

- UI clicks: dry, short, quiet, consistent.
- Confirm, cancel, error: three distinct sounds, not one.
- Reward: a short ascending motif; reserve the big sound for the hero moment.
- Damage numbers and health changes get subtle ticks, not a symphony.
- Never autoplay loud audio on join; respect the player's volume.

## 10. Accessibility

- Subtitles for voiced audio.
- Visual cues for important sounds (telegraph, off-screen threat).
- Separate volume sliders for master, music, SFX, UI.
- Mono option for players with hearing loss in one ear.
- Do not encode critical information in pitch or stereo alone.
- Test with sound off; the game must still be playable.

## 11. Audio performance

| Metric | Target |
|---|---|
| Concurrent sounds | < 16 mobile, < 32 PC |
| 3D loops active | < 8 |
| Sound memory | < 30 MB mobile |
| Reverb effects active | 1–2 |
| UI sounds per second | < 6 |

- Pool and reuse `Sound` instances; do not create one per hit.
- `Debris:AddItem(sound, sound.TimeLength + 0.5)` for one-shots.
- Stop loops on death, respawn, and scene change.
- Preload critical sounds with `ContentProvider:PreloadAsync`.

## 12. Source files and import limits

Roblox validates audio at upload. Design inside the limits instead of discovering them after a bounce:

| Limit | Value |
|---|---|
| File size | < 20 MB |
| Duration | < 7 minutes |
| Sample rate | ≤ 48 kHz |
| Channels | Mono, stereo 2.0, 3.0, or 5.1 |
| Formats | `.mp3`, `.ogg`, `.wav`, `.flac` |

- A 12-minute music loop is not uploadable. Split it into a 3–4 minute loop plus intensity stems.
- A 20 MB ambient bed is usually an uncompressed 48 kHz stereo WAV. Deliver a 44.1 kHz OGG and keep the source outside Roblox.
- Do not upsample a 22 kHz source to 48 kHz and call it remastered.
- Normalize with headroom; clipping is permanent. Keep peaks below 0 dBFS and let the game mixer, not the source file, set the final level.
- Loop points must be sample-accurate. Test the seam with the music bus soloed.
- Keep transient layers short. A 2-second tail on every footstep becomes mud at 16 concurrent sounds.

Roblox also exposes acoustic simulation on `SoundService`:

```lua
SoundService.OcclusionEnabled = true
SoundService.DiffractionEnabled = true
SoundService.AcousticSimulationEnabled = true
```

`VolumetricAudio` is a Studio-set property (not scriptable). Acoustic simulation improves walls and corners but costs CPU; enable it deliberately, measure on the lowest device, and do not rely on it to fix a sound that has no rolloff or mix discipline.

## 13. Worked mix and memory budget

A phone-first co-op action RPG with four players in one arena, a 16-voice mobile SFX pool, and 0.6 s average sound length:

| Quantity | Arithmetic | Budget consequence |
|---|---|---|
| One light hit voice stack | transient 0.2 s + body 0.35 s + tail 0.5 s | 3 voices, staggered so the tail starts after the transient |
| 4 simultaneous hits | `4 × 3 = 12` voices at the peak | still inside 16, with almost no headroom |
| 4 players attacking continuously | average 3 hits/s per player, ~0.6 s average voice | ~`4 × 3 × 0.6 ≈ 7.2` voices average, but bursts hit 16+ |
| Extra ambience bed | 1–2 low loops | separate from the one-shot pool; count them in the total |
| Result above 16 | must be resolved by priority | drop the oldest/least important tail first, never drop a critical telegraph |

Rules for that budget:

- Pool `Sound` instances (see [`patterns/SoundKit.luau`](../patterns/SoundKit.luau)) and cap concurrency. `Instance.new("Sound")` on every hit allocates at the exact moment the frame cannot afford it.
- Rank cue priority: gameplay telegraph/confirm > player hit body > cosmetic debris tail > ambience flourish. When the pool is full, recycle the voice closest to finishing.
- A 3-minute stereo 44.1 kHz 16-bit WAV is `44,100 × 2 channels × 2 bytes × 180 s ≈ 31.8 MB`, which exceeds the upload limit. At 128 kbps OGG the same duration is about `2.9 MB`; keep source WAVs outside Roblox and import compressed, trimmed loops.
- Adaptive music uses 2–4 synchronized stems of 2–4 minutes each, not one 7-minute track. Fade combat in over 1.5 s and duck music during dialogue rather than hard-cutting it.
- Preload critical cues before the first fight (`ContentProvider:PreloadAsync`), keep loop counts low, and stop loops on death/scene change so nothing leaks into the next session.

## 14. Audio failure patterns and fixes

| Failure | What the player hears | Fix |
|---|---|---|
| Every hit creates a `Sound` and a part | Stutter/GC hitch; quieter feedback on low-end phones | Preallocate emitter parts and a pooled `Sound` kit; reuse slots |
| World sound parented to the folder or `PlayerGui` | It plays flat 2D or never spatially | Parent 3D sounds to a `BasePart`/`Attachment`; UI to `SoundService` |
| All three layers start at 0 ms | One muddy click; weight disappears | Offset body 0–30 ms and tail 40–120 ms; stagger by impact size |
| One loop for the whole game | Fatigue; mood and combat lose contrast | Per-mood loops and intensity stems, crossfaded |
| Critical cue buried under music or ambience | Telegraphed attack feels unfair | Reserve mix space/priority for gameplay cues; duck music on dialogue |
| No visual cue for key sound | Sound-off or hearing-impaired players miss the tell | Pair important cues with icon/telegraph; subtitles for voice |
| Pitch or stereo alone carries meaning | Unreadable on mono or muffled speakers | Add shape/text/position cues; provide mono option |
| Loud transient or unnormalized source | Clipping and listener fatigue on phone speaker | Normalize with headroom, test on phone speaker, keep master off clip |
| Audio hard-cuts on scene change or death | Obvious seam, lingering loop, or loud pop | Stop/fade within 0.1–0.3 s; clean up pooled slots |
| UI click on every drag/tick | Annoying; players mute the game | Rate-limit UI ticks; make them quiet and dry |
| Unloaded one-shot parked forever | Pool starves after a few plays | Use load-aware expiry/fallback so failed loads still free the slot |
| No mute/slider hierarchy | Accessibility failure and player frustration | Master, music, SFX, UI, voice buses with immediate effect |

## 15. Audio QA

- [ ] Every action has transient + body + tail.
- [ ] The contact frame matches the sound.
- [ ] Critical cues are audible over music.
- [ ] 3D sounds roll off and do not play through walls unnaturally.
- [ ] UI sounds are quiet and consistent.
- [ ] Music loops seamlessly and crossfades.
- [ ] Ambience changes per zone.
- [ ] Silence is used intentionally.
- [ ] Mix bus and volume sliders work.
- [ ] Mute and mono work.
- [ ] The game is playable with sound off.
- [ ] Concurrent sound count is inside budget.
- [ ] No sound leaks after death or scene change.
- [ ] Every imported file is < 20 MB, < 7 minutes, ≤ 48 kHz, and a supported format.
- [ ] Acoustic simulation is enabled only where measured.
- [ ] Tested on a phone speaker.
