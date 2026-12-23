--!nocheck
-- DamageNumbers.luau
-- Pooled world-space damage numbers. One BillboardGui per pooled entry, one
-- Heartbeat loop for all of them. Nothing is created at the moment of impact.
--
-- local numbers = DamageNumbers.new(player.PlayerGui, { poolSize = 32 })
-- numbers:spawn(hitPosition, 128, "crit")
-- numbers:spawn(hitPosition, 24, "heal")
-- numbers:destroy()
--
-- Rules:
--   * Preallocate the pool. Instance.new on impact is a frame spike.
--   * Parent BillboardGuis to PlayerGui and adornee an Attachment; do not
--     create a Part per hit.
--   * Cap concurrent numbers and hide beyond MaxDistance.
--   * Crits need a size/shape difference, not only a color.
--   * Merge repeated hits in the caller if the game produces many per second.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local DamageNumbers = {}
DamageNumbers.__index = DamageNumbers

local KINDS = {
    normal = {
        color = Color3.fromRGB(242, 242, 242),
        size = 22,
        width = 120,
        height = 40,
        rise = 2.0,
        life = 0.45,
        pop = false,
    },
    crit = {
        color = Color3.fromRGB(255, 176, 32),
        size = 30,
        width = 150,
        height = 52,
        rise = 2.5,
        life = 0.6,
        pop = true,
    },
    heal = {
        color = Color3.fromRGB(111, 224, 138),
        size = 24,
        width = 130,
        height = 44,
        rise = 1.5,
        life = 0.5,
        pop = false,
    },
    shield = {
        color = Color3.fromRGB(111, 168, 255),
        size = 22,
        width = 120,
        height = 40,
        rise = 1.0,
        life = 0.4,
        pop = false,
    },
}

local function finiteNumber(value, fallback)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        return fallback
    end
    return value
end

local function easeOut(t)
    local inverse = 1 - t
    return 1 - inverse * inverse
end

local function formatAmount(amount)
    local rounded = math.floor(amount + 0.5)
    if rounded >= 1000 then
        return string.format("%.1fk", rounded / 1000)
    end
    return tostring(rounded)
end

function DamageNumbers.new(playerGui, options)
    assert(
        typeof(playerGui) == "Instance" and playerGui:IsA("PlayerGui"),
        "DamageNumbers.new needs PlayerGui"
    )
    assert(options == nil or type(options) == "table", "DamageNumbers options must be a table")
    local poolSize = math.clamp(math.floor(finiteNumber(options and options.poolSize, 32)), 4, 128)
    local maxDistance = math.max(1, finiteNumber(options and options.maxDistance, 100))

    local self = setmetatable({}, DamageNumbers)
    self.playerGui = playerGui
    self.entries = {}
    self.accumulator = 0
    self.activeCount = 0
    self.destroyed = false

    local anchor = Instance.new("Part")
    anchor.Name = "ApexDamageAnchor"
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanQuery = false
    anchor.CanTouch = false
    anchor.CastShadow = false
    anchor.Transparency = 1
    anchor.Size = Vector3.new(0.05, 0.05, 0.05)
    anchor.Parent = Workspace
    self.anchor = anchor

    for index = 1, poolSize do
        local attachment = Instance.new("Attachment")
        attachment.Name = "DamageAnchor" .. index
        attachment.Parent = anchor

        local gui = Instance.new("BillboardGui")
        gui.Name = "Damage" .. index
        gui.Adornee = attachment
        gui.Parent = playerGui
        gui.AlwaysOnTop = true
        gui.LightInfluence = 0
        gui.MaxDistance = maxDistance
        gui.Size = UDim2.fromOffset(120, 40)
        gui.StudsOffsetWorldSpace = Vector3.zero
        gui.Enabled = false

        local label = Instance.new("TextLabel")
        label.Name = "Amount"
        label.BackgroundTransparency = 1
        label.Size = UDim2.fromScale(1, 1)
        label.Font = Enum.Font.GothamBold
        label.Text = ""
        label.TextColor3 = KINDS.normal.color
        label.TextSize = KINDS.normal.size
        label.TextScaled = false
        label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        label.TextStrokeTransparency = 0.35
        label.TextXAlignment = Enum.TextXAlignment.Center
        label.TextYAlignment = Enum.TextYAlignment.Center
        label.RichText = false
        label.Parent = gui

        local scale = Instance.new("UIScale")
        scale.Name = "Pop"
        scale.Scale = 1
        scale.Parent = label

        self.entries[index] = {
            attachment = attachment,
            gui = gui,
            label = label,
            scale = scale,
            age = 0,
            life = 0,
            alive = false,
            drift = Vector3.zero,
            offset = Vector3.zero,
            pop = false,
        }
    end

    self.connection = RunService.Heartbeat:Connect(function(deltaTime)
        self:_update(deltaTime)
    end)
    return self
end

function DamageNumbers:_acquire()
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

function DamageNumbers:_update(deltaTime)
    local active = 0
    for _, entry in self.entries do
        if not entry.alive then
            continue
        end
        active += 1
        entry.age += deltaTime
        local t = math.clamp(entry.age / entry.life, 0, 1)
        local rise = entry.rise or 2
        entry.gui.StudsOffsetWorldSpace = entry.offset
            + Vector3.new(0, rise * easeOut(t), 0)
        entry.label.TextTransparency = t * t
        entry.label.TextStrokeTransparency = math.min(1, 0.35 + t)

        if entry.pop then
            local popScale = 1
            if t < 0.12 then
                popScale = 1.3
            elseif t < 0.3 then
                popScale = 1.3 - ((t - 0.12) / 0.18) * 0.3
            end
            entry.scale.Scale = popScale
        end

        if t >= 1 then
            entry.alive = false
            entry.gui.Enabled = false
            active -= 1
        end
    end
    self.activeCount = active
end

function DamageNumbers:spawn(position, amount, kind)
    assert(not self.destroyed, "DamageNumbers has been destroyed")
    assert(
        typeof(position) == "Vector3"
            and finiteNumber(position.X, nil) ~= nil
            and finiteNumber(position.Y, nil) ~= nil
            and finiteNumber(position.Z, nil) ~= nil,
        "DamageNumbers:spawn needs a finite Vector3 position"
    )
    assert(
        type(amount) == "number" and amount == amount and amount ~= math.huge and amount ~= -math.huge,
        "DamageNumbers:spawn needs a finite amount"
    )
    local entry = self:_acquire()
    if entry == nil then
        return nil
    end
    local spec = KINDS[kind] or KINDS.normal
    local wasAlive = entry.alive

    entry.age = 0
    entry.life = spec.life
    entry.rise = spec.rise
    entry.pop = spec.pop
    entry.alive = true
    entry.attachment.WorldPosition = position
    entry.offset = Vector3.new(
        (math.random() - 0.5) * 0.6,
        0,
        (math.random() - 0.5) * 0.6
    )
    entry.gui.Size = UDim2.fromOffset(spec.width, spec.height)
    entry.gui.StudsOffsetWorldSpace = entry.offset
    entry.gui.Enabled = true

    entry.label.Text = formatAmount(amount)
    entry.label.TextColor3 = spec.color
    entry.label.TextSize = spec.size
    entry.label.TextTransparency = 0
    entry.label.TextStrokeTransparency = 0.35
    entry.scale.Scale = spec.pop and 1.3 or 1
    if not wasAlive then
        self.activeCount += 1
    end
    return entry
end

function DamageNumbers:setMaxDistance(distance)
    assert(not self.destroyed, "DamageNumbers has been destroyed")
    local safe = finiteNumber(distance, nil)
    if safe == nil then
        return
    end
    safe = math.max(1, safe)
    for _, entry in self.entries do
        entry.gui.MaxDistance = safe
    end
end

function DamageNumbers:getActiveCount()
    return self.activeCount or 0
end

function DamageNumbers:destroy()
    self.destroyed = true
    if self.connection ~= nil then
        self.connection:Disconnect()
        self.connection = nil
    end
    for _, entry in self.entries do
        entry.gui:Destroy()
    end
    if self.anchor ~= nil then
        self.anchor:Destroy()
        self.anchor = nil
    end
    self.entries = {}
    self.activeCount = 0
end

return DamageNumbers
