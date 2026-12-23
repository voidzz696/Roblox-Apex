--!nocheck
-- UIButton.luau
-- Accessible button component with every visual state in one place.
--
-- local button = UIButton.new(parent, {
--     text = "Continue",
--     size = UDim2.fromOffset(180, 44),
--     position = UDim2.fromScale(0.5, 0.5),
--     anchorPoint = Vector2.new(0.5, 0.5),
--     onActivated = function() print("continue") end,
-- })
-- button:setEnabled(false)
--
-- Rules:
--   * Tap target is at least 44 px; 48 px is better.
--   * `Activated` fires for mouse, touch, and gamepad.
--   * Focus is visible, and disabled controls are not selectable.
--   * Never encode the only state difference in color.

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UIButton = {}
UIButton.__index = UIButton

local TOKENS = {
    bg = Color3.fromHex("#151C2C"),
    bgHover = Color3.fromHex("#1F2A40"),
    bgPressed = Color3.fromHex("#0B0F1A"),
    bgDisabled = Color3.fromHex("#111620"),
    text = Color3.fromHex("#F2F4F7"),
    textDisabled = Color3.fromHex("#5F6B7C"),
    accent = Color3.fromHex("#66F2D5"),
    stroke = Color3.fromHex("#2A3650"),
}

function UIButton.new(parent, options)
    assert(typeof(parent) == "Instance", "UIButton.new needs a parent Instance")
    assert(options == nil or type(options) == "table", "UIButton options must be a table")
    local settings = options or {}
    if settings.onActivated ~= nil then
        assert(type(settings.onActivated) == "function", "UIButton onActivated must be a function")
    end

    local button = Instance.new("TextButton")
    button.Name = settings.name or "ApexButton"
    button.AutoButtonColor = false
    button.BackgroundColor3 = TOKENS.bg
    button.BackgroundTransparency = 0
    button.BorderSizePixel = 0
    button.Size = settings.size or UDim2.fromOffset(180, 44)
    button.Position = settings.position or UDim2.fromOffset(0, 0)
    button.AnchorPoint = settings.anchorPoint or Vector2.new(0, 0)
    button.Text = settings.text or "Button"
    button.TextColor3 = TOKENS.text
    local textSize = settings.textSize
    if type(textSize) ~= "number" or textSize ~= textSize or textSize == math.huge or textSize == -math.huge then
        textSize = 16
    end
    button.TextSize = math.clamp(math.floor(textSize), 8, 96)
    button.Font = Enum.Font.GothamMedium
    button.TextWrapped = false
    button.TextTruncate = Enum.TextTruncate.AtEnd
    button.TextXAlignment = Enum.TextXAlignment.Center
    button.Selectable = true
    button.Active = true
    button.Parent = parent

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = button

    local stroke = Instance.new("UIStroke")
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Color = TOKENS.stroke
    stroke.Thickness = 1
    stroke.Transparency = 0.15
    stroke.Parent = button

    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, 14)
    padding.PaddingRight = UDim.new(0, 14)
    padding.PaddingTop = UDim.new(0, 8)
    padding.PaddingBottom = UDim.new(0, 8)
    padding.Parent = button

    local scale = Instance.new("UIScale")
    scale.Scale = 1
    scale.Parent = button

    local self = setmetatable({}, UIButton)
    self.button = button
    self.corner = corner
    self.stroke = stroke
    self.scale = scale
    self.scaleTween = nil
    self.onActivated = settings.onActivated
    self.enabled = true
    self.hovered = false
    self.pressed = false
    self.focused = false

    local function render()
        local targetColor = TOKENS.bg
        local targetScale = 1

        if not self.enabled then
            targetColor = TOKENS.bgDisabled
            button.TextColor3 = TOKENS.textDisabled
            stroke.Color = TOKENS.stroke
            stroke.Thickness = 1
            stroke.Transparency = 0.55
        else
            button.TextColor3 = TOKENS.text
            if self.pressed then
                targetColor = TOKENS.bgPressed
                targetScale = 0.97
            elseif self.hovered then
                targetColor = TOKENS.bgHover
            end
            if self.focused then
                stroke.Color = TOKENS.accent
                stroke.Transparency = 0
                stroke.Thickness = 2
            else
                stroke.Color = TOKENS.stroke
                stroke.Transparency = 0.15
                stroke.Thickness = 1
            end
        end

        button.BackgroundColor3 = targetColor
        if self.scaleTween then
            self.scaleTween:Cancel()
        end
        self.scaleTween = TweenService:Create(
            scale,
            TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { Scale = targetScale }
        )
        self.scaleTween:Play()
    end

    self.render = render

    button.MouseEnter:Connect(function()
        if not self.enabled then
            return
        end
        self.hovered = true
        render()
    end)
    button.MouseLeave:Connect(function()
        self.hovered = false
        self.pressed = false
        render()
    end)
    button.InputBegan:Connect(function(input)
        if not self.enabled then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            self.pressed = true
            render()
        end
    end)
    button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            self.pressed = false
            render()
        end
    end)
    button.SelectionGained:Connect(function()
        if not self.enabled then
            return
        end
        self.focused = true
        render()
    end)
    button.SelectionLost:Connect(function()
        self.focused = false
        render()
    end)
    button.Activated:Connect(function()
        self.pressed = false
        render()
        if self.enabled and self.onActivated then
            self.onActivated()
        end
    end)

    -- Touch releases outside the button do not always deliver GuiObject.InputEnded.
    -- One global release listener prevents a pressed visual from sticking.
    self.inputEndedConnection = UserInputService.InputEnded:Connect(function(input)
        if not self.pressed then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            self.pressed = false
            render()
        end
    end)

    render()
    return self
end

function UIButton:setText(text)
    if self.button ~= nil then
        self.button.Text = tostring(text)
    end
    return self
end

function UIButton:setEnabled(enabled)
    self.enabled = enabled == true
    if self.button == nil then
        return
    end
    self.button.Active = self.enabled
    self.button.Selectable = self.enabled
    if not self.enabled then
        self.hovered = false
        self.pressed = false
        self.focused = false
    end
    self.render()
end

function UIButton:isEnabled()
    return self.enabled
end

function UIButton:destroy()
    self.enabled = false
    self.hovered = false
    self.pressed = false
    self.focused = false
    if self.inputEndedConnection ~= nil then
        self.inputEndedConnection:Disconnect()
        self.inputEndedConnection = nil
    end
    if self.scaleTween ~= nil then
        self.scaleTween:Cancel()
        self.scaleTween = nil
    end
    if self.button ~= nil then
        self.button:Destroy()
        self.button = nil
    end
end

return UIButton
