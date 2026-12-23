--!nocheck
-- PetFollower.luau
-- Client-side cosmetic pet follow with formation slots, bobbing, and catch-up.
--
-- The pet model must be cosmetic: anchored (or welded to an anchored root),
-- CanCollide=false, CanQuery=false, CanTouch=false. Do not give a cosmetic pet
-- a Humanoid; use an AnimationController + Animator.
--
-- local pet = PetFollower.new(model, { radius = 4.5, height = 1.2 })
-- pet:setOwner(player.Character)
-- pet:setSlot(2, 4) -- slot 2 of 4
-- pet:destroy()
--
-- Rules:
--   * Update in Heartbeat, not RenderStepped; the pet does not own the camera.
--   * Smooth with 1 - exp(-lerp * dt) so the follow speed is frame-rate independent.
--   * Catch up with a teleport, not with a faster lerp that never arrives.
--   * Cap the visible pet count at the caller; this module does not expand it.

local RunService = game:GetService("RunService")

local PetFollower = {}
PetFollower.__index = PetFollower

local DEFAULTS = {
    radius = 4.5,
    height = 1.2,
    followLerp = 8,
    bobAmplitude = 0.32,
    bobSpeed = 2.2,
    maxDistance = 24,
    updateRate = 30,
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
    return finiteNumber(value, DEFAULTS[key])
end

local function flat(vector)
    return Vector3.new(vector.X, 0, vector.Z)
end

local function isPositiveInteger(value)
    return finiteNumber(value, nil) ~= nil and value >= 1 and math.floor(value) == value
end

function PetFollower.new(model, options)
    assert(typeof(model) == "Instance" and model:IsA("Model"), "PetFollower.new needs a Model")
    assert(model.PrimaryPart ~= nil, "PetFollower model needs a PrimaryPart")
    assert(options == nil or type(options) == "table", "PetFollower options must be a table")

    local self = setmetatable({}, PetFollower)
    self.model = model
    self.options = options or {}
    self.ownerRoot = nil
    self.slot = 1
    self.slotCount = 1
    self.elapsed = 0
    self.accumulator = 0
    self.phase = math.random() * math.pi * 2
    self.connection = RunService.Heartbeat:Connect(function(deltaTime)
        self:_update(deltaTime)
    end)
    return self
end

function PetFollower:_formationOffset()
    local count = math.max(1, self.slotCount)
    local angle = ((self.slot - 1) / count) * math.pi * 2 + math.pi
    local radius = setting(self.options, "radius")
    return Vector3.new(
        math.cos(angle) * radius,
        0,
        math.sin(angle) * radius
    )
end

function PetFollower:_update(deltaTime)
    local ownerRoot = self.ownerRoot
    if ownerRoot == nil or ownerRoot.Parent == nil then
        self.accumulator = 0
        return
    end
    if self.model == nil or self.model.Parent == nil then
        self.accumulator = 0
        return
    end

    local updateRate = math.clamp(setting(self.options, "updateRate"), 5, 60)
    local interval = 1 / updateRate
    self.accumulator += deltaTime
    if self.accumulator < interval then
        return
    end

    local step = self.accumulator
    self.accumulator = 0
    self.elapsed += step

    local bob = math.sin(self.elapsed * setting(self.options, "bobSpeed") + self.phase)
        * setting(self.options, "bobAmplitude")

    -- Formation stays on a horizontal ring. Using the owner's full CFrame would
    -- tilt the ring and make pets orbit when the owner falls or leans.
    local ownerPosition = ownerRoot.Position
    local look = flat(ownerRoot.CFrame.LookVector)
    if look.Magnitude < 0.01 then
        look = Vector3.new(0, 0, -1)
    end
    look = look.Unit
    local flatFrame = CFrame.lookAt(ownerPosition, ownerPosition + look)
    local target = flatFrame:PointToWorldSpace(self:_formationOffset())
    target += Vector3.new(0, setting(self.options, "height") + bob, 0)

    local current = self.model:GetPivot().Position
    if (current - target).Magnitude > math.max(0, setting(self.options, "maxDistance")) then
        current = target
    else
        local followLerp = math.max(0, setting(self.options, "followLerp"))
        local alpha = 1 - math.exp(-followLerp * step)
        current = current:Lerp(target, alpha)
    end

    self.model:PivotTo(CFrame.lookAt(current, current + look))
end

function PetFollower:setOwner(characterOrRoot)
    local root = characterOrRoot
    if typeof(root) == "Instance" and root:IsA("Model") then
        root = root:FindFirstChild("HumanoidRootPart") or root.PrimaryPart
    end
    if root ~= nil then
        assert(typeof(root) == "Instance" and root:IsA("BasePart"), "setOwner needs a character or BasePart")
    end
    self.ownerRoot = root
end

function PetFollower:setSlot(slot, count)
    -- Invalid arguments (nil, non-numbers, NaN/infinity, fractions, zero, or
    -- negatives) are ignored instead of moving this pet or resizing the
    -- formation under the other pets.
    if isPositiveInteger(slot) then
        self.slot = math.floor(slot)
        if self.slotCount < self.slot then
            self.slotCount = self.slot
        end
    end
    if isPositiveInteger(count) then
        self.slotCount = math.max(self.slot, math.floor(count))
    end
end

function PetFollower:setUpdateRate(hz)
    local value = finiteNumber(hz, nil)
    if value ~= nil then
        self.options.updateRate = math.clamp(value, 5, 60)
    end
end

function PetFollower:getOwnerRoot()
    return self.ownerRoot
end

function PetFollower:destroy()
    if self.connection ~= nil then
        self.connection:Disconnect()
        self.connection = nil
    end
    self.ownerRoot = nil
    self.model = nil
end

return PetFollower
