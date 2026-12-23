--!nocheck
-- VoxelDebris.luau
-- Pooled cube debris for voxel/blocky destruction. Parts are anchored and moved
-- by hand: no physics bodies, no per-impact Instance.new, no unanchored clutter.
--
-- local debris = VoxelDebris.new(workspace, {
--     poolSize = 64,
--     palette = { Color3.fromRGB(58, 63, 75), Color3.fromRGB(86, 93, 107) },
-- })
-- debris:emit(hitPosition, 16)
-- debris:destroy()
--
-- Rules:
--   * 8–24 cubes per impact. More reads as a particle system with extra steps.
--   * Colors come from the zone palette's shadow/base steps, not random hues.
--   * Cubes are grid-scaled (0.15–0.4 studs), never one part per source voxel.
--   * Decorative debris is non-query, non-touch, shadowless, and massless.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local VoxelDebris = {}
VoxelDebris.__index = VoxelDebris

local DEFAULTS = {
    poolSize = 64,
    minSize = 0.18,
    maxSize = 0.4,
    minLife = 0.45,
    maxLife = 0.9,
    minSpeed = 6,
    maxSpeed = 14,
    gravityScale = 1,
}

local function finiteNumber(value, fallback)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        return fallback
    end
    return value
end

local function setting(options, key)
    local value = options and options[key]
    if value == nil then
        return DEFAULTS[key]
    end
    return value
end

local DEFAULT_PALETTE = {
    Color3.fromRGB(58, 63, 75),
    Color3.fromRGB(86, 93, 107),
    Color3.fromRGB(124, 132, 148),
}

function VoxelDebris.new(parent, options)
    local container = parent or Workspace
    assert(
        typeof(container) == "Instance" and container:IsA("Instance"),
        "VoxelDebris.new needs a parent Instance"
    )
    assert(options == nil or type(options) == "table", "VoxelDebris options must be a table")

    local self = setmetatable({}, VoxelDebris)
    self.options = options or {}
    local suppliedPalette = options and options.palette
    if type(suppliedPalette) ~= "table" then
        suppliedPalette = DEFAULT_PALETTE
    end
    local palette = {}
    for index = 1, #suppliedPalette do
        local color = suppliedPalette[index]
        if typeof(color) == "Color3" then
            palette[#palette + 1] = color
        end
    end
    if #palette == 0 then
        for index = 1, #DEFAULT_PALETTE do
            palette[index] = DEFAULT_PALETTE[index]
        end
    end
    self.palette = palette
    -- A `0` gravity option is valid and must not fall back to Workspace gravity.
    local gravityOption = options and options.gravity
    self.gravity = finiteNumber(gravityOption, Workspace.Gravity)
    self.entries = {}
    self.activeCount = 0

    local folder = Instance.new("Folder")
    folder.Name = "VoxelDebris"
    folder.Parent = container
    self.folder = folder

    local poolSize = math.clamp(math.floor(finiteNumber(setting(options, "poolSize"), DEFAULTS.poolSize)), 8, 256)
    for index = 1, poolSize do
        local part = Instance.new("Part")
        part.Name = "Debris" .. index
        part.Shape = Enum.PartType.Block
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.CanTouch = false
        part.CastShadow = false
        part.Massless = true
        part.Material = Enum.Material.SmoothPlastic
        part.TopSurface = Enum.SurfaceType.Smooth
        part.BottomSurface = Enum.SurfaceType.Smooth
        part.Transparency = 1
        part.Size = Vector3.new(0.25, 0.25, 0.25)
        part.Parent = folder

        self.entries[index] = {
            part = part,
            age = 0,
            life = 0,
            alive = false,
            velocity = Vector3.zero,
            spin = Vector3.zero,
        }
    end

    self.connection = RunService.Heartbeat:Connect(function(deltaTime)
        self:_update(deltaTime)
    end)
    return self
end

function VoxelDebris:_acquire()
    local oldest = nil
    local oldestAge = -1
    for _, entry in self.entries do
        if not entry.alive then
            return entry
        end
        if entry.age > oldestAge then
            oldestAge = entry.age
            oldest = entry
        end
    end
    return oldest
end

function VoxelDebris:_update(deltaTime)
    if self.folder == nil or self.folder.Parent == nil then
        -- A folder removed from the DataModel stops receiving visuals; drop all
        -- active entries so getActiveCount() cannot stay stale.
        for _, entry in self.entries do
            if entry.alive then
                entry.alive = false
                entry.part.Transparency = 1
            end
        end
        self.activeCount = 0
        return
    end
    local gravityScale = finiteNumber(setting(self.options, "gravityScale"), DEFAULTS.gravityScale)
    local active = 0
    for _, entry in self.entries do
        if not entry.alive then
            continue
        end
        active += 1
        entry.age += deltaTime

        local velocity = entry.velocity
        velocity += Vector3.new(0, -self.gravity * gravityScale * deltaTime, 0)
        entry.velocity = velocity

        local part = entry.part
        local nextPosition = part.Position + velocity * deltaTime
        part.CFrame = CFrame.new(nextPosition)
            * part.CFrame.Rotation
            * CFrame.Angles(entry.spin.X * deltaTime, entry.spin.Y * deltaTime, entry.spin.Z * deltaTime)

        local fadeStart = entry.life * 0.65
        if entry.age > fadeStart then
            local fade = (entry.age - fadeStart) / math.max(0.01, entry.life - fadeStart)
            part.Transparency = math.clamp(fade, 0, 1)
        end

        if entry.age >= entry.life then
            entry.alive = false
            part.Transparency = 1
            -- The entry was counted as active at the top of this loop; it is not
            -- active for the next frame, so do not report it in activeCount.
            active -= 1
        end
    end
    self.activeCount = active
end

function VoxelDebris:emit(position, count)
    assert(
        typeof(position) == "Vector3"
            and finiteNumber(position.X, nil) ~= nil
            and finiteNumber(position.Y, nil) ~= nil
            and finiteNumber(position.Z, nil) ~= nil,
        "VoxelDebris:emit needs a finite Vector3 position"
    )
    if self.folder == nil or self.folder.Parent == nil then
        return 0
    end
    if count == nil then
        count = 12
    end
    local rawCount = finiteNumber(count, nil)
    if rawCount == nil or rawCount < 1 then
        -- Zero, negative, and non-finite counts emit nothing and never recycle
        -- or reset a live slot.
        return 0
    end
    local amount = math.clamp(math.floor(rawCount), 1, 32)
    local emitted = 0
    local minSize = math.max(0.01, finiteNumber(setting(self.options, "minSize"), DEFAULTS.minSize))
    local maxSize = math.max(minSize, finiteNumber(setting(self.options, "maxSize"), DEFAULTS.maxSize))
    local minLife = math.max(0.05, finiteNumber(setting(self.options, "minLife"), DEFAULTS.minLife))
    local maxLife = math.max(minLife, finiteNumber(setting(self.options, "maxLife"), DEFAULTS.maxLife))
    local minSpeed = math.max(0, finiteNumber(setting(self.options, "minSpeed"), DEFAULTS.minSpeed))
    local maxSpeed = math.max(minSpeed, finiteNumber(setting(self.options, "maxSpeed"), DEFAULTS.maxSpeed))

    for _ = 1, amount do
        local entry = self:_acquire()
        if entry == nil then
            return emitted
        end
        local wasAlive = entry.alive
        local size = minSize + math.random() * (maxSize - minSize)
        local part = entry.part
        part.Size = Vector3.new(size, size, size)
        part.Color = self.palette[math.random(1, #self.palette)]
        part.Transparency = 0
        part.CFrame = CFrame.new(
            position + Vector3.new(
                (math.random() - 0.5) * 0.6,
                (math.random() - 0.5) * 0.6,
                (math.random() - 0.5) * 0.6
            )
        ) * CFrame.Angles(
            math.random() * math.pi,
            math.random() * math.pi,
            math.random() * math.pi
        )

        local direction = Vector3.new(
            math.random() - 0.5,
            math.random() * 0.8 + 0.2,
            math.random() - 0.5
        ).Unit
        local speed = minSpeed + math.random() * (maxSpeed - minSpeed)

        entry.age = 0
        entry.life = minLife + math.random() * (maxLife - minLife)
        entry.alive = true
        entry.velocity = direction * speed
        entry.spin = Vector3.new(
            (math.random() - 0.5) * 18,
            (math.random() - 0.5) * 18,
            (math.random() - 0.5) * 18
        )
        if not wasAlive then
            self.activeCount = (self.activeCount or 0) + 1
        end
        emitted += 1
    end
    return emitted
end

function VoxelDebris:getActiveCount()
    return self.activeCount or 0
end

function VoxelDebris:destroy()
    if self.connection ~= nil then
        self.connection:Disconnect()
        self.connection = nil
    end
    if self.folder ~= nil then
        self.folder:Destroy()
        self.folder = nil
    end
    self.entries = {}
    self.activeCount = 0
end

return VoxelDebris
