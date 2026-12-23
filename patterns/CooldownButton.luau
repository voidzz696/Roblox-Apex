--!nocheck
-- CooldownButton.luau
-- Vertical-wipe cooldown overlay with a seconds label for a GuiButton.
-- One Heartbeat loop, wipe at 30 Hz, text only when the string changes.
-- No radial mask required.
--
-- local cooldown = CooldownButton.new(abilityButton, { duration = 6 })
-- cooldown:start()
-- abilityButton.Activated:Connect(function()
--     if cooldown:isReady() then ... end
-- end)
-- cooldown.finished:Connect(function() ... end)
--
-- Rules:
--   * A wipe shows progress; a number shows the decision. Keep both.
--   * Wipe at 30 Hz; only assign the text string when it changes.
--   * A radial sweep needs a real radial mask; this module uses an honest wipe.
--   * Button hover/pressed/focus states are separate; pair with UIButton.luau.

local RunService = game:GetService("RunService")

local CooldownButton = {}
CooldownButton.__index = CooldownButton

local DEFAULTS = {
    duration = 5,
    updateRate = 30,
    textSize = 20,
    overlayColor = Color3.fromRGB(8, 10, 16),
    overlayTransparency = 0.45,
    textColor = Color3.fromRGB(242, 242, 242),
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

local function colorSetting(options, key)
    local value = options and options[key]
    if typeof(value) ~= "Color3" then
        return DEFAULTS[key]
    end
    return value
end

function CooldownButton.new(button, options)
    assert(
        typeof(button) == "Instance" and button:IsA("GuiButton"),
        "CooldownButton.new needs a GuiButton"
    )
    assert(options == nil or type(options) == "table", "CooldownButton options must be a table")

    local self = setmetatable({}, CooldownButton)
    self.button = button
    self.options = options or {}
    self.duration = math.max(0.1, finiteNumber(setting(self.options, "duration"), DEFAULTS.duration))
    self.remaining = 0
    self.ready = true
    self.accumulator = 0
    self.lastText = nil
    self.destroyed = false
    self.finished = Instance.new("BindableEvent")
    self.finished.Name = "Finished"

    local overlay = Instance.new("Frame")
    overlay.Name = "CooldownOverlay"
    overlay.AnchorPoint = Vector2.new(0, 1)
    overlay.Position = UDim2.fromScale(0, 1)
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.BackgroundColor3 = colorSetting(self.options, "overlayColor")
    overlay.BackgroundTransparency = math.clamp(
        finiteNumber(setting(self.options, "overlayTransparency"), DEFAULTS.overlayTransparency),
        0,
        1
    )
    overlay.BorderSizePixel = 0
    overlay.ZIndex = 2
    overlay.Visible = false
    overlay.Parent = button
    self.overlay = overlay

    local label = Instance.new("TextLabel")
    label.Name = "CooldownText"
    label.AnchorPoint = Vector2.new(0, 0)
    label.Position = UDim2.fromScale(0, 0)
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.Text = ""
    label.TextColor3 = colorSetting(self.options, "textColor")
    label.TextSize = math.clamp(
        math.floor(finiteNumber(setting(self.options, "textSize"), DEFAULTS.textSize)),
        8,
        96
    )
    label.TextScaled = false
    label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    label.TextStrokeTransparency = 0.3
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.ZIndex = 3
    label.Visible = false
    label.Parent = button
    self.label = label

    self.connection = RunService.Heartbeat:Connect(function(deltaTime)
        self:_update(deltaTime)
    end)
    return self
end

function CooldownButton:_render()
    if self.destroyed or self.overlay == nil or self.label == nil then
        return
    end
    if self.remaining <= 0 then
        self.overlay.Visible = false
        self.label.Visible = false
        self.label.Text = ""
        self.lastText = nil
        return
    end
    local fraction = math.clamp(self.remaining / self.duration, 0, 1)
    self.overlay.Visible = true
    self.overlay.Size = UDim2.fromScale(1, fraction)
    self.label.Visible = true

    local text
    if self.remaining >= 1 then
        text = tostring(math.ceil(self.remaining))
    else
        text = string.format("%.1f", self.remaining)
    end
    if text ~= self.lastText then
        self.lastText = text
        self.label.Text = text
    end
end

function CooldownButton:_update(deltaTime)
    if self.destroyed or self.ready then
        return
    end
    -- Keep counting even if the button is temporarily unparented; only the
    -- visuals depend on the button being in the tree. The cooldown still
    -- finishes and fires `finished` on time.
    local rate = finiteNumber(setting(self.options, "updateRate"), DEFAULTS.updateRate)
    local interval = 1 / math.clamp(rate, 1, 60)
    self.accumulator += deltaTime
    if self.accumulator < interval then
        return
    end
    local step = self.accumulator
    self.accumulator = 0
    self.remaining = math.max(0, self.remaining - step)
    self:_render()
    if self.remaining <= 0 then
        self.ready = true
        self.finished:Fire()
    end
end

function CooldownButton:start(duration)
    if self.destroyed then
        return self
    end
    local total = duration
    if total == nil then
        total = self.duration
    end
    self.duration = math.max(0.1, finiteNumber(total, self.duration))
    self.remaining = self.duration
    self.ready = false
    self.accumulator = 0
    self:_render()
    return self
end

function CooldownButton:cancel()
    if self.destroyed then
        return self
    end
    self.remaining = 0
    self.ready = true
    self.accumulator = 0
    self.overlay.Visible = false
    self.label.Visible = false
    self.label.Text = ""
    self.lastText = nil
    return self
end

function CooldownButton:isReady()
    return self.ready
end

function CooldownButton:getRemaining()
    return self.remaining
end

function CooldownButton:setDuration(duration)
    if self.destroyed then
        return self
    end
    self.duration = math.max(0.1, finiteNumber(duration, self.duration))
    if not self.ready then
        self.remaining = math.min(self.remaining, self.duration)
        self:_render()
    end
    return self
end

function CooldownButton:destroy()
    self.destroyed = true
    self.ready = true
    self.remaining = 0
    self.accumulator = 0
    self.lastText = nil
    if self.connection ~= nil then
        self.connection:Disconnect()
        self.connection = nil
    end
    if self.finished ~= nil then
        self.finished:Destroy()
        self.finished = nil
    end
    if self.overlay ~= nil then
        self.overlay:Destroy()
        self.overlay = nil
    end
    if self.label ~= nil then
        self.label:Destroy()
        self.label = nil
    end
    self.button = nil
end

return CooldownButton
