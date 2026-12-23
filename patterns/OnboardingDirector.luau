--!nocheck
-- OnboardingDirector.luau
-- Deterministic onboarding/tutorial step state machine with strict
-- snapshot/restore. Pure Luau: no services, no Instance.new, no waits.
--
-- local director = OnboardingDirector.new({
--     { id = "move", event = "player.reached_zone", target = 1, hintKey = "onboarding.move" },
--     { id = "gather", event = "item.gained.cinder", target = 3, hintKey = "onboarding.gather" },
--     { id = "light", event = "quest.brazier_lit", target = 1, hintKey = "onboarding.light" },
-- }, { allowSkip = true })
--
-- director:start()
-- local result = director:record("item.gained.cinder", 1)
-- local state = director:snapshot()
--
-- Rules:
--   * Server service owns telemetry, remotes, profiles, and rewards. This
--     module only owns the ordered step state and its snapshot.
--   * Only the current step's event advances progress. Events are recorded from
--     authoritative gameplay, never from a client "tutorialDone" remote.
--   * One record() call advances at most one step. Extra amount is capped at the
--     current target; it never leaks progress into the next step.
--   * start() rejects skipped/completed runs; reset() starts a replay.
--   * restore() validates the whole snapshot before swapping any state.
--   * Progress waits for a persisted acknowledgment in the caller before the
--     next step's reward or unlock is granted.

local SNAPSHOT_VERSION = 1
local MAX_STEPS = 64
local MAX_TARGET = 1000
local MAX_ID_LENGTH = 48
local MAX_EVENT_LENGTH = 64
local MAX_HINT_LENGTH = 96

local OnboardingDirector = {}
OnboardingDirector.__index = OnboardingDirector

local function isFiniteNumber(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isPositiveInteger(value)
    return isFiniteNumber(value) and value >= 1 and value == math.floor(value)
end

local function isNonNegativeInteger(value)
    return isFiniteNumber(value) and value >= 0 and value == math.floor(value)
end

local function nonEmptyString(value, maxLength)
    return type(value) == "string"
        and #value > 0
        and #value <= maxLength
        and value:match("^%s*$") == nil
end

local function validateSteps(steps)
    assert(type(steps) == "table", "OnboardingDirector.new needs an array of steps")
    local count = #steps
    assert(count >= 1 and count <= MAX_STEPS,
        string.format("OnboardingDirector needs 1-%d steps, got %d", MAX_STEPS, count))

    local seenIds = {}
    local normalized = {}
    for index = 1, count do
        local step = steps[index]
        assert(type(step) == "table", string.format("step %d must be a table", index))
        assert(nonEmptyString(step.id, MAX_ID_LENGTH),
            string.format("step %d needs an id (1-%d non-space chars)", index, MAX_ID_LENGTH))
        assert(seenIds[step.id] == nil, "duplicate onboarding step id: " .. step.id)
        seenIds[step.id] = true
        assert(nonEmptyString(step.event, MAX_EVENT_LENGTH),
            string.format("step %s needs an event (1-%d non-space chars)", step.id, MAX_EVENT_LENGTH))

        local target = step.target
        if target == nil then
            target = 1
        end
        assert(isPositiveInteger(target) and target <= MAX_TARGET,
            string.format("step %s target must be an integer in 1-%d", step.id, MAX_TARGET))

        local hintKey = step.hintKey
        if hintKey == nil then
            hintKey = ""
        end
        assert(type(hintKey) == "string" and #hintKey <= MAX_HINT_LENGTH,
            string.format("step %s hintKey must be a string <= %d chars", step.id, MAX_HINT_LENGTH))

        normalized[index] = {
            id = step.id,
            event = step.event,
            target = target,
            hintKey = hintKey,
        }
    end
    return normalized
end

function OnboardingDirector.new(steps, options)
    assert(options == nil or type(options) == "table", "OnboardingDirector.new options must be a table")
    local settings = options or {}
    local allowSkip = settings.allowSkip
    if allowSkip == nil then
        allowSkip = true
    end
    assert(type(allowSkip) == "boolean", "options.allowSkip must be a boolean")

    local self = setmetatable({}, OnboardingDirector)
    self.steps = validateSteps(steps)
    self.stepCount = #self.steps
    self.allowSkip = allowSkip
    self.started = false
    self.skipped = false
    self.completed = false
    self.stepIndex = 1
    self.progress = 0
    return self
end

function OnboardingDirector:_currentStep()
    return self.steps[self.stepIndex]
end

function OnboardingDirector:getStatus()
    if self.completed then
        return "completed"
    end
    if self.skipped then
        return "skipped"
    end
    if self.started then
        return "active"
    end
    return "not_started"
end

function OnboardingDirector:start()
    if self.skipped then
        return { ok = false, reason = "skipped" }
    end
    if self.completed then
        return { ok = false, reason = "completed" }
    end
    if self.started then
        return { ok = true, alreadyStarted = true }
    end
    self.started = true
    return { ok = true, alreadyStarted = false }
end

function OnboardingDirector:record(eventName, amount)
    assert(nonEmptyString(eventName, 4096), "OnboardingDirector:record needs a non-empty event name")
    local increment = amount
    if increment == nil then
        increment = 1
    end
    assert(isPositiveInteger(increment) and increment <= MAX_TARGET,
        string.format("OnboardingDirector:record amount must be an integer in 1-%d", MAX_TARGET))

    if not self.started then
        return { ok = false, reason = "not_started" }
    end
    if self.skipped then
        return { ok = false, reason = "skipped" }
    end
    if self.completed then
        return { ok = false, reason = "already_completed" }
    end

    local step = self:_currentStep()
    if eventName ~= step.event then
        return { ok = false, reason = "not_current", expectedEvent = step.event }
    end

    local nextProgress = math.min(step.target, self.progress + increment)
    if nextProgress < step.target then
        self.progress = nextProgress
        return {
            ok = true,
            advanced = false,
            stepId = step.id,
            progress = self.progress,
            target = step.target,
        }
    end

    local completedStepId = step.id
    if self.stepIndex >= self.stepCount then
        self.progress = step.target
        self.completed = true
        return {
            ok = true,
            advanced = true,
            stepId = completedStepId,
            stepCompleted = true,
            completed = true,
            nextStepId = nil,
        }
    end

    self.stepIndex += 1
    self.progress = 0
    local nextStep = self:_currentStep()
    return {
        ok = true,
        advanced = true,
        stepId = completedStepId,
        stepCompleted = true,
        completed = false,
        nextStepId = nextStep.id,
    }
end

function OnboardingDirector:skip()
    if not self.started then
        return { ok = false, reason = "not_started" }
    end
    if self.completed then
        return { ok = false, reason = "already_completed" }
    end
    if self.skipped then
        return { ok = true, alreadySkipped = true }
    end
    if not self.allowSkip then
        return { ok = false, reason = "skip_disabled" }
    end
    self.skipped = true
    return { ok = true, alreadySkipped = false }
end

function OnboardingDirector:reset()
    self.started = false
    self.skipped = false
    self.completed = false
    self.stepIndex = 1
    self.progress = 0
    return true
end

function OnboardingDirector:getCurrentStep()
    if not self.started or self.skipped or self.completed then
        return nil
    end
    local step = self:_currentStep()
    return {
        id = step.id,
        event = step.event,
        target = step.target,
        hintKey = step.hintKey,
        progress = self.progress,
    }
end

function OnboardingDirector:getHintKey()
    local step = self:getCurrentStep()
    if step == nil or step.hintKey == "" then
        return nil
    end
    return step.hintKey
end

function OnboardingDirector:getState()
    local current = self:getCurrentStep()
    return {
        status = self:getStatus(),
        started = self.started,
        skipped = self.skipped,
        completed = self.completed,
        stepIndex = self.stepIndex,
        stepCount = self.stepCount,
        progress = self.progress,
        currentStepId = current and current.id or nil,
    }
end

function OnboardingDirector:getRemainingCount()
    if self.completed or self.skipped then
        return 0
    end
    if not self.started then
        return self.stepCount
    end
    return self.stepCount - self.stepIndex + 1
end

function OnboardingDirector:snapshot()
    return {
        version = SNAPSHOT_VERSION,
        started = self.started,
        skipped = self.skipped,
        completed = self.completed,
        stepIndex = self.stepIndex,
        progress = self.progress,
    }
end

function OnboardingDirector:restore(snapshot)
    if type(snapshot) ~= "table" then
        return false, { "snapshot must be a table" }
    end

    local issues = {}
    if snapshot.version ~= SNAPSHOT_VERSION then
        issues[#issues + 1] = "unsupported snapshot version"
    end
    if type(snapshot.started) ~= "boolean" then
        issues[#issues + 1] = "started must be a boolean"
    end
    if type(snapshot.skipped) ~= "boolean" then
        issues[#issues + 1] = "skipped must be a boolean"
    end
    if type(snapshot.completed) ~= "boolean" then
        issues[#issues + 1] = "completed must be a boolean"
    end
    if not isPositiveInteger(snapshot.stepIndex) or snapshot.stepIndex > self.stepCount then
        issues[#issues + 1] = string.format("stepIndex must be an integer in 1-%d", self.stepCount)
    end
    if not isNonNegativeInteger(snapshot.progress) then
        issues[#issues + 1] = "progress must be a non-negative integer"
    end

    if #issues == 0 then
        local started = snapshot.started
        local skipped = snapshot.skipped
        local completed = snapshot.completed
        local stepIndex = snapshot.stepIndex
        local progress = snapshot.progress
        local step = self.steps[stepIndex]

        if not started and (skipped or completed) then
            issues[#issues + 1] = "unstarted onboarding cannot be skipped or completed"
        end
        if started and skipped and completed then
            issues[#issues + 1] = "onboarding cannot be both skipped and completed"
        end
        if skipped and not self.allowSkip then
            issues[#issues + 1] = "skipping is disabled for this onboarding run"
        end
        if not started and (stepIndex ~= 1 or progress ~= 0) then
            issues[#issues + 1] = "unstarted onboarding must be at step 1 with zero progress"
        end
        if skipped and progress >= step.target then
            issues[#issues + 1] = "skipped step progress must be below its target"
        end
        if completed then
            if skipped then
                issues[#issues + 1] = "skipped onboarding cannot be completed"
            end
            if stepIndex ~= self.stepCount then
                issues[#issues + 1] = "completed onboarding must be on the final step"
            end
            if progress ~= step.target then
                issues[#issues + 1] = "completed onboarding must hold full final progress"
            end
        elseif started and not skipped and progress >= step.target then
            issues[#issues + 1] = "active step progress must be below its target"
        end
    end

    if #issues > 0 then
        return false, issues
    end

    self.started = snapshot.started
    self.skipped = snapshot.skipped
    self.completed = snapshot.completed
    self.stepIndex = snapshot.stepIndex
    self.progress = snapshot.progress
    return true
end

return OnboardingDirector
