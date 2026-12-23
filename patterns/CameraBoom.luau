--!nocheck
-- CameraBoom.luau
-- Client-side third-person boom collision helper.
--
-- local boom = CameraBoom.new({ ignore = { character }, rays = 3, margin = 0.75 })
-- -- every frame, after computing the desired camera position:
-- boom:setIgnore({ character }) -- again after a respawn replaces the character
-- local position, length = boom:solve(pivot, desired, deltaTime)
-- if boom:isClose() then fadeCharacter() end
-- camera.CFrame = CFrame.lookAt(position, pivot)
--
-- This module does not bind RenderStepped. Call solve() once per frame from
-- your camera rig, before CameraShake applies its additive offset.
--
-- Rules:
--   * Rays fan from the pivot, so the camera cannot slip through a door frame.
--   * Blocked -> clamp length in the same frame. Clear -> release-smooth; a
--     camera that snaps back out jitters.
--   * Collision changes boom length only. Yaw and pitch stay player-owned.
--   * One RaycastParams is reused: no Instance.new, no tables per solve.
--   * At close range, fade the character instead of pushing the camera into
--     geometry or enforcing a minimum distance past the hit point.

local Workspace = game:GetService("Workspace")

local CameraBoom = {}
CameraBoom.__index = CameraBoom

local DEFAULTS = {
    rays = 3,
    spread = 12,
    margin = 0.75,
    release = 6,
    closeDistance = 1.5,
    ignoreWater = true,
    respectCanCollide = true,
}

local function finiteNumber(value, fallback)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        return fallback
    end
    return value
end

local function finiteVector3(value)
    return typeof(value) == "Vector3"
        and finiteNumber(value.X, nil) ~= nil
        and finiteNumber(value.Y, nil) ~= nil
        and finiteNumber(value.Z, nil) ~= nil
end

local function setting(options, key)
    local value = options and options[key]
    if value == nil then
        return DEFAULTS[key]
    end
    return value
end

function CameraBoom.new(options)
    assert(options == nil or type(options) == "table", "CameraBoom options must be a table")
    local self = setmetatable({}, CameraBoom)
    self.options = options or {}
    self.length = nil
    self.recovering = false
    self.blocked = false
    self.close = false

    self.params = RaycastParams.new()
    self.params.FilterType = Enum.RaycastFilterType.Exclude
    self.params.IgnoreWater = setting(self.options, "ignoreWater") and true or false
    self.params.RespectCanCollide = setting(self.options, "respectCanCollide") and true or false
    self:setIgnore(self.options.ignore or {})
    return self
end

function CameraBoom:setIgnore(instances)
    assert(self.params ~= nil, "CameraBoom has been destroyed")
    assert(type(instances) == "table", "CameraBoom:setIgnore needs an array of Instances")
    local copy = {}
    for _, instance in ipairs(instances) do
        if typeof(instance) == "Instance" then
            table.insert(copy, instance)
        end
    end
    self.params.FilterDescendantsInstances = copy
end

function CameraBoom:reset()
    self.length = nil
    self.recovering = false
    self.blocked = false
    self.close = false
end

function CameraBoom:solve(pivot, desired, deltaTime)
    assert(self.params ~= nil, "CameraBoom has been destroyed")
    assert(
        finiteVector3(pivot) and finiteVector3(desired),
        "CameraBoom:solve needs two finite Vector3s"
    )
    assert(
        type(deltaTime) == "number" and deltaTime == deltaTime and deltaTime >= 0 and deltaTime < math.huge,
        "CameraBoom:solve needs a finite deltaTime >= 0"
    )

    local offset = desired - pivot
    local desiredLength = offset.Magnitude
    if desiredLength < 0.0001 then
        self.length = 0
        self.recovering = false
        self.blocked = false
        self.close = true
        return desired, 0
    end

    local axis = offset.Unit
    local safeLength = desiredLength
    local margin = math.clamp(finiteNumber(setting(self.options, "margin"), DEFAULTS.margin), 0, 5)

    local centerHit = Workspace:Raycast(pivot, axis * desiredLength, self.params)
    if centerHit ~= nil then
        safeLength = math.min(safeLength, math.max(0, centerHit.Distance - margin))
    end

    local rays = math.clamp(math.floor(finiteNumber(setting(self.options, "rays"), DEFAULTS.rays)), 1, 5)
    if rays == 2 then
        -- One side ray is asymmetric and misses the opposite door frame.
        rays = 3
    end
    local ring = rays - 1
    local spread = math.rad(math.clamp(finiteNumber(setting(self.options, "spread"), DEFAULTS.spread), 0, 35))
    if ring > 0 and spread > 0 then
        -- Build an orthonormal basis around axis without CFrame.lookAt, which
        -- has no stable up vector when the camera looks straight up or down.
        local reference = math.abs(axis.Y) > 0.95 and Vector3.new(0, 0, -1) or Vector3.new(0, 1, 0)
        local right = axis:Cross(reference).Unit
        local up = right:Cross(axis).Unit
        local spreadTangent = math.tan(spread)

        for index = 1, ring do
            local angle = (index / ring) * math.pi * 2
            local side = (right * math.cos(angle) + up * math.sin(angle)) * spreadTangent
            local direction = (axis + side).Unit
            local result = Workspace:Raycast(pivot, direction * desiredLength, self.params)
            if result ~= nil then
                -- Project the hit back onto the boom axis, then keep the margin.
                local projected = result.Distance * direction:Dot(axis) - margin
                if projected < safeLength then
                    safeLength = math.max(0, projected)
                end
            end
        end
    end

    local blocked = safeLength < desiredLength - 0.0001
    self.blocked = blocked

    local current = self.length
    if current == nil then
        current = safeLength
        self.recovering = blocked
    elseif safeLength < current then
        -- A blocked boom (or a shorter desired boom) clamps immediately. A
        -- fast pull-in is not enough if one frame leaves the lens behind a wall.
        current = safeLength
        self.recovering = blocked
    elseif safeLength > current then
        if self.recovering then
            -- Only collision recovery is smoothed. Normal camera zoom/aim
            -- distance changes stay owned by the rig and take effect at once.
            local release = math.max(0, finiteNumber(setting(self.options, "release"), DEFAULTS.release))
            local alpha
            if release <= 0 then
                -- release = 0 means no smoothing; snap out instead of sticking
                -- at the pulled-in length forever.
                alpha = 1
            else
                alpha = deltaTime > 0 and (1 - math.exp(-release * deltaTime)) or 0
            end
            current = current + (safeLength - current) * alpha
            if current >= safeLength - 0.0001 then
                current = safeLength
            end
            self.recovering = blocked or current < safeLength - 0.0001
        else
            current = safeLength
            self.recovering = false
        end
    else
        self.recovering = blocked
    end

    self.length = current
    local closeDistance = math.max(
        0.05,
        finiteNumber(setting(self.options, "closeDistance"), DEFAULTS.closeDistance)
    )
    self.close = current < closeDistance
    return pivot + axis * current, current
end

function CameraBoom:getLength()
    return self.length
end

function CameraBoom:isBlocked()
    return self.blocked
end

function CameraBoom:isClose()
    return self.close
end

function CameraBoom:destroy()
    self.params = nil
    self.options = nil
    self.length = nil
    self.recovering = false
    self.blocked = false
    self.close = false
end

return CameraBoom
