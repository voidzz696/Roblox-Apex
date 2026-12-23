--!nocheck
-- CameraShake.luau
-- Trauma-based camera shake for client presentation.
--
-- Trauma is added in 0..1 amounts and decays over time. Shake strength is
-- trauma squared, so small hits stay subtle and big hits stay rare. Bind runs
-- after the camera update, so it does not fight the default camera scripts.
--
-- local shake = CameraShake.new(workspace.CurrentCamera)
-- shake:add(0.35) -- normal hit
-- shake:add(0.8)  -- boss slam
--
-- The offset is applied relative to the camera's base CFrame and removed on the
-- next update, so a static or scripted camera does not drift. Call
-- `shake:setCamera(workspace.CurrentCamera)` after a respawn if the camera
-- instance is replaced.
--
-- Do not add shake to every action. Do not shake the UI. Do not use shake to
-- hide a missing impact frame.

local RunService = game:GetService("RunService")

local EPSILON = 1e-3

-- True when two CFrames are the same within a tiny tolerance.
local function sameFrame(a, b)
    if (a.Position - b.Position).Magnitude > EPSILON then
        return false
    end
    return (a.LookVector - b.LookVector).Magnitude <= EPSILON
        and (a.UpVector - b.UpVector).Magnitude <= EPSILON
end

local CameraShake = {}
CameraShake.__index = CameraShake

local DEFAULTS = {
    decay = 1.7,
    maxOffset = 0.85,
    maxRoll = 1.1,
    frequency = 22,
    seed = 13.7,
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

function CameraShake.new(camera, options)
    assert(typeof(camera) == "Instance" and camera:IsA("Camera"), "CameraShake.new needs a Camera")
    assert(options == nil or type(options) == "table", "CameraShake options must be a table")
    local self = setmetatable({}, CameraShake)
    self.camera = camera
    self.options = options or {}
    self.trauma = 0
    self.time = 0
    self.enabled = true
    self.base = nil
    self.applied = nil

    self.bindingName = "ApexCameraShake_" .. tostring(math.random(100000, 999999))
    self.bound = true
    RunService:BindToRenderStep(
        self.bindingName,
        Enum.RenderPriority.Camera.Value + 1,
        function(deltaTime)
            self:_update(deltaTime)
        end
    )
    return self
end

function CameraShake:_update(deltaTime)
    local camera = self.camera
    if camera == nil or camera.Parent == nil then
        return
    end

    local current = camera.CFrame
    local base = current
    local untouched = false
    if self.base ~= nil and self.applied ~= nil then
        if sameFrame(current, self.base * self.applied) then
            base = self.base
            untouched = true
        end
    end

    if not self.enabled or self.trauma <= 0 then
        -- Remove the last offset, but only if no other script moved the camera.
        if self.applied ~= nil and untouched then
            camera.CFrame = base
        end
        self.base = nil
        self.applied = nil
        return
    end

    self.time += deltaTime
    self.trauma = math.max(0, self.trauma - math.max(0, setting(self.options, "decay")) * deltaTime)
    local strength = self.trauma * self.trauma

    local offsetCFrame = CFrame.identity
    if strength > 0 then
        local frequency = math.max(0, setting(self.options, "frequency"))
        local t = self.time * frequency
        local seed = setting(self.options, "seed")
        local x = math.noise(t, seed)
        local y = math.noise(t, seed + 11.3)
        local roll = math.noise(t, seed + 27.1)

        local offset = Vector3.new(x, y, 0) * math.max(0, setting(self.options, "maxOffset")) * strength
        local angle = math.rad(roll * math.max(0, setting(self.options, "maxRoll")) * strength)
        offsetCFrame = CFrame.new(offset) * CFrame.Angles(0, 0, angle)
    end

    self.base = base
    self.applied = offsetCFrame
    camera.CFrame = base * offsetCFrame
end

function CameraShake:add(amount)
    if not self.enabled then
        return
    end
    if type(amount) ~= "number" or amount ~= amount then
        return
    end
    self.trauma = math.clamp(self.trauma + math.max(0, amount), 0, 1)
end

function CameraShake:set(amount)
    if not self.enabled then
        return
    end
    if type(amount) ~= "number" or amount ~= amount then
        return
    end
    self.trauma = math.clamp(amount, 0, 1)
end

function CameraShake:stop()
    self.trauma = 0
end

function CameraShake:setEnabled(enabled)
    self.enabled = enabled == true
    if not self.enabled then
        self.trauma = 0
    end
end

function CameraShake:isEnabled()
    return self.enabled
end

function CameraShake:setCamera(camera)
    assert(typeof(camera) == "Instance" and camera:IsA("Camera"), "CameraShake:setCamera needs a Camera")
    -- Restore the old camera if our offset is still the only thing on it.
    -- Respawning usually destroys the old camera, but switching between live
    -- cameras must not leave a frozen shake offset behind.
    local previous = self.camera
    if previous ~= nil and previous.Parent ~= nil
        and self.base ~= nil and self.applied ~= nil then
        if sameFrame(previous.CFrame, self.base * self.applied) then
            previous.CFrame = self.base
        end
    end
    self.camera = camera
    self.base = nil
    self.applied = nil
end

function CameraShake:destroy()
    self.enabled = false
    if self.bound then
        RunService:UnbindFromRenderStep(self.bindingName)
        self.bound = false
    end

    local camera = self.camera
    if camera ~= nil and camera.Parent ~= nil and self.base ~= nil and self.applied ~= nil then
        if sameFrame(camera.CFrame, self.base * self.applied) then
            camera.CFrame = self.base
        end
    end

    self.base = nil
    self.applied = nil
    self.trauma = 0
    self.camera = nil
end

return CameraShake
