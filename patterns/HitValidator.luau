--!nocheck
-- HitValidator.luau
-- Server-side validation for melee and short-range attacks.
--
-- The client sends intent. This module decides whether the hit is legal.
-- It checks, in order: attacker state, target state, cooldown, range,
-- vertical offset, angle, and line of sight. Reject early and silently; log
-- anomalies separately.
--
-- local ok, reason = HitValidator.validate(player, targetModel, {
--     maxRange = 9,
--     maxAngle = 70,
--     cooldown = 0.35,
-- })
--
-- Place this in ServerScriptService. Never trust a client-supplied position,
-- damage, hit list, or cooldown.

local Players = game:GetService("Players")
local HitValidator = {}

local DEFAULTS = {
    maxRange = 9,
    maxVertical = 4,
    maxAngle = 70,
    cooldown = 0.35,
    requireLineOfSight = true,
    respectCanCollide = true,
}

local cooldowns = setmetatable({}, { __mode = "k" })

local function finiteNumber(value, fallback)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        return fallback
    end
    return value
end

local function merge(config)
    local merged = {}
    for key, value in pairs(DEFAULTS) do
        merged[key] = value
    end
    if config then
        assert(type(config) == "table", "HitValidator config must be a table")
        for key, value in pairs(config) do
            merged[key] = value
        end
    end
    -- Invalid numeric config must never silently disable a guard (NaN
    -- comparisons are false, which would bypass range/angle/cooldown checks).
    merged.maxRange = math.max(0, finiteNumber(merged.maxRange, DEFAULTS.maxRange))
    merged.maxVertical = math.max(0, finiteNumber(merged.maxVertical, DEFAULTS.maxVertical))
    merged.maxAngle = math.clamp(finiteNumber(merged.maxAngle, DEFAULTS.maxAngle), 0, 180)
    merged.cooldown = math.max(0, finiteNumber(merged.cooldown, DEFAULTS.cooldown))
    if type(merged.requireLineOfSight) ~= "boolean" then
        merged.requireLineOfSight = DEFAULTS.requireLineOfSight
    end
    if type(merged.respectCanCollide) ~= "boolean" then
        merged.respectCanCollide = DEFAULTS.respectCanCollide
    end
    return merged
end

local function rootOf(character)
    if not character then
        return nil
    end
    local root = character:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then
        return root
    end
    local primary = character.PrimaryPart
    if primary and primary:IsA("BasePart") and character:FindFirstChildOfClass("Humanoid") then
        return primary
    end
    return nil
end

local function characterOf(target)
    if target == nil or typeof(target) ~= "Instance" then
        return nil
    end
    if target:IsA("Player") then
        return target.Character
    end
    if target:IsA("Model") then
        return target
    end
    if target:IsA("BasePart") then
        return target:FindFirstAncestorOfClass("Model")
    end
    return nil
end

local function humanoidOf(character)
    if not character then
        return nil
    end
    return character:FindFirstChildOfClass("Humanoid")
end

local function flat(vector)
    return Vector3.new(vector.X, 0, vector.Z)
end

function HitValidator.validate(attacker, target, config)
    assert(typeof(attacker) == "Instance" and attacker:IsA("Player"), "attacker must be a Player")

    local settings = merge(config)
    local attackerCharacter = attacker.Character
    if not attackerCharacter or attackerCharacter.Parent == nil then
        return false, "no_character"
    end

    local attackerHumanoid = humanoidOf(attackerCharacter)
    if not attackerHumanoid or attackerHumanoid.Health <= 0 then
        return false, "attacker_dead"
    end

    local targetCharacter = characterOf(target)
    if not targetCharacter or targetCharacter.Parent == nil then
        return false, "no_target"
    end
    if targetCharacter == attackerCharacter then
        return false, "self"
    end

    local targetHumanoid = humanoidOf(targetCharacter)
    if not targetHumanoid or targetHumanoid.Health <= 0 then
        return false, "target_dead"
    end

    local attackerRoot = rootOf(attackerCharacter)
    local targetRoot = rootOf(targetCharacter)
    if not attackerRoot or not targetRoot then
        return false, "no_root"
    end

    local now = workspace:GetServerTimeNow()
    local last = cooldowns[attacker]
    if last ~= nil and now - last < settings.cooldown then
        return false, "cooldown"
    end

    local delta = targetRoot.Position - attackerRoot.Position
    if
        finiteNumber(delta.X, nil) == nil
        or finiteNumber(delta.Y, nil) == nil
        or finiteNumber(delta.Z, nil) == nil
    then
        -- A NaN/infinite position must fail closed; every comparison below
        -- (and math.acos/clamp) is false or meaningless for a NaN delta.
        return false, "range"
    end
    if delta.Magnitude > settings.maxRange then
        return false, "range"
    end
    if math.abs(delta.Y) > settings.maxVertical then
        return false, "vertical"
    end

    local facing = flat(attackerRoot.CFrame.LookVector)
    local toTarget = flat(delta)
    if toTarget.Magnitude > 0.01 then
        if facing.Magnitude <= 0.01
            or finiteNumber(facing.X, nil) == nil
            or finiteNumber(facing.Y, nil) == nil
            or finiteNumber(facing.Z, nil) == nil
            or finiteNumber(facing.Magnitude, nil) == nil then
            -- Degenerate or non-finite horizontal facing (root tilted straight
            -- up/down or corrupted) must fail closed, not skip the angle check
            -- and allow a hit behind.
            return false, "angle"
        end
        local angle = math.deg(math.acos(math.clamp(facing.Unit:Dot(toTarget.Unit), -1, 1)))
        if finiteNumber(angle, nil) == nil or angle > settings.maxAngle then
            return false, "angle"
        end
    end

    if settings.requireLineOfSight then
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { attackerCharacter, targetCharacter }
        params.IgnoreWater = true
        params.RespectCanCollide = settings.respectCanCollide

        local result = workspace:Raycast(attackerRoot.Position, delta, params)
        if result ~= nil then
            return false, "line_of_sight"
        end
    end

    cooldowns[attacker] = now
    return true, "ok"
end

function HitValidator.clear(attacker)
    cooldowns[attacker] = nil
end

function HitValidator.getRemaining(attacker, config)
    local settings = merge(config)
    local last = cooldowns[attacker]
    if last == nil then
        return 0
    end
    return math.max(0, settings.cooldown - (workspace:GetServerTimeNow() - last))
end

Players.PlayerRemoving:Connect(function(player)
    HitValidator.clear(player)
end)

return HitValidator
