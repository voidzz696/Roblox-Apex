# Combat spec

Fill this in before building a combat verb. One page. If a field is blank, the verb is not ready to implement.

## Identity

```text
Verb:
Weapon / ability:
Fantasy (one sentence):
Role in the loop:
Counterplay:
```

## Authority and netcode

```text
Damage owner:        server
Hit validation:      server
Presentation:        client-predicted
Reconciliation:      cancel number / miss cue
Max rewind:          200 ms
Remote budget:       ___ per player per second
```

## Timing

| Phase | Frames @ 30 fps | Seconds | Event |
|---|---|---|---|
| Wind-up | | | |
| Active | | | contact marker |
| Recovery | | | |
| Cancel window | | | |
| Input buffer | | | |

## Hitbox

```text
Shape:            ray / sphere / block / shape / volume
Size:             studs
Offset:           studs from root
Active frames:    first–last
Targets per swing: 1
Line of sight:    required
```

## Damage and status

| Target | Damage | Type | Knockback | Status | Duration |
|---|---|---|---|---|---|
| Light | | | | | |
| Heavy | | | | | |
| Counter | | | | | |

## Telegraph

```text
Visual:
Audio:
Timing:
Safe answer:
```

## Feedback stack

| Layer | Asset / value | Frame |
|---|---|---|
| Animation | | |
| VFX | | |
| Sound | | |
| Camera | | |
| Hitstop | | |
| UI | | |

## Budget

```text
Peak particles:
Concurrent effects:
Concurrent sounds:
Lights:
Remote payload:
```

## Test plan

- [ ] Contact frame matches damage, VFX, sound, camera, and hitstop.
- [ ] One hit per target per swing.
- [ ] Rejected hits cancel cleanly.
- [ ] Works at 150 ms ping.
- [ ] Works on the lowest target device.
- [ ] Every attack has a dodge, block, or spacing answer.
- [ ] No client path can set damage, cooldown, or currency.

## Notes

```text
Assumptions:
Untested:
Next tuning pass:
```
