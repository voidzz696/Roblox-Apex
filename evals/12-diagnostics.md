# Case 12 — Diagnose a broken scene

**Focus:** Diagnostics, prioritization, measurement, honesty.

## Prompt

```text
Use roblox-apex. My Roblox map has five problems and I do not know which causes
which: it looks flat, the player gets lost, the sword hit feels weak, the boss
telegraph disappears behind the VFX, and the frame rate drops when four players
attack. I have no profiler capture yet. Give me a triage order, the measurement
I need for each problem, and the first fix for each. Do not give me a list of
twenty cosmetic tweaks.
```

## Must include

- A **triage order** that separates readability, timing, and performance.
- For each problem: **symptom → likely cause → measurement → first fix**.
- A **baseline capture** plan: same camera, device, grayscale, 150 px, 10-second clip.
- **Frame-time numbers**, not "smooth."
- A **contact-frame check** that aligns animation, damage, VFX, sound, and hitstop.
- A **telegraph occlusion** fix that does not just shrink the effect.
- A **readability fix** that does not add more UI.
- A **performance fix** that does not raise the budget.
- A **verification plan** after each fix.
- Honest note that without a capture, the causes are hypotheses.

## Must avoid

- Fixing all five at once.
- Adding bloom to fix flatness, particles to fix a weak hit, or fog to fix a lost path.
- Blaming the engine before profiling.
- Claiming a frame rate without a measurement.
- A 20-item cosmetic list.
- Treating every symptom as a separate art problem.

## Scoring emphasis

| Category | What a 9+ looks like |
|---|---|
| Readability | Separates value hierarchy from navigation from VFX occlusion |
| Animation | Checks the contact frame before adding more feedback |
| VFX | Fixes occlusion by composition and timing, not just size |
| Level flow | Uses a landmark/path fix, not more props |
| Performance | Names a measurable spike and an isolation test |
| Specificity | Every diagnosis has a measurement and a first fix |
| Honesty | Calls the causes hypotheses until measured |

## Pass bar

Apex Score ≥ 85, no hard fails, and the response gives a triage order that could be executed today without a profiler capture.
