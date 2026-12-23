# Case 09 — Parry that feels fair

**Focus:** Combat systems, animation timing, netcode, feedback, fairness.

## Prompt

```text
Use roblox-apex. Design a parry for a third-person action game with 150 ms
average ping. It must feel responsive, be server-authoritative, and not reward
mashing. The parry window is 3 frames at 60 fps. Give me the timing, the state
machine, the server validation, the input buffer, the feedback stack, and what
happens when the client predicts a parry that the server rejects.
```

## Must include

- A **timing table** in frames at 60 fps and milliseconds.
- **Wind-up, parry window, recovery, and punish window**.
- **Input buffering** (100–150 ms) and a mash guard.
- **Server authority**: the client sends intent, the server validates.
- **Validation order**: state, cooldown, range, angle, line of sight, target.
- **Prediction and rejection**: what is predicted, what is confirmed, how the miss is cancelled.
- **Feedback stack**: animation, VFX, sound, hitstop, camera, UI, haptic if supported.
- **One parry per input**, no machine-gun queue.
- **A dodge/block/spacing answer** so the parry is not mandatory.
- A **Luau sketch** or state-machine contract.
- Honest note about what needs a live latency test.

## Must avoid

- "Client tells the server it parried."
- A parry window defined in seconds with no frame conversion.
- A full-screen flash or long hitstop that hides the next attack.
- A parry with no recovery or punish window.
- "Add camera shake" as the whole feedback plan.
- Claiming the netcode was tested without a measurement.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Animation | The parry pose is distinct from block and reads in the window |
| VFX | The deflect cue is bright, short, and does not cover the counter |
| Readability | The player can tell parry, block, and dodge apart at a glance |
| Performance | Feedback is pooled and cheap; no per-frame allocations |
| Specificity | Frames, milliseconds, validation order, and rejection path are explicit |
| Honesty | States latency assumptions and what still needs a live test |

## Pass bar

Apex Score ≥ 85, no hard fails, and the response makes the parry fair at 150 ms ping without making it mashable.
