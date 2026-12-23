# Quest Spec — [Quest Name]

## Identity and framing

| Field | Value |
|---|---|
| Quest ID / name | |
| Type | onboarding / main / side / daily / event / repeatable |
| Job | what it teaches, proves, showcases, or rewards |
| Prerequisites | level, flag, prior quest, item, zone |
| Giver / turn-in target | NPC, board, prompt, or auto-complete |
| Estimated time | onboarding step 20–90 s · side 3–8 min · main chapter 8–20 min (HEURISTIC) |
| Repeatability / cooldown | |
| Unlock and unlock notification | |

## Objectives

| # | Verb objective | Target / count | Completion event (server) | World affordance | Tracker line (≤ 70 chars) |
|---|---|---|---|---|---|
| 1 | | | | | |
| 2 | | | | | |
| 3 | | | | | |

- Ordering / branching rules:
- Out-of-order or already-completed progress rule:
- Max 4 objectives per side/onboarding chain; longer chains persist per step.

## State machine

```text
locked -> available -> offered -> active -> ready_to_turn_in -> completed
                                      |-> failed (optional) -> available
                                      |-> abandoned -> available
```

| State / transition | Trigger owner | Persisted fields | Duplicate / late event handling |
|---|---|---|---|
| | | | |

- Progress is event-driven from server-authoritative actions; no per-frame polling of inventories or positions.
- Reward grant uses an idempotent completion/reward ID and cannot fire twice.
- Profile schema fields + version:

## Edge cases and recovery

| Case | Behavior |
|---|---|
| Death / respawn mid-step | respawn near step; progress retained |
| Disconnect / rejoin | state and step progress restored from profile |
| Party / multiplayer credit | personal / shared / proximity rule; participation limit |
| Player joins/leaves party mid-quest | |
| Inventory full at reward | queue/mail or clear rejection with retry path |
| Item or artifact already owned | duplicate conversion or distinct reward |
| Target despawned or phase changed | respawn/reset rule; never permanently missable for main quests |
| Abandon / re-accept | re-offer at giver; progress policy stated |
| Server shutdown / migration | flushed with profile; no lost completion |

## Rewards and economy

| Reward | Amount | Rationale (time/risk) | Economy check owner |
|---|---|---|---|
| XP / currency | | | |
| Item / pet | | | |
| Artifact / unique | | | |

- Offer copy shows rewards before accepting; completion ceremony shows what was granted.
- Reward values tie to `economy-spec` tables; no client-selected rewards.

## UI, world, and copy

| Element | Requirement |
|---|---|
| Tracker | max 3 active quests, one primary goal, count/progress, off-screen marker |
| World affordance | marker/highlight/prompt/route cue per objective |
| Turn-in interaction | `ProximityPrompt` or clear button; label in 1–3 words |
| Completion feedback | distinct motion + sound + text + icon, never color alone |
| Reduced motion / sound off | |
| Localization | objective ≤ 70 chars where possible, 1.5–2× expansion tested |
| Offer / reminder / success / failure copy | |

## Test matrix

| Case | Expected |
|---|---|
| Fresh completion from a new save | |
| Rejoin mid-step retains progress | |
| Death during step | |
| Last step completed twice / reward replay | granted once |
| Party credit, join/leave mid-quest | |
| Full inventory, item already owned, despawn | |
| Phone width, long locale, reduced motion, sound off | |
| Studio multiplayer / soak: run / UNTESTED | |
