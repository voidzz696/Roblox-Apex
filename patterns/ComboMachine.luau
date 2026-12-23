--!nocheck
-- ComboMachine.luau
-- Deterministic combo state machine with input buffering.
--
-- Use on the server for authority, or on the client for presentation. Pass a
-- monotonic clock in seconds; do not mix client and server clocks.
--
-- local machine = ComboMachine.new({
--     { name = "light1", windup = 0.13, active = 0.10, recovery = 0.30, cancelAt = 0.36, next = "light2" },
--     { name = "light2", windup = 0.10, active = 0.08, recovery = 0.38, cancelAt = 0.40, next = "light3" },
--     { name = "light3", windup = 0.18, active = 0.12, recovery = 0.55, cancelAt = 0.58 },
-- }, {
--     onPhase = function(step, phase, now)
--         print(step and step.name or "none", phase, now)
--     end,
-- })
--
-- machine:press(workspace:GetServerTimeNow())
-- RunService.Heartbeat:Connect(function()
--     machine:update(workspace:GetServerTimeNow())
-- end)
--
-- Rules:
--   * Presses buffer during a step; they only advance inside the cancel window.
--   * Contact is the start of the active phase, not the end of the wind-up.
--   * A long frame that crosses phase boundaries emits every crossed phase in
--     order (windup -> active -> recovery); contact is never skipped.
--   * The machine never advances more than one step per update.

local ComboMachine = {}
ComboMachine.__index = ComboMachine

local function finiteNumber(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function validateStep(step, index)
    assert(type(step) == "table", string.format("step %d must be a table", index))
    assert(type(step.name) == "string" and #step.name > 0, string.format("step %d needs a name", index))

    for _, key in ipairs({ "windup", "active", "recovery" }) do
        local value = step[key]
        assert(finiteNumber(value) and value >= 0, string.format("step %s.%s must be a finite number >= 0", step.name, key))
    end

    local total = step.windup + step.active + step.recovery
    assert(total > 0, string.format("step %s must have a duration", step.name))

    if step.cancelAt == nil then
        step.cancelAt = step.windup + step.active
    end
    assert(finiteNumber(step.cancelAt) and step.cancelAt >= 0 and step.cancelAt <= total,
        string.format("step %s.cancelAt must be inside the step", step.name))
end

function ComboMachine.new(steps, options)
    assert(type(steps) == "table" and #steps > 0, "ComboMachine.new needs at least one step")

    local byName = {}
    for index, step in ipairs(steps) do
        validateStep(step, index)
        assert(byName[step.name] == nil, "duplicate combo step name: " .. step.name)
        byName[step.name] = index
    end

    for index, step in ipairs(steps) do
        local following = steps[index + 1]
        if step.next == nil and following ~= nil then
            step.next = following.name
        end
        if step.next ~= nil then
            assert(byName[step.next] ~= nil, string.format("step %s points at unknown next step %s", step.name, step.next))
        end
    end

    local self = setmetatable({}, ComboMachine)
    self.steps = steps
    self.byName = byName
    self.options = options or {}
    self.index = nil
    self.phase = "idle"
    self.startedAt = 0
    self.buffered = false
    self.revision = 0
    return self
end

function ComboMachine:_emit(step, phase, now)
    local callback = self.options.onPhase
    if type(callback) == "function" then
        callback(step, phase, now)
    end
end

function ComboMachine:_enter(index, now)
    local step = self.steps[index]
    assert(step ~= nil, "invalid combo step index: " .. tostring(index))
    self.index = index
    self.startedAt = now
    self.buffered = false
    self.phase = "windup"
    self.revision += 1
    self:_emit(step, "windup", now)
end

function ComboMachine:_end(now)
    local step = self:getStep()
    self.index = nil
    self.phase = "idle"
    self.buffered = false
    self.revision += 1
    self:_emit(step, "idle", now)
end

function ComboMachine:press(now)
    assert(finiteNumber(now), "ComboMachine:press needs a finite time")

    if self.index == nil then
        self:_enter(1, now)
        return true
    end

    -- Buffer any press while a step is still owned by the machine. A press that
    -- lands just after the step's total time but before the next update still
    -- counts: update() either advances into `next` or ends the combo. Never
    -- advance here, so the one-step-per-update rule holds.
    self.buffered = true
    return true
end

function ComboMachine:update(now)
    assert(finiteNumber(now), "ComboMachine:update needs a finite time")
    if self.index == nil then
        return
    end

    local step = self.steps[self.index]
    local stepIndex = self.index
    local revision = self.revision
    local elapsed = now - self.startedAt
    local activeEnd = step.windup + step.active
    local total = activeEnd + step.recovery

    -- Emit every phase boundary this frame crossed, in order. Reading only the
    -- current phase would drop contact entirely when one long frame jumps from
    -- wind-up past the active window into recovery or finished.
    if self.phase == "windup" and elapsed >= step.windup then
        self.phase = "active"
        self:_emit(step, "active", now)
        -- A callback may cancel, reset, or start another step; stop this update
        -- rather than acting on stale combo state.
        if self.revision ~= revision or self.index ~= stepIndex then
            return
        end
    end

    if self.phase == "active" and elapsed >= activeEnd then
        self.phase = "recovery"
        self:_emit(step, "recovery", now)
        if self.revision ~= revision or self.index ~= stepIndex then
            return
        end
    end

    if self.phase == "recovery" and self.buffered and elapsed >= step.cancelAt and step.next ~= nil then
        local nextIndex = self.byName[step.next]
        if nextIndex ~= nil then
            self:_enter(nextIndex, now)
            return
        end
    end

    if elapsed >= total then
        local nextIndex = step.next and self.byName[step.next] or nil
        if self.buffered and nextIndex ~= nil then
            self:_enter(nextIndex, now)
        else
            self:_end(now)
        end
    end
end

function ComboMachine:cancel(now)
    assert(finiteNumber(now), "ComboMachine:cancel needs a finite time")
    if self.index ~= nil then
        self:_end(now)
    end
end

function ComboMachine:getStep()
    if self.index == nil then
        return nil
    end
    return self.steps[self.index]
end

function ComboMachine:getStepName()
    local step = self:getStep()
    return step and step.name or nil
end

function ComboMachine:getPhase()
    return self.phase
end

function ComboMachine:isActive()
    return self.phase == "active"
end

function ComboMachine:isRecovering()
    return self.phase == "recovery"
end

function ComboMachine:isBusy()
    return self.index ~= nil
end

function ComboMachine:getElapsed(now)
    assert(finiteNumber(now), "ComboMachine:getElapsed needs a finite time")
    if self.index == nil then
        return 0
    end
    return math.max(0, now - self.startedAt)
end

function ComboMachine:reset()
    self.revision += 1
    self.index = nil
    self.phase = "idle"
    self.buffered = false
    self.startedAt = 0
end

return ComboMachine
