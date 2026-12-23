# 11 — Combat systems that feel fair

Combat is the intersection of animation, VFX, camera, audio, and networking. It is also where "looks good" and "is fair" collide. This reference covers hit detection, prediction, state machines, projectiles, lock-on, and boss structure.

The rule: **the client presents, the server decides.** Every hit that matters is validated where the player cannot lie.

## 1. The combat contract

```text
Verb:        light / heavy / ranged / dodge / parry / ability
Authority:   client-predicted presentation, server-validated result
Hitbox:      shape, size, active frames, offset
Damage:      number, type, status, knockback
Telegraph:   how the target knows it is coming
Cancel:      which frames can be interrupted
Netcode:     what is predicted, what is confirmed, what is reconciled
Feedback:    animation + VFX + sound + camera + UI + hitstop
Budget:      remotes per second, concurrent effects
```

## 2. Ownership model

| Thing | Owner | Why |
|---|---|---|
| Input, camera, local animation | Client | responsiveness |
| Attack intent | Client → Server | the player pressed a button |
| Hit validation, damage, cooldown | Server | authority |
| Impact VFX, hitstop, damage numbers | Client (after confirmation or prediction) | cheap, local |
| Boss AI, phase state | Server | consistency |
| World/objective state | Server | consistency |

Never let the client send "I hit X for 40 damage." The client sends intent; the server computes the hit.

## 3. Latency and prediction

At 150 ms ping, a round-trip feels broken if you wait for it. The pattern:

1. Client plays wind-up immediately.
2. Client plays impact FX + sound + hitstop immediately (prediction).
3. Client sends intent to server.
4. Server validates and returns result.
5. Client reconciles: confirm the damage number, or cancel it and play a miss cue.

Rules:

- Predict **presentation**, not **authority**.
- Never rewind the whole animation on rejection; cancel the number and the impact decal.
- Keep a short input buffer (100–150 ms) so presses during recovery still register.
- Do not predict currency, inventory, or permanent state.

## 4. Hit detection

### 4.1 Methods

| Method | Use | Notes |
|---|---|---|
| `WorldRoot:Raycast` | hitscan weapons, thin beams | cheapest, one point |
| `WorldRoot:Spherecast` | melee arcs, projectiles | forgiving, radius |
| `WorldRoot:Blockcast` | wide sweeps, shields | box volume |
| `WorldRoot:Shapecast` | exact part-shaped hitboxes | most accurate, costlier |
| `WorldRoot:GetPartBoundsInBox` | AoE, explosions | returns parts in a volume |
| `WorldRoot:GetPartsInPart` | trigger volumes | needs a part |

Use `RaycastParams` / `OverlapParams` to filter:

```lua
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = { character }
params.IgnoreWater = true
params.RespectCanCollide = false
```

### 4.2 Active frames

A melee hitbox is not always on. Define:

- **Wind-up:** no hitbox; telegraph only.
- **Active:** 2–4 frames; hitbox on; one hit per target.
- **Recovery:** no hitbox; vulnerable.

The active window must match the animation's contact frames. If the animation contact is frame 14, the hitbox opens on 13–15, not 8.

### 4.3 One hit per target

Track hit targets per swing:

```lua
local swingId = 0
local hitThisSwing = {}

local function beginSwing()
	swingId += 1
	hitThisSwing = {}
end

local function canHit(target)
	if hitThisSwing[target] == swingId then
		return false
	end
	hitThisSwing[target] = swingId
	return true
end
```

### 4.4 Lag compensation

Roblox has no built-in rewind. Approximate:

- Keep a short position history per character (10–15 samples at 20 Hz).
- When validating a hit, test against the position the attacker saw (client timestamp), not the current server position.
- Clamp the rewind to 200 ms.
- Never rewind through walls; re-validate line of sight at the rewound position.

If you cannot afford history, use generous hitboxes and server-side range checks instead.

## 5. Server validation

```lua
-- ServerScriptService/Combat/ValidateHit.luau
local Players = game:GetService("Players")

local MAX_RANGE = 9
local MAX_ANGLE = 70

local function validate(attacker: Player, target: Model): boolean
	local attackerChar = attacker.Character
	if not attackerChar then
		return false
	end
	local root = attackerChar:FindFirstChild("HumanoidRootPart") :: BasePart?
	local targetRoot = target:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not targetRoot then
		return false
	end
	local delta = targetRoot.Position - root.Position
	if delta.Magnitude > MAX_RANGE then
		return false
	end
	local facing = root.CFrame.LookVector
	local flat = Vector3.new(delta.X, 0, delta.Z)
	if flat.Magnitude > 0.01 then
		local angle = math.deg(math.acos(math.clamp(facing:Dot(flat.Unit), -1, 1)))
		if angle > MAX_ANGLE then
			return false
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { attackerChar, target }
	local result = workspace:Raycast(root.Position, delta, params)
	return result == nil
end
```

Validate in this order: state (alive, not stunned), cooldown, range, angle, line of sight, target validity. Reject early and silently; log anomalies, do not punish lag.

## 6. Combo state machine

A combo is a small state machine, not a chain of `task.wait`.

States: `Idle → Windup → Active → Recovery → (next / Idle)`.

- Buffer input in the last 40–60% of the current attack.
- Cancel only inside the cancel window.
- Reset after 0.6–1.0 s of no input.
- Each step changes direction, height, or rhythm.
- One attack per input; no machine-gun queue.

The pattern file `patterns/ComboMachine.luau` is a working starting point.

## 7. Block, parry, and i-frames

| Mechanic | Window | Rules |
|---|---|---|
| Block | hold | reduces damage, drains stamina, small pushback |
| Parry | 2–4 frames | negates damage, opens a counter window, bright cue |
| Dodge i-frames | middle 40–60% | invulnerable, then vulnerable recovery |
| Hitstun | 6–18 frames | target cannot act; scales with hit weight |

- The parry pose must be distinct from block at a glance.
- i-frames must be visible or communicated by sound; invisible invulnerability feels like a bug.
- Do not stack i-frames and block; pick one per move.

## 8. Projectiles

### 8.1 Hitscan vs. projectile

- **Hitscan:** instant ray, best for guns and lasers. Add a visible tracer so the player sees the line.
- **Projectile:** a moving part with velocity, best for arrows, grenades, magic. Add a trail and a light.

### 8.2 Arc and homing

- Arc: apply gravity with `LinearVelocity` or integrate manually; the trail sells the curve.
- Homing: steer toward the target with a max turn rate, not instant snap.
- Grenades: bounce, fuse, then explode; the fuse needs an audio/visual countdown.

### 8.3 Authority

- Server spawns and simulates the projectile; clients see a replicated part or a lightweight VFX.
- For fast projectiles, server raycasts along the path each step to avoid tunneling.
- Despawn on hit, lifetime, or out-of-bounds.
- Pool projectiles; do not `Instance.new` per shot.

## 9. Lock-on and camera

- Lock-on frames the target and the player, not the target alone.
- The camera leads the target, not snaps to it.
- Break lock when line of sight is lost for ~0.5 s, or when the target dies.
- Let the player switch targets with a flick; do not fight their input.
- Boss camera pulls back 20–30% and lowers to show scale.
- Shake on lock-on is a choice, not a default.

## 10. Boss structure

A boss is a readable state machine with phases.

- **Phase 1:** teach the mechanics; slow, clear telegraphs.
- **Phase 2:** combine mechanics; add one new behavior, not five.
- **Phase 3:** pressure and spectacle; shorten recoveries, not telegraphs.
- Phase transition: clear the arena, reset position, change light/color, play a unique animation.
- Every attack: telegraph, active window, recovery, safe zone.
- No attack should be unavoidable. Every attack has a dodge, block, or spacing answer.
- Add a rest beat; a 90-second fight needs downtime.

## 11. Damage presentation

- Damage number: rise 20–40 px, fade 0.5–0.8 s, scale 1.2 → 1.0.
- Crit: larger, different color, brief outline.
- Heal: green/mint, plus sign, softer motion.
- Damage type: color + shape + sound, never color alone.
- Do not spawn a number for every tick; aggregate DoT.
- Cap concurrent numbers; pool them.

## 12. Status effects

- Design a small set: burn, slow, stun, poison, shield, haste.
- Each has an icon, a color, a shape, and a clear end.
- Show remaining duration on the HUD, not just a particle.
- Stacking rules must be explicit (refresh, stack, or ignore).
- Cleanse and immunity must be visible.

## 13. Netcode budget

| Metric | Target |
|---|---|
| Combat remotes per player per second | < 10 |
| Unreliable remotes | cosmetic only |
| Payload size | < 64 bytes typical |
| Server hit checks per second | batched, not per frame |
| Position history samples | 10–15 at 20 Hz |
| Concurrent projectiles | pooled, capped |

- Batch cosmetic events; do not fire one remote per particle.
- Use `UnreliableRemoteEvent` for footsteps, casings, and muzzle smoke.
- Never send instances; send ids, positions, and small numbers.

## 14. Worked timing and TTK arithmetic

Frame math at 60 FPS (`1 frame = 16.7 ms`):

| Mechanic | Frames / seconds | Validation consequence |
|---|---|---|
| Light attack active window | 2–4 frames = `33–67 ms` | Server checks the swing against the active window; animation contact and hitbox share one timestamp |
| Parry window | 3 frames = `50 ms` | A 50 ms window is unplayable if the server waits for a full round trip; allow a bounded input grace window or widen to 100–150 ms server-side |
| Hitstun | 10 frames = `167 ms` | Target cannot act during the window; don't stack past the cap |
| Dodge i-frames | middle 40–60% of a 0.5 s roll = `200–300 ms` | Invulnerability starts after wind-up, ends before recovery |
| Lag rewind clamp | 200 ms | At 20 Hz samples (`50 ms` apart), 10–15 history samples cover `500–750 ms`, and 200 ms rewind uses about 4 samples |

Worked TTK example on a 120 HP dummy with a light attack (`12` damage, `0.35 s` cycle) and a heavy (`34` damage, `0.9 s` cycle), no crits or defense:

- Light: `120 / 12 = 10` hits, `10 × 0.35 = 3.5 s`; DPS `12 / 0.35 ≈ 34.3`.
- Heavy: `ceil(120 / 34) = 4` hits, but the 4th overkills (`4 × 34 = 136`), `4 × 0.9 = 3.6 s`; sustained DPS `34 / 0.9 ≈ 37.8`.
- Combo mixing: `3 lights + 1 heavy = 36 + 34 = 70` over `3 × 0.35 + 0.9 = 1.95 s`; the remaining `50 HP` needs `ceil(50 / 12) = 5` lights (or 2 heavies). Check the actual sequence in the sim, not just DPS in isolation.
- Add a design damage curve for armor only as an explicit choice (for example `effective = base × 100 / (100 + armor)`). With `armor = 50`, a 30-damage hit becomes `20`; with `armor = 100`, it becomes `15`. Label this as a design curve, not a Roblox default.

Fairness checks from the numbers:

- A 50 ms parry window at 150 ms ping is effectively a guess; make the server-side window forgiving enough to feel deterministic, and show a distinct parry pose.
- One hit per target per swing: a multi-target AoE must track swing ID and target set, or the same target is hit again on the next frame.
- Damage numbers should match the **server-confirmed** result when they represent truth; predicted numbers must reconcile silently or visibly, never double-count.

## 15. Combat failure patterns and fixes

| Failure | Exploit or feel bug | Fix |
|---|---|---|
| Client sends damage/cooldown/currency | Trivial one-shot or infinite ability exploit | Client sends intent (`target`, `sequence`, `aim`); server computes all state |
| Client sends hit list or hit position | Teleport-hits and reach hacks | Validate range, vertical offset, angle, and line of sight from server roots |
| Cooldown checked in one place only | Double-cast through two remotes or rejoin spam | One authoritative cooldown map keyed by player and action family; persist where needed |
| Multiple hit reports per swing | One swing deletes a group or boss | Swing ID + target hit set + active-frame check |
| Active frames do not match animation | Hits register before/after the visible contact | Drive both from the same phase timeline; test at 30/60 FPS and high latency |
| Zero-windup or unavoidable boss attack | Feels unfair; no counterplay | Telegraph, active window, recovery, and a dodge/block/spacing answer for every attack |
| Line-of-sight ignores occlusion or walls | Hits through geometry | Server raycast with proper filters; re-check at rewound position; no rewind through walls |
| Fast projectile tunnels thin cover | Ranged attacks bypass shields | Raycast along each step or shorten the step; despawn on hit/world/expiry |
| Predicting rewards/health changes | Rollbacks or duped loot on rejection | Predict presentation only; durable state reconciles on server confirmation |
| Remote per particle or per tick | Bandwidth and server CPU spike | Batch cosmetic updates; use unreliable remotes for non-critical effects; tiny payloads |
| Damage numbers spawn per tick | Screen clutter and GC churn | Pool numbers; aggregate DoT; cap concurrent entries |
| Stacking status rules undefined | Poison/refresh exploits or invisible permanent slow | Explicit refresh/stack/ignore rule, visible duration, cleanse/immunity markers |
| Hitstop/shake on every hit | Nausea and unreadable combat | Reserve heavy feedback for meaningful hits; decay shake; optional reduced motion |

## 16. Combat QA

- [ ] The contact frame matches damage, VFX, sound, and hitstop.
- [ ] One hit per target per swing.
- [ ] The server validates range, angle, line of sight, cooldown, and state.
- [ ] The client predicts presentation, not authority.
- [ ] A rejected hit cancels cleanly.
- [ ] Active frames match the animation.
- [ ] Every attack has a dodge/block/spacing answer.
- [ ] Block, parry, and i-frames are visually distinct.
- [ ] Projectiles do not tunnel through thin walls.
- [ ] Boss phases are readable and fair.
- [ ] Damage numbers are pooled and aggregated.
- [ ] The game feels responsive at 150 ms ping.
- [ ] Mobile controls are reachable and do not overlap the HUD.
- [ ] No exploit path: the client cannot set damage, cooldown, or currency.
