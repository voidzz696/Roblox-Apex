# Audio spec

One page per event or zone. Name the source, the layers, and the mix. Do not fill this with adjectives.

## Event

```text
Event:
Gameplay job:
Priority:        critical / important / cosmetic
Owner:           client / server
Bus:             SFX / UI / Voice / Ambience / Music
Spatial:         no / yes
Preload:         yes / no
```

## Layers

| Layer | Source description | Start | Length | Level | Pitch | Notes |
|---|---|---|---|---|---|---|
| Transient | | 0 ms | | | | |
| Body | | | | | | |
| Tail | | | | | | |

## Spatial

```text
Parent:              BasePart / Attachment
RollOffMode:         InverseTapered
RollOffMinDistance:  studs
RollOffMaxDistance:  studs
Occlusion:           none / low-pass / zone
```

## Variation

```text
Samples:       3–4
Pitch range:   ±3%
Volume range:  ±2 dB
Repeat guard:  no immediate repeat
```

## Mix

```text
Bus level:
Duck music:      no / 30% for ___ s
Concurrent cap:
Cleanup:         Debris / pool / stop on death
One-shot pool:   SoundKit / custom / loop owner
```

## Music and ambience

```text
Loop:
Loop point:
Crossfade:
Intensity layers:
Silence before:
```

## Accessibility

- [ ] Subtitle or visual cue exists.
- [ ] Critical cue is distinct without pitch/stereo.
- [ ] Works with sound off.
- [ ] Works on a phone speaker.
- [ ] Volume sliders work per bus.

## Verification

```text
Listened on:
Measured peak:
Concurrent sounds:
Untested:
```
