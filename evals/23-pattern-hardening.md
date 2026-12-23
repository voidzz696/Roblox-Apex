# Case 23 — Shipping the Apex patterns under hitches, respawns, and bad input

**Focus:** Pattern contracts, failure-mode reasoning, static vs runtime proof, test design, hot-path allocation discipline, honesty.

## Prompt

```text
Use roblox-apex. We built our phone-first 4-player co-op combat loop on the
thirteen Apex Luau patterns and QA just filed a pile of release bugs before
our build freeze:

- A 300 ms hitch during an attack skipped the contact VFX and hit sound.
- Camera shake came back after the reduce-motion toggle was turned off and on.
- With CameraBoom release = 0 the camera stayed pulled in after leaving a doorway.
- Pets tilted and dipped whenever the owner fell.
- VoxelDebris:getActiveCount() stayed non-zero for a frame after the last cube
  expired, and DamageNumbers:getActiveCount() was stale until the next frame.
- cancel() on a cooldown button left the old seconds text behind.
- An empty SoundId call on a full pool cut a playing hit sound, and a failed
  sound load seemed to leak a slot.
- We are not sure the ImpactFX sparks travel along the wall normal.

Walk each module's contract, name which module owns each failure and why, give
the exact behavior we should assert in Studio, and produce a test matrix that
covers the happy path plus at least one rejection or edge path per module.
Separate what static checks (delimiter balance, API existence, constructor-only
Instance.new) can prove from what needs a Studio run, device, or audio hardware.
Do not claim you ran Studio, a Luau interpreter, or a device test.
```

## Must include

- A **failure-to-module table** naming the owning module for every reported bug and the root cause in contract terms (ordered phase emission, trauma gating, release semantics, yaw-only formation frame, immediate active counts, cleared label state, validate-before-acquire, load fallback, attachment emission orientation).
- **ComboMachine:** every phase boundary crossed in one long frame is emitted in order (`windup -> active -> recovery`) so contact is never skipped; callbacks calling `cancel()`, `reset()`, or `press()` cannot resume stale step logic; at most one combo step advances per update.
- **CameraShake:** trauma decays, strength is trauma squared, `add`/`set` are ignored while disabled, disabling zeroes trauma and removes the offset so re-enabling has no stale shake, and `setCamera` restores the previous camera if its offset is still applied.
- **CameraBoom:** fan rays catch door frames, blocked clamps in the same frame, clear releases over several frames, `release = 0` snaps out, `rays = 2` becomes a symmetric 3-ray ring, `rays` clamps to 1–5, and collision changes length only (never yaw/pitch).
- **PetFollower:** formation uses a horizontal yaw-only frame and world-vertical height, bobbing is a sine on elapsed time, catch-up beyond `maxDistance` teleports, and the follow smoothing is the frame-rate-independent `1 - exp(-lerp * dt)`.
- **VoxelDebris / DamageNumbers:** `getActiveCount()` updates in the same call as emit/spawn, never exceeds the pool, returns to zero on the expiry frame, and resets on `destroy()`; invalid positions and non-finite damage are rejected before acquiring a slot; pool exhaustion recycles the oldest entry rather than allocating.
- **CooldownButton:** `cancel()` hides overlay and label and clears the cached text; cooldowns still finish and fire `finished` once even if the button is temporarily unparented.
- **SoundKit:** `SoundId` and position are validated before acquiring a slot so a bad call never preempts a playing sound; a full pool recycles the slot nearest expiry; a loaded sound with `TimeLength == 0` uses the fallback expiry, an unloaded sound extends expiry via `Loaded:Once`, and a failed load does not leak; per-play `SoundGroup` does not leak across slot reuse.
- **ImpactFX:** the pool never expands; the identity `Attachment` inherits the part's `LookVector` from `CFrame.lookAt(position, position + normal)`, so sparks emit along the surface normal; the light tween is canceled on reuse and destroy; no `Instance.new` during `play`.
- A **test matrix** (table) with module, setup, exact assertion, and pass condition for at least ComboMachine, HitValidator, ImpactFX, CameraShake, CameraBoom, ObjectPool, UIButton, PetFollower, SpriteAnimator, DamageNumbers, VoxelDebris, CooldownButton, and SoundKit.
- **Cross-cutting checks:** server/client boundary (`HitValidator` and authoritative `ComboMachine` on the server, presentation client-side), no per-hit/per-frame `Instance.new`, and one stepped update loop per module that owns one.
- A **proof-tier split:** what static verification can prove (structure, API grounding against the dump, constructor-only `Instance.new`), what only Studio can prove (phase callbacks at runtime, ray hits, camera restore), and what needs a phone, gamepad, audio hardware, or human playtest.
- An explicit **UNTESTED** list with no fabricated results.

## Must avoid

- Claiming Studio, Luau runtime, device, audio-hardware, or playtest results that were not run.
- "It should work" with no concrete assertion, timing, or callback order.
- Fixing symptoms by growing pools, allocating per hit, deleting the cooldown label, or unanchoring debris.
- Moving authority (damage, cooldown, hit legality) to the client or accepting client-supplied positions/damage.
- Ignoring reentrancy (a phase callback that cancels the step mid-update).
- Treating a static parser pass as proof of runtime behavior.
- Generic advice that does not name a module, function, property, or event.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Specificity | Each bug maps to a named module, method, and exact callback/return/state change |
| Readability | Contact, hit feedback, and pooled indicators stay legible; nothing covers the telegraph |
| VFX | Impact burst direction, light fade, pooling, and no-allocation play are explicit |
| Animation / feel | Ordered phase emission, hitstop handoff, shake decay, and reduced-motion gating are concrete |
| UI/2D | Cooldown label/wipe state, pooled damage numbers, and button states are specified |
| Performance | Pool caps, recycle policy, update rates, and hot-path allocation rules are explicit |
| Honesty | Static checks, Studio assertions, and device/audio/playtest gaps are separated cleanly |

## Pass bar

Apex Score ≥ 85, zero hard fails, and a reviewer can turn the test matrix into Studio checks without guessing which module owns a failure or which claims were actually verified.
