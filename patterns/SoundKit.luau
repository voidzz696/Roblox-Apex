--!nocheck
-- SoundKit.luau
-- Pooled one-shot sounds for world (3D) and UI (2D) playback.
-- Preallocates Sound instances and hidden emitter parts, caps concurrency,
-- and recycles the slot closest to finishing when the pool is full.
--
-- local kit = SoundKit.new(workspace, { poolSize = 16, uiPoolSize = 8 })
-- kit:playWorld("rbxassetid://123", hitPosition, { volume = 0.6, speedVariance = 0.06 })
-- kit:play2D("rbxassetid://456", { volume = 0.4 })
-- kit:destroy()
--
-- Rules:
--   * Preload SoundIds before combat (ContentProvider:PreloadAsync).
--   * This module is for one-shots. Loops are owned by the system that starts
--     and stops them; do not park a loop in a one-shot pool.
--   * A world Sound must be parented to a BasePart (or Attachment) to be 3D.
--   * No Instance.new during play. Pool exhaustion recycles; it never expands.

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local SoundKit = {}
SoundKit.__index = SoundKit

local DEFAULTS = {
    poolSize = 16,
    uiPoolSize = 8,
    volume = 0.5,
    speed = 1,
    speedVariance = 0.04,
    minDistance = 8,
    maxDistance = 80,
    fallbackDuration = 1.5,
    rollOffMode = Enum.RollOffMode.Inverse,
}

local function finiteNumber(value, fallback)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        return fallback
    end
    return value
end

local function safeCount(value, min, max, fallback)
    return math.clamp(math.floor(finiteNumber(value, fallback)), min, max)
end

local function setting(options, key)
    local value = options and options[key]
    if value == nil then
        return DEFAULTS[key]
    end
    return value
end

-- Per-play options override constructor defaults, which override DEFAULTS.
function SoundKit:_setting(options, key)
    local value = options and options[key]
    if value == nil and self.options ~= nil then
        value = self.options[key]
    end
    if value == nil then
        return DEFAULTS[key]
    end
    return value
end

-- Numeric option precedence: a finite per-play value, else the constructor's
-- finite value, else the built-in default. This keeps an invalid per-play
-- override from discarding a deliberately tuned constructor default.
function SoundKit:_number(options, key)
    local fallback = DEFAULTS[key]
    if self.options ~= nil then
        fallback = finiteNumber(self.options[key], fallback)
    end
    return finiteNumber(self:_setting(options, key), fallback)
end

local function newSlot(parent, is3D, name, soundGroup)
    local host = parent
    if is3D then
        host = Instance.new("Part")
        host.Name = name .. "Emitter"
        host.Anchored = true
        host.CanCollide = false
        host.CanQuery = false
        host.CanTouch = false
        host.CastShadow = false
        host.Massless = true
        host.Transparency = 1
        host.Size = Vector3.new(0.05, 0.05, 0.05)
        host.Parent = parent
    end

    local sound = Instance.new("Sound")
    sound.Name = name
    sound.Volume = 0.5
    sound.PlaybackSpeed = 1
    sound.Looped = false
    sound.SoundGroup = soundGroup
    sound.Parent = host

    return {
        host = host,
        sound = sound,
        active = false,
        expiresAt = 0,
        loadConnection = nil,
    }
end

function SoundKit.new(parent, options)
    local container = parent or Workspace
    assert(typeof(container) == "Instance", "SoundKit.new needs a parent Instance")
    assert(options == nil or type(options) == "table", "SoundKit options must be a table")

    local self = setmetatable({}, SoundKit)
    self.options = options or {}
    self.worldSlots = {}
    self.uiSlots = {}
    self.activeCount = 0

    local worldFolder = Instance.new("Folder")
    worldFolder.Name = "SoundKitWorld"
    worldFolder.Parent = container
    self.worldFolder = worldFolder

    local uiFolder = Instance.new("Folder")
    uiFolder.Name = "SoundKitUI"
    uiFolder.Parent = SoundService
    self.uiFolder = uiFolder

    local configuredGroup = self.options.soundGroup
    if configuredGroup ~= nil
        and not (typeof(configuredGroup) == "Instance" and configuredGroup:IsA("SoundGroup")) then
        configuredGroup = nil
    end
    local context = {
        soundGroup = configuredGroup,
    }

    local worldCount = safeCount(setting(self.options, "poolSize"), 2, 64, DEFAULTS.poolSize)
    for index = 1, worldCount do
        self.worldSlots[index] = newSlot(worldFolder, true, "World" .. index, context.soundGroup)
    end

    local uiCount = safeCount(setting(self.options, "uiPoolSize"), 1, 32, DEFAULTS.uiPoolSize)
    for index = 1, uiCount do
        self.uiSlots[index] = newSlot(uiFolder, false, "UI" .. index, context.soundGroup)
    end

    self.groups = { self.worldSlots, self.uiSlots }
    self.connection = RunService.Heartbeat:Connect(function()
        self:_reap()
    end)
    return self
end

function SoundKit:_acquire(slots)
    for _, slot in slots do
        if not slot.active then
            return slot
        end
    end

    -- Pool is full: cut the sound that is closest to finishing.
    local best = nil
    local bestRemaining = math.huge
    local now = os.clock()
    for _, slot in slots do
        local remaining = slot.expiresAt - now
        if remaining < bestRemaining then
            bestRemaining = remaining
            best = slot
        end
    end
    if best ~= nil then
        if best.loadConnection ~= nil then
            best.loadConnection:Disconnect()
            best.loadConnection = nil
        end
        best.sound:Stop()
        best.active = false
        self.activeCount = math.max(0, (self.activeCount or 0) - 1)
    end
    return best
end

function SoundKit:_reap()
    local active = 0
    local now = os.clock()
    for _, slots in self.groups do
        for _, slot in slots do
            if slot.active then
                if now >= slot.expiresAt then
                    if slot.loadConnection ~= nil then
                        slot.loadConnection:Disconnect()
                        slot.loadConnection = nil
                    end
                    slot.sound:Stop()
                    slot.active = false
                else
                    active += 1
                end
            end
        end
    end
    self.activeCount = active
end

function SoundKit:_configure(sound, options)
    local speed = math.clamp(self:_number(options, "speed"), 0.05, 20)
    local variance = math.clamp(self:_number(options, "speedVariance"), 0, 1)
    sound.Volume = math.clamp(self:_number(options, "volume"), 0, 10)
    -- Even an extreme variance option cannot stall, reverse, zero, or blow up
    -- PlaybackSpeed into an invalid value.
    sound.PlaybackSpeed = math.clamp(
        speed * (1 + (math.random() * 2 - 1) * variance),
        0.05,
        20
    )
    sound.Looped = false
    -- Reset on every play: a per-play SoundGroup must not leak into the next
    -- sound that reuses this slot. Invalid overrides fall back to the
    -- constructor's valid group (or none) instead of erroring on assignment.
    local group = self:_setting(options, "soundGroup")
    if group ~= nil and not (typeof(group) == "Instance" and group:IsA("SoundGroup")) then
        group = self.options.soundGroup
    end
    if group ~= nil and not (typeof(group) == "Instance" and group:IsA("SoundGroup")) then
        group = nil
    end
    sound.SoundGroup = group
    local rollOffMode = self:_setting(options, "rollOffMode")
    if typeof(rollOffMode) ~= "EnumItem" or rollOffMode.EnumType ~= Enum.RollOffMode then
        rollOffMode = self.options and self.options.rollOffMode
    end
    if typeof(rollOffMode) ~= "EnumItem" or rollOffMode.EnumType ~= Enum.RollOffMode then
        rollOffMode = DEFAULTS.rollOffMode
    end
    sound.RollOffMode = rollOffMode
    local minDistance = math.max(0.1, self:_number(options, "minDistance"))
    local maxDistance = math.max(minDistance + 1, self:_number(options, "maxDistance"))
    -- Move Min out of the way first when the new Max is below the old Min, so
    -- the RollOffMinDistance <= RollOffMaxDistance constraint never trips.
    if sound.RollOffMinDistance > maxDistance then
        sound.RollOffMinDistance = minDistance
    end
    sound.RollOffMaxDistance = maxDistance
    sound.RollOffMinDistance = minDistance
    return sound.PlaybackSpeed
end

function SoundKit:_start(slot, soundId, options)
    assert(type(soundId) == "string" and soundId ~= "", "SoundKit needs a non-empty SoundId")
    local sound = slot.sound
    if slot.loadConnection ~= nil then
        slot.loadConnection:Disconnect()
        slot.loadConnection = nil
    end
    if sound.Playing then
        sound:Stop()
    end
    sound.SoundId = soundId
    local speed = self:_configure(sound, options)
    sound:Play()

    local length = sound.TimeLength
    local speedSafe = math.clamp(speed, 0.05, 20)
    local fallback = math.clamp(self:_number(options, "fallbackDuration"), 0.05, 60)
    slot.active = true
    slot.expiresAt = os.clock()
        + ((length > 0) and (length / speedSafe) or fallback)
        + 0.1
    if length <= 0 and not sound.IsLoaded then
        -- The asset may still be loading (or may fail). Extend the slot when
        -- the real length arrives; the fallback expiry covers a failed load.
        -- If IsLoaded is already true and TimeLength is still 0, the asset
        -- failed or is silent, so the fallback expiry is final.
        slot.loadConnection = sound.Loaded:Once(function()
            slot.loadConnection = nil
            if slot.active then
                local loaded = sound.TimeLength
                if loaded > 0 then
                    slot.expiresAt = math.max(
                        slot.expiresAt,
                        os.clock() + loaded / speedSafe + 0.1
                    )
                end
            end
        end)
    end
    self.activeCount = (self.activeCount or 0) + 1
    return slot
end

function SoundKit:playWorld(soundId, position, options)
    -- Validate before acquiring: an invalid call must never preempt or cut an
    -- already-playing slot.
    assert(type(soundId) == "string" and soundId ~= "", "SoundKit:playWorld needs a non-empty SoundId")
    assert(
        typeof(position) == "Vector3"
            and finiteNumber(position.X, nil) ~= nil
            and finiteNumber(position.Y, nil) ~= nil
            and finiteNumber(position.Z, nil) ~= nil,
        "playWorld needs a finite Vector3 position"
    )
    assert(options == nil or type(options) == "table", "playWorld options must be a table")
    local slot = self:_acquire(self.worldSlots)
    if slot == nil then
        return nil
    end
    slot.host.Position = position
    return self:_start(slot, soundId, options)
end

function SoundKit:play2D(soundId, options)
    -- Validate before acquiring: an invalid call must never preempt or cut an
    -- already-playing slot.
    assert(type(soundId) == "string" and soundId ~= "", "SoundKit:play2D needs a non-empty SoundId")
    assert(options == nil or type(options) == "table", "play2D options must be a table")
    local slot = self:_acquire(self.uiSlots)
    if slot == nil then
        return nil
    end
    return self:_start(slot, soundId, options)
end

function SoundKit:stopAll()
    for _, slots in self.groups do
        for _, slot in slots do
            if slot.active then
                if slot.loadConnection ~= nil then
                    slot.loadConnection:Disconnect()
                    slot.loadConnection = nil
                end
                slot.sound:Stop()
                slot.active = false
            end
        end
    end
    self.activeCount = 0
end

function SoundKit:getActiveCount()
    return self.activeCount or 0
end

function SoundKit:destroy()
    if self.connection ~= nil then
        self.connection:Disconnect()
        self.connection = nil
    end
    for _, slots in self.groups or {} do
        for _, slot in slots do
            if slot.loadConnection ~= nil then
                slot.loadConnection:Disconnect()
                slot.loadConnection = nil
            end
            slot.active = false
        end
    end
    if self.worldFolder ~= nil then
        self.worldFolder:Destroy()
        self.worldFolder = nil
    end
    if self.uiFolder ~= nil then
        self.uiFolder:Destroy()
        self.uiFolder = nil
    end
    self.worldSlots = {}
    self.uiSlots = {}
    self.groups = {}
    self.activeCount = 0
end

return SoundKit
