--!nocheck
-- ImpactFX.luau
-- Pooled impact burst for client-side presentation.
--
-- Use for physical hits, sparks, dust, and small magic impacts. This is not a
-- full VFX system: it is the reliable base layer that should never allocate a
-- part at the moment of impact.
--
-- local fx = ImpactFX.new(workspace, { poolSize = 8 })
-- fx:play(position, normal, Color3.fromRGB(255, 196, 120), 1)
--
-- Put the folder in a client-only location (for example, a Folder in
-- ReplicatedStorage created by the client, or a parent passed from the
-- client). Do not replicate cosmetic bursts from the server.
--
-- What to tune first: `particles`, `speed`, and `lifetime`. The color should
-- match the damage type, not the weapon's paint.

local TweenService = game:GetService("TweenService")

local ImpactFX = {}
ImpactFX.__index = ImpactFX

local DEFAULTS = {
    poolSize = 8,
    particles = 14,
    lifetime = 0.55,
    speed = 18,
    size = 0.9,
    lightBrightness = 2.4,
    lightRange = 11,
}

local function finiteNumber(value, fallback)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        return fallback
    end
    return value
end

local function clampNumber(value, fallback, min, max)
    value = finiteNumber(value, fallback)
    if value < min then
        return min
    elseif value > max then
        return max
    end
    return value
end

local function setting(options, key)
    local value = options and options[key]
    if value == nil then
        return DEFAULTS[key]
    end
    return finiteNumber(value, DEFAULTS[key])
end

local function clampScale(scale)
    if type(scale) ~= "number" or scale ~= scale or scale == math.huge or scale == -math.huge then
        return 1
    end
    return math.clamp(scale, 0.35, 3)
end

function ImpactFX.new(parent, options)
    assert(parent == nil or typeof(parent) == "Instance", "ImpactFX.new parent must be an Instance")
    assert(options == nil or type(options) == "table", "ImpactFX options must be a table")
    local self = setmetatable({}, ImpactFX)
    self.options = options or {}
    self.cursor = 0
    self.items = {}

    local folder = Instance.new("Folder")
    folder.Name = "Apex_ImpactFX"
    folder.Parent = parent or workspace
    self.folder = folder

    local poolRaw = setting(self.options, "poolSize")
    if type(poolRaw) ~= "number" or poolRaw ~= poolRaw then
        poolRaw = DEFAULTS.poolSize
    end
    local poolSize = math.clamp(math.floor(poolRaw), 1, 64)
    for _ = 1, poolSize do
        local part = Instance.new("Part")
        part.Name = "Impact"
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.CanTouch = false
        part.CastShadow = false
        part.Transparency = 1
        part.Size = Vector3.new(0.2, 0.2, 0.2)
        part.CFrame = CFrame.new(0, -1000, 0)
        part.Parent = folder

        -- Identity Attachment. For an emitter parented to an Attachment, the
        -- attachment's orientation (not EmissionDirection) sets the emission
        -- direction. Because the attachment is identity relative to the part,
        -- particles emit along the part's LookVector, which play() points at
        -- the surface normal with CFrame.lookAt.
        local attachment = Instance.new("Attachment")
        attachment.Name = "Burst"
        attachment.CFrame = CFrame.identity
        attachment.Parent = part

        local emitter = Instance.new("ParticleEmitter")
        emitter.Name = "Burst"
        emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        emitter.Rate = 0
        emitter.Enabled = false
        emitter.Color = ColorSequence.new(Color3.fromRGB(255, 214, 160))
        emitter.Size = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1.1),
            NumberSequenceKeypoint.new(0.35, 0.8),
            NumberSequenceKeypoint.new(1, 0),
        })
        emitter.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.05),
            NumberSequenceKeypoint.new(0.7, 0.35),
            NumberSequenceKeypoint.new(1, 1),
        })
        emitter.Lifetime = NumberRange.new(0.18, 0.42)
        emitter.Speed = NumberRange.new(12, 22)
        emitter.SpreadAngle = Vector2.new(38, 38)
        emitter.Rotation = NumberRange.new(0, 360)
        emitter.RotSpeed = NumberRange.new(-220, 220)
        emitter.Acceleration = Vector3.new(0, -28, 0)
        emitter.Drag = 1.8
        emitter.LightEmission = 0.75
        emitter.LightInfluence = 0
        emitter.ZOffset = 0.1
        emitter.Parent = attachment

        local light = Instance.new("PointLight")
        light.Name = "Flash"
        light.Brightness = 0
        light.Range = clampNumber(setting(self.options, "lightRange"), DEFAULTS.lightRange, 0, 60)
        light.Shadows = false
        light.Color = Color3.fromRGB(255, 214, 160)
        light.Parent = part

        table.insert(self.items, {
            part = part,
            emitter = emitter,
            light = light,
            tween = nil,
        })
    end

    return self
end

function ImpactFX:play(position, normal, color, scale)
    assert(
        typeof(position) == "Vector3"
            and finiteNumber(position.X, nil) ~= nil
            and finiteNumber(position.Y, nil) ~= nil
            and finiteNumber(position.Z, nil) ~= nil,
        "ImpactFX:play needs a finite Vector3 position"
    )
    assert(
        typeof(normal) == "Vector3"
            and finiteNumber(normal.X, nil) ~= nil
            and finiteNumber(normal.Y, nil) ~= nil
            and finiteNumber(normal.Z, nil) ~= nil
            and finiteNumber(normal.Magnitude, nil) ~= nil
            and normal.Magnitude > 0.001,
        "ImpactFX:play needs a finite, non-zero surface normal"
    )
    if color ~= nil then
        assert(typeof(color) == "Color3", "ImpactFX:play color must be a Color3")
    end

    if self.folder == nil or self.folder.Parent == nil or #self.items == 0 then
        return
    end

    local resolvedScale = clampScale(scale)
    local resolvedColor = color or Color3.fromRGB(255, 214, 160)
    self.cursor = (self.cursor % #self.items) + 1
    local item = self.items[self.cursor]

    -- Lift the burst 0.05 studs off the surface to avoid z-fighting, and point
    -- the part's LookVector (and therefore the identity attachment) outward
    -- along the surface normal.
    item.part.CFrame = CFrame.lookAt(position + normal.Unit * 0.05, position + normal.Unit)

    local lifetime = clampNumber(
        setting(self.options, "lifetime") * math.clamp(resolvedScale, 0.75, 1.5),
        DEFAULTS.lifetime,
        0.05,
        8
    )
    local baseParticles = clampNumber(setting(self.options, "particles"), DEFAULTS.particles, 1, 64)
    local particles = math.clamp(math.floor(baseParticles * resolvedScale), 1, 96)
    local speed = clampNumber(setting(self.options, "speed"), DEFAULTS.speed, 0, 100) * resolvedScale
    local size = clampNumber(setting(self.options, "size"), DEFAULTS.size, 0.05, 10) * resolvedScale
    local brightness = clampNumber(setting(self.options, "lightBrightness"), DEFAULTS.lightBrightness, 0, 10)
        * resolvedScale

    item.emitter.Color = ColorSequence.new(
        resolvedColor,
        resolvedColor:Lerp(Color3.fromRGB(255, 255, 255), 0.35)
    )
    item.emitter.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, size),
        NumberSequenceKeypoint.new(0.35, size * 0.7),
        NumberSequenceKeypoint.new(1, 0),
    })
    item.emitter.Lifetime = NumberRange.new(lifetime * 0.55, lifetime)
    item.emitter.Speed = NumberRange.new(speed * 0.7, speed * 1.25)
    item.emitter:Emit(particles)

    item.light.Color = resolvedColor
    item.light.Brightness = brightness
    if item.tween then
        item.tween:Cancel()
    end
    item.tween = TweenService:Create(
        item.light,
        TweenInfo.new(lifetime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { Brightness = 0 }
    )
    item.tween:Play()
end

function ImpactFX:destroy()
    for _, item in ipairs(self.items) do
        if item.tween ~= nil then
            item.tween:Cancel()
            item.tween = nil
        end
    end
    if self.folder then
        self.folder:Destroy()
        self.folder = nil
    end
    self.items = {}
end

return ImpactFX
