# Audio recipes

Sound is the fastest way to make a grey box feel expensive. These recipes are concrete starting points: layer names, timing offsets, frequency ranges, and mix levels. Replace the source descriptions with your own recordings or licensed assets; do not ship a placeholder.

The rule: **transient tells the player what happened, body tells them how hard, tail tells them where.**

## 1. Impact stack

| Event | Layer | Source description | Offset | Length | Level |
|---|---|---|---|---|---|
| Light hit | transient | sharp click / wood crack | 0 ms | 40–70 ms | −6 dB |
| Light hit | body | short thud | 0–10 ms | 90–140 ms | −10 dB |
| Light hit | tail | small debris / air | 30–50 ms | 120–220 ms | −22 dB |
| Heavy hit | transient | metal crack + low snap | 0 ms | 60–90 ms | −3 dB |
| Heavy hit | body | deep thud / sub | 5–15 ms | 180–300 ms | −5 dB |
| Heavy hit | tail | debris + room ring | 60–100 ms | 300–600 ms | −16 dB |
| Explosion | crack | sharp transient | 0 ms | 80 ms | −2 dB |
| Explosion | sub | 40–70 Hz boom | 10–20 ms | 300–500 ms | −4 dB |
| Explosion | debris | rocks / glass | 80–140 ms | 500–900 ms | −14 dB |
| Explosion | rumble | low room tail | 150–250 ms | 800–1500 ms | −20 dB |
| Slash | whoosh | filtered noise sweep | 0 ms | 120–180 ms | −8 dB |
| Slash | ring | metallic resonance | contact | 180–350 ms | −14 dB |
| Block | impact | short wood/metal clack | 0 ms | 60–100 ms | −6 dB |
| Block | scrape | short grit | 10–30 ms | 100–180 ms | −18 dB |

- Use **one** transient per event. Stacking three transients at 0 ms makes a click, not a hit.
- The tail carries scale. A bigger hit gets a longer tail, not a louder transient.
- Vary pitch by ±3% and volume by ±2 dB so repeated hits do not machine-gun.
- For magic, replace the body with a tonal swell, but keep the transient.

## 2. Weapon sounds

| Action | Layers | Timing |
|---|---|---|
| Draw | cloth + metal slide + settle | 0 / 40 / 180 ms |
| Sheathe | metal slide + click | 0 / 160 ms |
| Swing light | whoosh + cloth | 0 / 30 ms |
| Swing heavy | low whoosh + air + handle creak | 0 / 20 / 80 ms |
| Reload mag out | mag release + mag slide + hand tap | 0 / 60 / 220 ms |
| Reload mag in | insert + palm seat + bolt | 0 / 120 / 260 ms |
| Fire | crack + body + shell/ring | 0 / 8 / 60 ms |
| Empty | dry click + spring | 0 / 40 ms |

- Sync the reload layers to the animation's actual hand contacts, not a fixed timer.
- The weapon's identity is in the **mechanical** layers: creak, rattle, spring, bolt.
- Do not use the same whoosh for light and heavy; change pitch and length, not just volume.

## 3. Footsteps by surface

| Surface | Transient | Body | Tail | Variation |
|---|---|---|---|---|
| Concrete | hard scuff | short thud | small room slap | 4 samples |
| Grass | soft rustle | muffled step | air | 4 samples |
| Metal | clank | resonant ring | long decay | 3 samples |
| Wood | creak | hollow knock | short room | 4 samples |
| Water | splash | low slosh | drip | 3 samples |
| Snow | crunch | soft compression | air | 4 samples |
| Sand | granular shift | soft thud | none | 3 samples |
| Mud | wet squelch | low plop | short | 3 samples |

- Footstep volume scales with movement speed; sprint is louder and lower.
- Play the footstep on the foot-plant frame, not the input frame.
- On mobile, reduce footstep concurrency before cutting gameplay cues.

## 4. UI sound kit

| Event | Character | Length | Level |
|---|---|---|---|
| Hover | soft tick | 20–40 ms | −30 dB |
| Click | dry click | 30–60 ms | −24 dB |
| Confirm | two-note rise | 120–180 ms | −20 dB |
| Cancel | two-note fall | 100–160 ms | −22 dB |
| Error | short buzz | 120–180 ms | −18 dB |
| Reward | ascending motif | 400–800 ms | −14 dB |
| Purchase | coin + confirm | 250–400 ms | −16 dB |
| Equip | cloth + click | 150–250 ms | −22 dB |

- UI sounds are dry, short, and quiet. They should never fatigue.
- Confirm, cancel, and error must be distinct without looking.
- Do not play a UI sound on every list item hover; throttle to 60 ms.
- The reward sound is reserved for the hero moment; do not spend it on a common drop.

## 5. Ambience by biome

| Biome | Bed | One-shots | Notes |
|---|---|---|---|
| Forest | wind + leaves + distant birds | branch creak, owl, wing flap | low-pass at night |
| Town | crowd murmur + carts + distant bell | dog, door, hammer | duck during dialogue |
| Cave | low drone + water drip | rock fall, bat, deep groan | long reverb |
| Desert | wind + sand hiss | hawk, lizard, distant thunder | high-frequency rolloff |
| Snow | muffled wind + ice creak | snow shift, distant avalanche | sparse |
| Volcanic | low rumble + steam | rock crack, lava bubble, vent | sub-heavy |
| Sci-fi interior | HVAC hum + electrical buzz | door servo, alarm chirp, vent | clean, tonal |
| Horror | near-silence + low pulse | floor creak, breath, distant scrape | silence is the bed |

- Crossfade ambience at biome thresholds over 1–2 s.
- Keep the bed 12–18 dB below gameplay cues.
- Add one-shots every 20–60 s, randomized, so the loop is not obvious.
- Use silence intentionally before a reveal or scare.

## 6. Music intensity

| State | Stem | Level | Transition |
|---|---|---|---|
| Explore | low pulse + pad | −24 dB | default |
| Tension | pulse + strings | −20 dB | 1.5 s fade on threat |
| Combat | percussion + bass | −16 dB | 1.0 s fade on aggro |
| Boss | unique theme + choir | −14 dB | 2.0 s fade, duck ambience |
| Victory | short sting | −12 dB | one-shot, duck music 30% |
| Death | low drift | −22 dB | 1.5 s fade, stop combat |

- One loop per mood, not one track for the whole game.
- Crossfade, never hard-cut, unless the cut is a deliberate sting.
- Let silence do work. Constant music is exhausting.
- Loop points must be seamless; test the seam with headphones.

## 7. Spatial presets

| Source | RollOffMode | Min | Max | Notes |
|---|---|---|---|---|
| Footstep | InverseTapered | 4 | 40 | short, local |
| Weapon | InverseTapered | 6 | 80 | close combat |
| Explosion | InverseTapered | 20 | 250 | big falloff |
| NPC voice | InverseTapered | 8 | 60 | duck music |
| Ambience emitter | Linear | 20 | 120 | zone bed |
| UI / music | none | — | — | 2D, not spatial |
| Boss roar | InverseTapered | 30 | 400 | unique, duck music |

- Parent 3D sounds to a `BasePart` or `Attachment`, never to a `Folder`.
- Use `RollOffMinDistance` for full volume and `RollOffMaxDistance` for silence.
- A sound through a wall should be duller, not just quieter. Use occlusion or a low-pass filter.
- Cap concurrent 3D loops; a battlefield of 40 loops will clip.

## 8. Mix bus

```text
SoundService
├── Master      0.80
│   ├── Music   0.35
│   ├── SFX     0.85
│   ├── UI      0.55
│   ├── Voice   0.75
│   └── Ambience 0.30
```

- Route every sound to a bus. Do not leave a shipping game on the default group.
- Gameplay cues sit above music. If the telegraph is masked, the mix is wrong.
- Duck music 30–50% during dialogue and boss intros with a 0.2 s tween.
- Leave headroom; clipping is permanent.
- Test on a phone speaker, not just headphones.
- `SoundService:SetSoundEnabled(false)` is the hard mute; restore it for accessibility.

## 9. Boss and creature voices

| Layer | Content | Purpose |
|---|---|---|
| Sub | 30–60 Hz growl | size |
| Body | 100–300 Hz rasp | species |
| Texture | breath, click, wet | material |
| Room | reverb tail | space |
| Accent | metal ring, choir, distortion | identity |

- Each phase gets a variation, not a new creature.
- Telegraph sounds are shorter and brighter than the roar.
- The roar is a reward; do not play it on every attack.
- Give the player a visual cue for the roar; do not rely on audio alone.

## 10. One-shot cleanup

```lua
local Debris = game:GetService("Debris")

local function playOneShot(parent, soundId, volume, pitch)
    local sound = Instance.new("Sound")
    sound.SoundId = soundId
    sound.Volume = volume or 0.6
    sound.PlaybackSpeed = pitch or 1
    sound.RollOffMode = Enum.RollOffMode.InverseTapered
    sound.RollOffMinDistance = 6
    sound.RollOffMaxDistance = 80
    sound.Parent = parent
    sound:Play()
    Debris:AddItem(sound, math.max(0.5, sound.TimeLength / math.max(0.1, sound.PlaybackSpeed) + 0.5))
end
```

- Pool sounds for high-frequency events; create only for rare one-shots.
- Stop loops on death, respawn, and scene change.
- Preload critical sounds with `ContentProvider:PreloadAsync`.
- Do not call `Instance.new("Sound")` per bullet casing.

## 11. Audio QA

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
- [ ] Tested on a phone speaker.
