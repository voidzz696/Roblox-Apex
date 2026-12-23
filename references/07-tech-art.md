# 07 — Technical art: implementation, replication, and performance

Great art that runs at 20 FPS is not great art. This reference is the bridge between the look and the Luau that ships it.

## 1. The ownership model

| Thing | Owner | Why |
|---|---|---|
| Input, camera, local UI | Client | responsiveness |
| Player character animation | Client (replicates because the player owns the character) | no input delay |
| NPC/boss animation | Server | consistent for all clients |
| Damage, health, currency, inventory | Server | authority |
| Cosmetic VFX | Client, triggered by a server event | cheap, local, no replication of particles |
| World state (doors, objectives) | Server | consistency |
| Ambient FX (rain, dust, fire) | Client | local atmosphere |

The client may **request** an action. The server validates it and broadcasts the result. The client then plays the presentation.

## 2. Animation replication

### 2.1 Player characters

Load and play on the client:

```lua
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local animator = humanoid:WaitForChild("Animator") :: Animator

local animation = Instance.new("Animation")
animation.AnimationId = "rbxassetid://ANIMATION_ID"
local track = animator:LoadAnimation(animation)
track.Priority = Enum.AnimationPriority.Action
track:Play(0.1)
```

Because the player owns their character, the playback replicates. Do not round-trip to the server for every swing; it feels laggy and wastes bandwidth.

### 2.2 NPCs and bosses

Load and play on the server:

```lua
local animator = humanoid:FindFirstChildOfClass("Animator")
assert(animator, "NPC humanoid has no Animator")
local track = animator:LoadAnimation(animation)
track.Priority = Enum.AnimationPriority.Action
track:Play(0.15)
```

The server owns the NPC, so all clients see the same state. For hit reactions, the server decides and fires the track.

### 2.3 Hit validation

Never let the client say "I hit." The client sends intent (attack, direction, target), the server validates range, cooldown, line of sight, and state, then applies damage and fires the hit event. The client plays the impact FX on the server's confirmation, or predicts it and reconciles.

## 3. VFX replication

Do not replicate particle instances. Replicate a **small event**:

```lua
-- Server
local function playEffect(player: Player, effectName: string, position: Vector3, normal: Vector3)
	EffectsRemote:FireAllClients(effectName, position, normal)
end
```

```lua
-- Client
EffectsRemote.OnClientEvent:Connect(function(effectName, position, normal)
	Effects.play(effectName, position, normal)
end)
```

For high-frequency cosmetic events (footsteps, shell casings, muzzle smoke), use an `UnreliableRemoteEvent`; dropped packets are acceptable for cosmetics. Never use unreliable events for damage, currency, or state.

### 3.1 Event schema

Keep the payload small and typed:

```lua
export type EffectEvent = {
	name: string,
	position: Vector3,
	normal: Vector3?,
	scale: number?,
	color: Color3?,
	seed: number?,
}
```

Validate `name` against a whitelist on the client. Never let the server send an arbitrary instance or function.

### 3.2 Local prediction

For the player's own attack, play the wind-up and contact FX immediately, then reconcile with the server result. If the server rejects the hit, cancel the damage number and play a "miss" cue. Do not rewind the whole animation.

## 4. Effect pooling

Creating and destroying parts every hit causes GC spikes and hitches. Pool them.

```lua
--!strict
-- file: ReplicatedStorage/Shared/EffectPool.luau
local EffectPool = {}
EffectPool.__index = EffectPool

export type Pool = {
	acquire: (self: Pool) -> BasePart,
	release: (self: Pool, part: BasePart) -> (),
}

function EffectPool.new(template: BasePart, size: number)
	local free: { BasePart } = {}
	for _ = 1, size do
		local clone = template:Clone()
		clone.Anchored = true
		clone.CanCollide = false
		clone.CanQuery = false
		clone.CanTouch = false
		clone.Transparency = 1
		clone.Parent = workspace
		table.insert(free, clone)
	end
	return setmetatable({ free = free }, EffectPool)
end

function EffectPool:acquire(): BasePart
	local part = table.remove(self.free)
	if part then
		return part
	end
	-- Fallback: create a new one rather than fail.
	local created = Instance.new("Part")
	created.Anchored = true
	created.CanCollide = false
	created.CanQuery = false
	created.CanTouch = false
	created.Transparency = 1
	created.Parent = workspace
	return created
end

function EffectPool:release(part: BasePart)
	part.Transparency = 1
	for _, child in part:GetChildren() do
		if child:IsA("ParticleEmitter") then
			child.Enabled = false
			child:Clear()
		elseif child:IsA("Light") then
			child.Enabled = false
		elseif child:IsA("Beam") or child:IsA("Trail") then
			child.Enabled = false
		end
	end
	table.insert(self.free, part)
end

return EffectPool
```

Reset every property you change when you acquire/release. A pooled emitter that keeps its last color is a bug.

For a generic fixed-size pool with explicit reset and idempotent release, see [`patterns/ObjectPool.luau`](../patterns/ObjectPool.luau).

## 5. Asset preloading

```lua
local ContentProvider = game:GetService("ContentProvider")

-- Use the right class for each asset type; a Decal will not preload an animation.
local assets = {
	{ class = "Animation", property = "AnimationId", id = "rbxassetid://ANIMATION_ID" },
	{ class = "Sound", property = "SoundId", id = "rbxassetid://SOUND_ID" },
	{ class = "Decal", property = "Texture", id = "rbxassetid://TEXTURE_ID" },
}

local function preload()
	local instances = {}
	for _, asset in assets do
		local instance = Instance.new(asset.class)
		instance[asset.property] = asset.id
		table.insert(instances, instance)
	end
	pcall(function()
		ContentProvider:PreloadAsync(instances)
	end)
	for _, instance in instances do
		instance:Destroy()
	end
end
```

Preload in a loading screen before gameplay. A first-play hitch is a bug the player will remember.

## 6. Performance

### 6.1 Budgets

| Metric | Mobile target | PC target |
|---|---|---|
| Frame rate | 60 (30 floor) | 60+ |
| Parts in view | < 5,000 | < 20,000 |
| Unique materials in view | < 12 | < 24 |
| Transparent layers | < 4 | < 8 |
| Dynamic lights | < 8 | < 20 |
| Live particles | < 800 | < 2,000 |
| Concurrent sounds | < 16 | < 32 |
| Animation tracks per character | 3–5 | 3–5 |
| Texture memory | < 200 MB | < 500 MB |

These are proxies, not hard engine limits. Profile on the target device.

### 6.2 The usual suspects

- **Overdraw** — large transparent particles, stacked glass, full-screen UI. The biggest mobile killer.
- **Draw calls** — many unique materials/meshes. Merge, atlas, reuse.
- **Physics** — unanchored clutter, thousands of `Touched` connections, complex collision meshes.
- **Scripts** — `GetService` in a loop, per-frame allocations, `while true do task.wait()` per NPC.
- **Streaming** — holding references to streamed-out parts, huge models without `ModelStreamingMode`.
- **Animation** — too many tracks, `Animator` evaluation on far-away NPCs, unthrottled custom rigs.
- **Sounds** — dozens of 3D loops, no rolloff, no cleanup.

### 6.3 Profiling

- Use the **MicroProfiler** (Studio View menu; F9 in a running client) to find frame spikes. Look for long `Render` or `Physics` bars, then narrow by scene area.
- Use the **Performance Stats** overlay to watch memory, parts, and network.
- Test on the **lowest device you support**, not your PC.
- Test with 10–20 concurrent effects, not one.
- Test with streaming enabled and a simulated slow connection.
- Compare before/after with screenshots and frame-time numbers.

### 6.4 Distance LOD

Tag effect roots and update at a low frequency, not every frame:

```lua
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local roots = CollectionService:GetTagged("FXRoot")
local accum = 0

RunService.Heartbeat:Connect(function(dt)
	accum += dt
	if accum < 0.25 then
		return
	end
	accum = 0
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local cameraPosition = camera.CFrame.Position
	for _, root in roots do
		if root:IsA("BasePart") then
			local distance = (root.Position - cameraPosition).Magnitude
			local enabled = distance < 150
			for _, descendant in root:GetDescendants() do
				if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") or descendant:IsA("Trail") or descendant:IsA("Light") then
					descendant.Enabled = enabled
				end
			end
		end
	end
end)
```

Use `CollectionService:GetInstanceAddedSignal("FXRoot")` to keep the list current. Do not iterate the whole workspace.

## 7. Common bugs and fixes

| Symptom | Likely cause | Fix |
|---|---|---|
| Animation does not play | no `Animator`, dead humanoid, wrong priority, asset not published | check `Animator`, priority, asset id |
| Animation plays then snaps back | track garbage-collected, priority too low, another track overrides | store the track, raise priority, stop conflicting tracks |
| Foot sliding | stride does not match `WalkSpeed`, wrong cycle time | retime the clip or change speed |
| Animation pops | fade time 0, two tracks at the same priority | use 0.08–0.2 s fades, distinct priorities |
| Particles invisible | `Rate = 0`, `Lifetime = 0`, `Transparency = 1`, texture missing, emitter disabled | inspect the emitter in isolation |
| Particles are squares | no texture / texture failed to load | assign a soft particle texture |
| Beam invisible | missing attachment, same position, width 0, transparency 1 | check endpoints and width |
| Trail invisible | part not moving, attachments missing, lifetime 0 | move the part, check attachments |
| Sound silent | not loaded, volume 0, wrong id, parented to nil | preload, check volume/id/parent |
| Mesh is dark | inverted normals, missing `SurfaceAppearance`, wrong normal map | recalc normals, check maps |
| Z-fighting | coplanar surfaces | offset by 0.01–0.05 studs |
| UI blurry | scaled bitmap, wrong `ResampleMode` | use 1×/2×, `Pixelated` for pixel art |
| Effect tanks FPS | overdraw, too many live particles, too many lights | reduce size/count, cull, pool |
| Streaming holes | references to streamed-out parts, bad pivot | re-find, set pivot, `ModelStreamingMode` |

## 8. Debug tooling

Build a client-side debug panel (toggle with a key) that shows:

- Current FPS and frame time.
- Live particle estimate.
- Active sounds.
- Active animation tracks.
- Number of parts in view.
- A button to disable all FX, all lights, and all UI.
- A button to spawn 10 copies of the current effect.

This is how you find the effect that is actually expensive. Guessing is slower.

## 9. Tech-art QA

- [ ] Player animations play on the client with no input delay.
- [ ] NPC animations are server-owned and consistent.
- [ ] Damage is server-authoritative; FX is cosmetic.
- [ ] Effects are pooled or cleaned up; no leak after 10 minutes.
- [ ] Assets preload before gameplay.
- [ ] Distance LOD disables off-screen effects.
- [ ] Streaming works; no nil references.
- [ ] 60 FPS on the target device with 10–20 concurrent effects.
- [ ] No per-frame `GetService`, table churn, or `Instance.new` in hot loops.
- [ ] MicroProfiler shows no unexplained spikes.
- [ ] The debug panel can isolate FX/lights/UI.
