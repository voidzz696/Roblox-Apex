--!nocheck
-- SpriteAnimator.luau
-- Frame-accurate sprite-sheet playback for an ImageLabel.
--
-- local anim = SpriteAnimator.new(label, {
--     frameSize = Vector2.new(48, 48),
--     columns = 8,
--     frames = 8,
--     fps = 12,
--     loop = true,
-- })
-- anim:play()
-- anim.changed:Connect(function(event, frame)
--     if event == "Finished" then ... end
-- end)
--
-- Rules:
--   * ImageRectOffset is in source-image pixels, not screen pixels.
--   * Update on Heartbeat; GUI is composed after Heartbeat in the same frame.
--   * Use one accumulator loop so a dropped frame does not slow the clip.
--   * Do not smooth pixel art; set ResampleMode = Pixelated in the editor.
--   * With loop = false, a ping-pong clip finishes after one forward-and-back
--     pass; the last visible frame is frame 1. A forward clip finishes on the
--     frame after the last one has been held for its full duration.

local RunService = game:GetService("RunService")

local SpriteAnimator = {}
SpriteAnimator.__index = SpriteAnimator

local DEFAULTS = {
    fps = 12,
    loop = true,
    pingPong = false,
    playing = true,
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

function SpriteAnimator.new(imageLabel, options)
    assert(
        typeof(imageLabel) == "Instance" and imageLabel:IsA("ImageLabel"),
        "SpriteAnimator.new needs an ImageLabel"
    )
    assert(options == nil or type(options) == "table", "SpriteAnimator options must be a table")
    local frameSize = options and options.frameSize
    assert(
        typeof(frameSize) == "Vector2"
            and finiteNumber(frameSize.X, nil) ~= nil
            and finiteNumber(frameSize.Y, nil) ~= nil
            and frameSize.X > 0
            and frameSize.Y > 0,
        "SpriteAnimator.new needs options.frameSize"
    )
    local columns = math.max(1, math.floor(finiteNumber(options and options.columns, 1)))
    local frames = math.max(1, math.floor(finiteNumber(options and options.frames, columns)))
    local rows = math.ceil(frames / columns)

    local self = setmetatable({}, SpriteAnimator)
    self.label = imageLabel
    self.frameSize = frameSize
    self.columns = columns
    self.rows = rows
    self.frames = frames
    self.fps = math.clamp(finiteNumber(setting(options, "fps"), DEFAULTS.fps), 1, 120)
    self.loop = setting(options, "loop") and true or false
    self.pingPong = setting(options, "pingPong") and true or false
    self.playing = setting(options, "playing") and true or false
    self.frame = 1
    self.direction = 1
    self.elapsed = 0
    self.destroyed = false
    self.changed = Instance.new("BindableEvent")
    self.changed.Name = "Changed"

    imageLabel.ImageRectSize = frameSize
    self:_apply()

    self.connection = RunService.Heartbeat:Connect(function(deltaTime)
        self:_update(deltaTime)
    end)
    return self
end

function SpriteAnimator:_apply()
    if self.label == nil then
        return
    end
    local index = self.frame - 1
    local column = index % self.columns
    local row = math.floor(index / self.columns)
    self.label.ImageRectOffset = Vector2.new(
        column * self.frameSize.X,
        row * self.frameSize.Y
    )
end

function SpriteAnimator:_advance()
    if self.destroyed or self.changed == nil then
        return
    end
    if self.frames <= 1 then
        -- A one-frame sheet has nothing to step to. Hold it; finish once if
        -- it is a one-shot instead of firing Frame for the same frame forever.
        if not self.loop then
            self.playing = false
            self.changed:Fire("Finished", self.frame)
        end
        return
    end

    local nextFrame = self.frame + self.direction

    if self.pingPong then
        if nextFrame > self.frames then
            self.direction = -1
            nextFrame = math.max(1, self.frames - 1)
        elseif nextFrame < 1 then
            if not self.loop then
                -- One forward-and-back pass is a complete ping-pong clip.
                self.playing = false
                self.changed:Fire("Finished", self.frame)
                return
            end
            self.direction = 1
            nextFrame = math.min(self.frames, 2)
        end
    elseif nextFrame > self.frames then
        if self.loop then
            nextFrame = 1
        else
            self.playing = false
            self.changed:Fire("Finished", self.frame)
            return
        end
    end

    self.frame = nextFrame
    self:_apply()
    self.changed:Fire("Frame", self.frame)
end

function SpriteAnimator:_update(deltaTime)
    if self.destroyed or not self.playing then
        return
    end
    if self.label == nil or self.label.Parent == nil or self.changed == nil then
        self.playing = false
        return
    end
    local step = 1 / self.fps
    self.elapsed += deltaTime
    local guard = 0
    while self.elapsed >= step and guard < 240 do
        self.elapsed -= step
        guard += 1
        self:_advance()
        if not self.playing then
            self.elapsed = 0
            break
        end
    end
    if guard >= 240 then
        self.elapsed = 0
    end
end

function SpriteAnimator:play(reset)
    if self.destroyed then
        return self
    end
    if reset then
        self.elapsed = 0
        self.direction = 1
        self:setFrame(1)
    end
    self.playing = true
    return self
end

function SpriteAnimator:pause()
    if self.destroyed then
        return self
    end
    self.playing = false
    return self
end

function SpriteAnimator:stop()
    if self.destroyed then
        return self
    end
    self.playing = false
    self.elapsed = 0
    self.direction = 1
    self:setFrame(1)
    return self
end

function SpriteAnimator:setFPS(fps)
    if self.destroyed then
        return self
    end
    local value = finiteNumber(fps, nil)
    if value ~= nil then
        self.fps = math.clamp(value, 1, 120)
    end
    return self
end

function SpriteAnimator:setFrame(frame)
    if self.destroyed then
        return self
    end
    local value = finiteNumber(frame, nil)
    if value == nil then
        return self
    end
    local clamped = math.clamp(math.floor(value), 1, self.frames)
    if clamped == self.frame then
        return self
    end
    self.frame = clamped
    self:_apply()
    self.changed:Fire("Frame", self.frame)
    return self
end

function SpriteAnimator:getFrame()
    return self.frame
end

function SpriteAnimator:isPlaying()
    return self.playing
end

function SpriteAnimator:destroy()
    self.destroyed = true
    self.playing = false
    if self.connection ~= nil then
        self.connection:Disconnect()
        self.connection = nil
    end
    if self.changed ~= nil then
        self.changed:Destroy()
        self.changed = nil
    end
    self.label = nil
end

return SpriteAnimator
