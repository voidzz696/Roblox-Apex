--!nocheck
-- tests/ComboMachine.spec.luau
-- Runtime contract checks for patterns/ComboMachine.luau: step validation and
-- chaining, phase emission order (including long frames that cross several
-- boundaries), buffered presses and the cancel window, one-step-per-update,
-- cancellation, reset, callback reentrancy, and input validation.

local Harness = require("./harness")
local ComboMachine = require("../patterns/ComboMachine")

local h = Harness.new("ComboMachine")

local function makeSteps()
    return {
        { name = "light1", windup = 0.25, active = 0.25, recovery = 0.5, cancelAt = 0.75, next = "light2" },
        { name = "light2", windup = 0.5, active = 0.25, recovery = 0.25 },
        { name = "light3", windup = 0.125, active = 0.25, recovery = 0.375 },
    }
end

local function baseStep(overrides)
    local step = { name = "a", windup = 0.25, active = 0.25, recovery = 0.5 }
    for key, value in pairs(overrides or {}) do
        step[key] = value
    end
    return step
end

local function newEventLog()
    local log = { items = {} }
    function log.callback(step, phase, now)
        log.items[#log.items + 1] = { step = step and step.name or nil, phase = phase, now = now }
    end
    function log.clear()
        log.items = {}
    end
    function log.phases()
        local result = {}
        for index, item in ipairs(log.items) do
            result[index] = item.phase
        end
        return table.concat(result, ",")
    end
    function log.steps()
        local result = {}
        for index, item in ipairs(log.items) do
            result[index] = tostring(item.step)
        end
        return table.concat(result, ",")
    end
    return log
end

-- Validation -----------------------------------------------------------------

h:raises(function()
    ComboMachine.new(nil)
end, "ComboMachine.new needs at least one step", "nil step list")
h:raises(function()
    ComboMachine.new({})
end, "ComboMachine.new needs at least one step", "empty step list")
h:raises(function()
    ComboMachine.new("nope")
end, "ComboMachine.new needs at least one step", "non-table step list")

h:raises(function()
    ComboMachine.new({ "nope" })
end, "step 1 must be a table", "non-table step")
h:raises(function()
    ComboMachine.new({ { windup = 0.25, active = 0.25, recovery = 0.5 } })
end, "step 1 needs a name", "missing name")
h:raises(function()
    ComboMachine.new({ { name = "", windup = 0.25, active = 0.25, recovery = 0.5 } })
end, "step 1 needs a name", "empty name")
h:raises(function()
    ComboMachine.new({ baseStep({ name = 5 }) })
end, "step 1 needs a name", "numeric name")
h:raises(function()
    ComboMachine.new({ baseStep({ name = "a", windup = -0.25 }) })
end, "step a.windup must be a finite number >= 0", "negative windup")
h:raises(function()
    ComboMachine.new({ baseStep({ name = "a", windup = 0 / 0 }) })
end, "step a.windup must be a finite number >= 0", "NaN windup")
h:raises(function()
    ComboMachine.new({ baseStep({ name = "a", windup = math.huge }) })
end, "step a.windup must be a finite number >= 0", "infinite windup")
h:raises(function()
    ComboMachine.new({ baseStep({ name = "a", windup = "0.25" }) })
end, "step a.windup must be a finite number >= 0", "string windup")
h:raises(function()
    ComboMachine.new({ baseStep({ name = "a", active = -1 }) })
end, "step a.active must be a finite number >= 0", "negative active")
h:raises(function()
    ComboMachine.new({ baseStep({ name = "a", active = 0 / 0 }) })
end, "step a.active must be a finite number >= 0", "NaN active")
h:raises(function()
    ComboMachine.new({ baseStep({ name = "a", active = -math.huge }) })
end, "step a.active must be a finite number >= 0", "infinite active")
local missingActiveBase = baseStep()
missingActiveBase.active = nil
h:raises(function()
    ComboMachine.new({ missingActiveBase })
end, "step a.active must be a finite number >= 0", "missing active")
h:raises(function()
    ComboMachine.new({ baseStep({ name = "a", recovery = -1 }) })
end, "step a.recovery must be a finite number >= 0", "negative recovery")
h:raises(function()
    ComboMachine.new({ baseStep({ name = "a", recovery = math.huge }) })
end, "step a.recovery must be a finite number >= 0", "infinite recovery")
h:raises(function()
    ComboMachine.new({ baseStep({ name = "a", recovery = "0.5" }) })
end, "step a.recovery must be a finite number >= 0", "string recovery")

h:raises(function()
    ComboMachine.new({ baseStep({ windup = 0, active = 0, recovery = 0 }) })
end, "step a must have a duration", "all-zero step")
h:raises(function()
    ComboMachine.new({ baseStep({ name = "a", windup = 1, active = -1, recovery = 0.5 }) })
end, "step a.active must be a finite number >= 0", "negative active that would cancel out")

h:eq(ComboMachine.new({ baseStep({ windup = 0, active = 0.5, recovery = 0 }) }):getPhase(), "idle", "zero windup and recovery are accepted")
h:eq(ComboMachine.new({ baseStep({ windup = 0, active = 0.25, recovery = 0.25 }) }):getPhase(), "idle", "zero windup is accepted")
h:eq(ComboMachine.new({ baseStep({ active = 0 }) }):getPhase(), "idle", "zero active is accepted")
h:eq(ComboMachine.new({ baseStep({ recovery = 0 }) }):getPhase(), "idle", "zero recovery is accepted")

h:raises(function()
    ComboMachine.new({ baseStep({ cancelAt = 1.25 }) })
end, "step a.cancelAt must be inside the step", "cancelAt above the step total")
h:raises(function()
    ComboMachine.new({ baseStep({ cancelAt = -0.125 }) })
end, "step a.cancelAt must be inside the step", "negative cancelAt")
h:raises(function()
    ComboMachine.new({ baseStep({ cancelAt = 0 / 0 }) })
end, "step a.cancelAt must be inside the step", "NaN cancelAt")
h:raises(function()
    ComboMachine.new({ baseStep({ cancelAt = math.huge }) })
end, "step a.cancelAt must be inside the step", "infinite cancelAt")
h:raises(function()
    ComboMachine.new({ baseStep({ cancelAt = "0.5" }) })
end, "step a.cancelAt must be inside the step", "string cancelAt")
h:eq(ComboMachine.new({ baseStep({ cancelAt = 0 }) }):getPhase(), "idle", "cancelAt of zero is accepted")
h:eq(ComboMachine.new({ baseStep({ cancelAt = 0.5 }) }):getPhase(), "idle", "cancelAt inside the recovery is accepted")
h:eq(ComboMachine.new({ baseStep({ cancelAt = 1 }) }):getPhase(), "idle", "cancelAt at the step total is accepted")

h:raises(function()
    ComboMachine.new({ baseStep({ name = "same" }), baseStep({ name = "same" }) })
end, "duplicate combo step name: same", "duplicate step name")
h:raises(function()
    ComboMachine.new({ baseStep({ name = "a", next = "ghost" }) })
end, "step a points at unknown next step ghost", "unknown explicit next")
h:raises(function()
    ComboMachine.new({ baseStep({ name = "a", next = "b" }), baseStep({ name = "b", next = "ghost" }) })
end, "step b points at unknown next step ghost", "unknown next on a later step")

-- The constructor fills defaults; those defaults must be reflected in behavior.
local normalized = makeSteps()
local normalizedMachine = ComboMachine.new(normalized)
h:eq(normalized[1].next, "light2", "explicit next is kept")
h:eq(normalized[2].next, "light3", "next defaults to the following step")
h:eq(normalized[3].next, nil, "the last step has no next by default")
h:eq(normalized[1].cancelAt, 0.75, "explicit cancelAt is kept")
h:eq(normalized[2].cancelAt, 0.75, "cancelAt defaults to windup + active")
h:eq(normalized[3].cancelAt, 0.375, "cancelAt defaults to windup + active on the last step")
h:eq(normalizedMachine:getPhase(), "idle", "normalization does not start the machine")

-- Non-function onPhase options are ignored.
local quiet = ComboMachine.new(makeSteps(), { onPhase = "not a function" })
h:eq(quiet:press(0), true, "press works with a non-function onPhase option")
quiet:update(5)
h:eq(quiet:getPhase(), "idle", "update works with a non-function onPhase option")

-- Idle state ----------------------------------------------------------------

local log = newEventLog()
local machine = ComboMachine.new(makeSteps(), { onPhase = log.callback })

h:eq(machine:getPhase(), "idle", "starts idle")
h:eq(machine:getStep(), nil, "idle getStep is nil")
h:eq(machine:getStepName(), nil, "idle getStepName is nil")
h:eq(machine:isActive(), false, "idle is not active")
h:eq(machine:isRecovering(), false, "idle is not recovering")
h:eq(machine:isBusy(), false, "idle is not busy")
h:eq(machine:getElapsed(12.5), 0, "idle elapsed is zero")
h:eq(machine:update(12.5), nil, "update in idle returns nil")
h:eq(#log.items, 0, "update in idle emits nothing")
machine:cancel(12.5)
h:eq(#log.items, 0, "cancel in idle emits nothing")
h:eq(machine:getPhase(), "idle", "cancel in idle leaves it idle")

-- Full three-step combo ------------------------------------------------------

h:eq(machine:press(10), true, "press from idle starts the combo")
h:eq(log.phases(), "windup", "press emits windup")
h:eq(log.items[1].step, "light1", "windup names the first step")
h:eq(log.items[1].now, 10, "windup reports the press time")
h:eq(machine:getPhase(), "windup", "phase is windup")
h:eq(machine:getStepName(), "light1", "first step is light1")
h:eq(machine:getStep().name, "light1", "getStep returns the light1 definition")
h:eq(machine:isBusy(), true, "windup is busy")
h:eq(machine:isActive(), false, "windup is not active")
h:eq(machine:isRecovering(), false, "windup is not recovering")
h:eq(machine:getElapsed(10), 0, "elapsed starts at zero")
h:eq(machine:getElapsed(10.25), 0.25, "elapsed measures from the press")
h:eq(machine:getElapsed(9), 0, "elapsed clamps times before the start to zero")

machine:update(10.125)
h:eq(log.phases(), "windup", "update before windup ends emits nothing")
h:eq(machine:getPhase(), "windup", "still winding up at 10.125")

machine:update(10.25)
h:eq(log.phases(), "windup,active", "active begins exactly at windup")
h:eq(log.items[2].step, "light1", "active belongs to light1")
h:eq(log.items[2].now, 10.25, "active reports the update time")
h:eq(machine:getPhase(), "active", "phase is active")
h:eq(machine:isActive(), true, "active reports isActive")
h:eq(machine:isRecovering(), false, "active is not recovering")
h:eq(machine:isBusy(), true, "active is busy")

machine:update(10.375)
h:eq(log.phases(), "windup,active", "update inside the active window emits nothing")
h:eq(machine:getPhase(), "active", "still active at 10.375")

machine:update(10.5)
h:eq(log.phases(), "windup,active,recovery", "recovery begins at windup + active")
h:eq(log.items[3].step, "light1", "recovery belongs to light1")
h:eq(log.items[3].now, 10.5, "recovery reports the update time")
h:eq(machine:getPhase(), "recovery", "phase is recovery")
h:eq(machine:isRecovering(), true, "recovery reports isRecovering")
h:eq(machine:isActive(), false, "recovery is not active")
h:eq(machine:isBusy(), true, "recovery is busy")

machine:update(10.625)
h:eq(log.phases(), "windup,active,recovery", "update inside recovery emits nothing without a buffered press")
h:eq(machine:getPhase(), "recovery", "still recovering at 10.625")

machine:update(10.875)
h:eq(log.phases(), "windup,active,recovery", "update before the step total keeps recovering")
h:eq(machine:getPhase(), "recovery", "still recovering at 10.875")

machine:update(11)
h:eq(log.phases(), "windup,active,recovery,idle", "finishing the step emits idle")
h:eq(log.items[4].step, "light1", "idle names the finished step")
h:eq(log.items[4].now, 11, "idle reports the finish time")
h:eq(machine:getPhase(), "idle", "phase returns to idle")
h:eq(machine:getStep(), nil, "finished step is cleared")
h:eq(machine:getStepName(), nil, "finished step name is cleared")
h:eq(machine:isBusy(), false, "idle after finishing is not busy")
h:eq(machine:isActive(), false, "idle after finishing is not active")
h:eq(machine:isRecovering(), false, "idle after finishing is not recovering")
h:eq(machine:getElapsed(12), 0, "elapsed resets to zero once idle")

machine:update(12)
h:eq(log.phases(), "windup,active,recovery,idle", "update while idle emits nothing")
h:eq(machine:update(13), nil, "update while idle returns nil")

-- Buffered presses and the cancel window -------------------------------------

log.clear()
h:eq(machine:press(20), true, "combo can restart from idle")
machine:update(20.25)
h:eq(machine:getPhase(), "active", "light1 is active at 20.25")
h:eq(log.phases(), "windup,active", "restart emitted windup then active")

h:eq(machine:press(20.375), true, "press during active is accepted and buffered")
h:eq(machine:getStepName(), "light1", "buffered press does not advance immediately")
h:eq(machine:getPhase(), "active", "buffered press does not change the phase")
h:eq(log.phases(), "windup,active", "buffering emits no phase events")

machine:update(20.375)
h:eq(machine:getPhase(), "active", "buffer does not cancel the active window early")
h:eq(log.phases(), "windup,active", "update during active with a buffer emits nothing yet")

machine:update(20.5)
h:eq(log.phases(), "windup,active,recovery", "active ends and recovery begins")
h:eq(machine:getPhase(), "recovery", "buffered press waits in recovery before cancelAt")
h:eq(machine:getStepName(), "light1", "still on light1 before cancelAt")

machine:update(20.625)
h:eq(machine:getPhase(), "recovery", "still recovering at 20.625 before cancelAt")
h:eq(machine:getStepName(), "light1", "buffer does not advance before cancelAt")
h:eq(log.phases(), "windup,active,recovery", "no events while waiting for cancelAt")

machine:update(20.75)
h:eq(machine:getPhase(), "windup", "cancelAt enters the next step in windup")
h:eq(machine:getStepName(), "light2", "cancelAt advances to light2")
h:eq(log.phases(), "windup,active,recovery,windup", "entering the next step emits its windup")
h:eq(log.items[4].step, "light2", "second windup belongs to light2")
h:eq(log.items[4].now, 20.75, "second windup reports the cancel time")
h:eq(machine:getElapsed(20.875), 0.125, "the next step measures elapsed from the cancel time")
h:eq(machine:isBusy(), true, "entering the next step keeps the machine busy")

machine:update(21)
h:eq(machine:getPhase(), "windup", "light2 still winds up at 21")
h:eq(log.phases(), "windup,active,recovery,windup", "no events during light2 windup")

machine:update(21.25)
h:eq(machine:getPhase(), "active", "light2 becomes active at 21.25")
h:eq(log.items[5].step, "light2", "light2 active event")
h:eq(log.items[5].phase, "active", "light2 active phase")
h:eq(log.items[5].now, 21.25, "light2 active time")

h:eq(machine:press(21.375), true, "press during light2 active is buffered")
machine:update(21.5)
-- light2's default cancelAt (windup + active) equals the moment recovery
-- starts, so a buffered press takes the combo straight into light3.
h:eq(
    log.phases(),
    "windup,active,recovery,windup,active,recovery,windup",
    "buffered press advances at the default cancelAt on the recovery boundary"
)
h:eq(log.items[6].step, "light2", "recovery emitted for light2")
h:eq(log.items[6].now, 21.5, "light2 recovery time")
h:eq(log.items[7].step, "light3", "light3 windup follows in the same update")
h:eq(log.items[7].now, 21.5, "light3 windup time")
h:eq(machine:getPhase(), "windup", "light3 starts in windup")
h:eq(machine:getStepName(), "light3", "current step is light3")

machine:update(21.5)
h:eq(machine:getPhase(), "windup", "update at the enter time keeps windup")
h:eq(log.phases(), "windup,active,recovery,windup,active,recovery,windup", "zero-elapsed update emits nothing")

machine:update(21.625)
h:eq(machine:getPhase(), "active", "light3 active at 21.625")
h:eq(log.items[8].step, "light3", "light3 active event")
h:eq(log.items[8].phase, "active", "light3 active phase")
h:eq(log.items[8].now, 21.625, "light3 active time")

machine:update(21.875)
h:eq(machine:getPhase(), "recovery", "light3 recovery at 21.875")
h:eq(log.items[9].step, "light3", "light3 recovery event")
h:eq(log.items[9].phase, "recovery", "light3 recovery phase")
h:eq(log.items[9].now, 21.875, "light3 recovery time")

h:eq(machine:press(21.875), true, "press during the final step is accepted")
machine:update(22)
h:eq(machine:getPhase(), "recovery", "final step buffer does not advance before the total")
h:eq(machine:getStepName(), "light3", "still on light3 at 22")
h:eq(#log.items, 9, "no events at 22")

machine:update(22.25)
h:eq(log.phases(), "windup,active,recovery,windup,active,recovery,windup,active,recovery,idle", "final step ends in idle")
h:eq(log.items[10].step, "light3", "idle names the final step")
h:eq(log.items[10].now, 22.25, "idle reports the finish time")
h:eq(machine:getPhase(), "idle", "combo ends idle because light3 has no next")
h:eq(machine:isBusy(), false, "combo is no longer busy")
h:eq(machine:getStep(), nil, "no step remains after the combo")

machine:update(25)
h:eq(#log.items, 10, "update after the combo ends emits nothing")

-- Long frames ----------------------------------------------------------------

local longLog = newEventLog()
local longMachine = ComboMachine.new(makeSteps(), { onPhase = longLog.callback })
longMachine:press(0)
longMachine:update(5)
h:eq(
    longLog.phases(),
    "windup,active,recovery,idle",
    "one long frame emits every crossed boundary, contact included"
)
h:eq(longLog.items[2].phase, "active", "long frame reports active")
h:eq(longLog.items[2].step, "light1", "long frame active belongs to light1")
h:eq(longLog.items[2].now, 5, "long frame active reports the update time")
h:eq(longLog.items[3].phase, "recovery", "long frame reports recovery")
h:eq(longLog.items[3].now, 5, "long frame recovery reports the update time")
h:eq(longLog.items[4].phase, "idle", "long frame reports idle")
h:eq(longLog.items[4].now, 5, "long frame idle reports the update time")
h:eq(longMachine:getPhase(), "idle", "long frame with no buffer ends idle")
h:eq(longMachine:getStepName(), nil, "long frame with no buffer clears the step")

longLog.clear()
longMachine:press(0)
longMachine:press(0.125)
h:eq(longMachine:update(10), nil, "a buffered long frame update returns nil")
h:eq(
    longLog.phases(),
    "windup,active,recovery,windup",
    "a buffered long frame crosses every boundary and enters only the next step"
)
h:eq(longLog.items[4].step, "light2", "the buffered long frame lands on light2")
h:eq(longLog.items[4].now, 10, "the next step starts at the update time")
h:eq(longMachine:getPhase(), "windup", "long frame leaves the next step in windup")
h:eq(longMachine:getStepName(), "light2", "long frame advances exactly one step")
h:eq(longMachine:getElapsed(10), 0, "elapsed restarts on the new step")
h:eq(longMachine:getElapsed(10.125), 0.125, "elapsed is measured from the new step")

longMachine:update(10.125)
h:eq(longMachine:getPhase(), "windup", "no second advancement on the next update")
h:eq(#longLog.items, 4, "no events on a short update after the long frame")

longMachine:update(20)
h:eq(
    longLog.phases(),
    "windup,active,recovery,windup,active,recovery,idle",
    "the next long frame without a buffer crosses to idle"
)
h:eq(longLog.items[5].step, "light2", "second long frame active belongs to light2")
h:eq(longLog.items[6].step, "light2", "second long frame recovery belongs to light2")
h:eq(longLog.items[7].step, "light2", "second long frame idle names light2")
h:eq(longMachine:getPhase(), "idle", "second long frame ends idle")

-- A press that lands after the step's total but before the next update still
-- counts while the step is still owned by the machine.
local lateLog = newEventLog()
local lateMachine = ComboMachine.new(makeSteps(), { onPhase = lateLog.callback })
lateMachine:press(0)
lateMachine:update(0.25)
lateMachine:update(0.5)
h:eq(lateMachine:press(1.25), true, "press after the total but before update is accepted")
h:eq(lateMachine:getStepName(), "light1", "the late press does not advance on its own")
lateMachine:update(1.5)
h:eq(
    lateLog.phases(),
    "windup,active,recovery,windup",
    "the late press is honoured on the next update"
)
h:eq(lateLog.items[4].step, "light2", "the late press advances to light2")
h:eq(lateMachine:getStepName(), "light2", "late press picks up the chain")
h:eq(lateMachine:getElapsed(1.625), 0.125, "late press starts the next step at the update time")

local soloLog = newEventLog()
local soloMachine = ComboMachine.new({
    { name = "solo", windup = 0.25, active = 0.25, recovery = 0.5 },
}, { onPhase = soloLog.callback })
soloMachine:press(0)
soloMachine:update(0.25)
soloMachine:update(0.5)
h:eq(soloMachine:press(1.25), true, "press after the total on a step without next is accepted")
soloMachine:update(1.5)
h:eq(
    soloLog.phases(),
    "windup,active,recovery,idle",
    "a late press on a step without next still ends the combo at the total"
)
h:eq(soloMachine:getPhase(), "idle", "a late press cannot revive a step without next")
h:eq(soloMachine:isBusy(), false, "a late press on a step without next leaves the machine idle")

-- Callbacks that change the machine mid-update ---------------------------------

local observed = {}
local reentrant
reentrant = ComboMachine.new(makeSteps(), {
    onPhase = function(step, phase, now)
        observed[#observed + 1] = phase
        if phase == "active" then
            reentrant:cancel(now)
        end
    end,
})
reentrant:press(0)
reentrant:update(5)
h:eq(table.concat(observed, ","), "windup,active,idle", "cancel during the active callback emits idle and stops the update")
h:eq(reentrant:getPhase(), "idle", "cancel during the active callback leaves the machine idle")
h:eq(reentrant:getStepName(), nil, "cancel during the active callback clears the step")
h:eq(reentrant:getElapsed(6), 0, "cancel during the active callback resets elapsed")
reentrant:update(6)
h:eq(table.concat(observed, ","), "windup,active,idle", "the cancelled update does not continue with recovery")
reentrant:press(7)
h:eq(table.concat(observed, ","), "windup,active,idle,windup", "the machine can start again after a callback cancel")

local resetObserved = {}
local resetting
resetting = ComboMachine.new(makeSteps(), {
    onPhase = function(step, phase, now)
        resetObserved[#resetObserved + 1] = phase
        if phase == "recovery" then
            resetting:reset()
        end
    end,
})
resetting:press(0)
resetting:update(5)
h:eq(table.concat(resetObserved, ","), "windup,active,recovery", "reset during the recovery callback stops the update without an idle event")
h:eq(resetting:getPhase(), "idle", "reset during the recovery callback leaves the machine idle")
h:eq(resetting:getStep(), nil, "reset during the recovery callback clears the step")
h:eq(resetting:isBusy(), false, "reset during the recovery callback leaves the machine free")
resetting:update(6)
h:eq(table.concat(resetObserved, ","), "windup,active,recovery", "the reset update does not continue to idle")

local bufferedObserved = {}
local lucky
lucky = ComboMachine.new(makeSteps(), {
    onPhase = function(step, phase, now)
        bufferedObserved[#bufferedObserved + 1] = (step and step.name or "nil") .. ":" .. phase
        if phase == "windup" then
            lucky:press(now)
        end
    end,
})
h:eq(lucky:press(0), true, "press with a windup callback that presses again succeeds")
h:eq(lucky:getPhase(), "windup", "the callback press stays in windup")
h:eq(table.concat(bufferedObserved, ","), "light1:windup", "the callback press does not emit during windup")
lucky:update(10)
h:eq(
    table.concat(bufferedObserved, ","),
    "light1:windup,light1:active,light1:recovery,light2:windup",
    "a press buffered from the windup callback advances on the next update"
)
h:eq(lucky:getStepName(), "light2", "the callback-buffered press advances to light2")
h:eq(lucky:getPhase(), "windup", "the callback-buffered press lands in windup")

local phaseSeenInCallback = {}
local boom
boom = ComboMachine.new(makeSteps(), {
    onPhase = function(step, phase, now)
        phaseSeenInCallback[#phaseSeenInCallback + 1] = boom:getPhase() .. ":" .. tostring(boom:getStep() == step)
        if phase == "active" then
            error("phase callback exploded")
        end
    end,
})
boom:press(0)
h:eq(phaseSeenInCallback[1], "windup:true", "the windup callback observes the windup phase and its step")
h:raises(function()
    boom:update(0.25)
end, "phase callback exploded", "a throwing onPhase propagates out of update")
h:eq(phaseSeenInCallback[2], "active:true", "the failing active callback still observed the active phase")
h:eq(boom:getPhase(), "active", "phase is committed before the callback runs")
boom:update(0.5)
h:eq(boom:getPhase(), "recovery", "the machine keeps working after a callback threw")
boom:cancel(0.5)
h:eq(boom:getPhase(), "idle", "the machine can still be cancelled after a callback threw")

-- Explicit next graphs and loops ---------------------------------------------

local loopSteps = {
    { name = "a", windup = 0.25, active = 0.25, recovery = 0.5, next = "c" },
    { name = "b", windup = 0.25, active = 0.25, recovery = 0.5 },
    { name = "c", windup = 0.25, active = 0.25, recovery = 0.5, next = "a" },
}
local loopLog = newEventLog()
local loopMachine = ComboMachine.new(loopSteps, { onPhase = loopLog.callback })
loopMachine:press(0)
loopMachine:press(0.125)
loopMachine:update(0.25)
h:eq(loopLog.phases(), "windup,active", "graph combo starts in windup then active")
loopMachine:update(0.5)
h:eq(loopLog.phases(), "windup,active,recovery,windup", "buffered press at the cancelAt enters the explicit next")
h:eq(loopLog.items[4].step, "c", "explicit next skips the implicit following step")
h:eq(loopMachine:getStepName(), "c", "current step follows the explicit next")
h:eq(loopMachine:getPhase(), "windup", "explicit next starts in windup")

loopMachine:press(0.625)
loopMachine:update(0.75)
h:eq(loopMachine:getPhase(), "active", "c is active at 0.75")
loopMachine:update(1)
h:eq(loopLog.items[7].step, "a", "c advances back to a through its explicit next")
h:eq(loopMachine:getStepName(), "a", "cycle returns to a")
h:eq(loopMachine:getPhase(), "windup", "cycle restarts in windup")

loopMachine:update(1.25)
h:eq(loopMachine:getPhase(), "active", "a is active again at 1.25")
loopMachine:update(1.5)
h:eq(loopMachine:getPhase(), "recovery", "a is recovering again at 1.5")
loopMachine:update(2)
h:eq(loopMachine:getPhase(), "idle", "a without a buffered press ends the combo")
h:eq(
    loopLog.phases(),
    "windup,active,recovery,windup,active,recovery,windup,active,recovery,idle",
    "graph combo phase order"
)
h:eq(
    loopLog.steps(),
    "a,a,a,c,c,c,a,a,a,a",
    "graph combo step order never visits the unreferenced step"
)

local spinLog = newEventLog()
local spinMachine = ComboMachine.new({
    { name = "spin", windup = 0.25, active = 0.25, recovery = 0.5, next = "spin" },
}, { onPhase = spinLog.callback })
spinMachine:press(0)
spinMachine:press(0.125)
spinMachine:update(0.25)
spinMachine:update(0.5)
h:eq(spinLog.phases(), "windup,active,recovery,windup", "a single self-looping step re-enters itself at the cancelAt")
h:eq(spinLog.items[4].step, "spin", "the self-loop re-enters the same step")
h:eq(spinLog.items[4].now, 0.5, "the self-loop restarts at the update time")
h:eq(spinMachine:getStepName(), "spin", "the self-loop keeps the step name")
h:eq(spinMachine:getPhase(), "windup", "the self-loop lands in windup")
h:eq(spinMachine:getElapsed(0.625), 0.125, "the self-loop restarts elapsed")

-- cancelAt earlier than the end of the active window cannot skip the active
-- phase; the buffered press advances when recovery starts.
local earlyLog = newEventLog()
local earlyMachine = ComboMachine.new({
    { name = "x", windup = 0.25, active = 0.25, recovery = 0.5, cancelAt = 0.25, next = "y" },
    { name = "y", windup = 0.25, active = 0.25, recovery = 0.5 },
}, { onPhase = earlyLog.callback })
earlyMachine:press(0)
earlyMachine:press(0.125)
earlyMachine:update(0.25)
h:eq(earlyMachine:getPhase(), "active", "an early cancelAt does not cut the active window short")
h:eq(earlyMachine:getStepName(), "x", "an early cancelAt keeps the step during active")
earlyMachine:update(0.375)
h:eq(earlyMachine:getPhase(), "active", "still active at 0.375 with an early cancelAt")
h:eq(earlyMachine:getStepName(), "x", "still on x at 0.375")
earlyMachine:update(0.5)
h:eq(earlyLog.phases(), "windup,active,recovery,windup", "early cancelAt advances when recovery begins")
h:eq(earlyLog.items[4].step, "y", "early cancelAt enters the next step y")
h:eq(earlyLog.items[4].now, 0.5, "early cancelAt enters the next step at the recovery start")
h:eq(earlyMachine:getStepName(), "y", "early cancelAt machine is now on y")

-- cancelAt at the step total is the last moment a buffered press can advance.
local edgeLog = newEventLog()
local edgeMachine = ComboMachine.new({
    { name = "z", windup = 0.25, active = 0.25, recovery = 0.5, cancelAt = 1, next = "w" },
    { name = "w", windup = 0.25, active = 0.25, recovery = 0.5 },
}, { onPhase = edgeLog.callback })
edgeMachine:press(0)
edgeMachine:update(0.25)
edgeMachine:update(0.5)
edgeMachine:press(0.5)
edgeMachine:update(0.75)
h:eq(edgeMachine:getStepName(), "z", "a buffered press waits for cancelAt at the step total")
edgeMachine:update(0.875)
h:eq(edgeMachine:getStepName(), "z", "a buffered press still waits at 0.875 when cancelAt is the total")
h:eq(edgeMachine:getPhase(), "recovery", "z is still recovering at 0.875")
edgeMachine:update(1)
h:eq(edgeMachine:getStepName(), "w", "cancelAt at the total enters the next step at the total")
h:eq(edgeMachine:getPhase(), "windup", "entering at the total starts the next step in windup")

-- cancelAt at the total on a step without next ends the combo instead.
local lastLog = newEventLog()
local lastMachine = ComboMachine.new({
    { name = "last", windup = 0.25, active = 0.25, recovery = 0.5, cancelAt = 1 },
}, { onPhase = lastLog.callback })
lastMachine:press(0)
lastMachine:press(0.5)
lastMachine:update(0.5)
h:eq(lastMachine:getStepName(), "last", "a buffered press during recovery keeps the last step")
lastMachine:update(0.875)
h:eq(lastMachine:getPhase(), "recovery", "the last step keeps recovering before its total")
lastMachine:update(1)
h:eq(lastLog.phases(), "windup,active,recovery,idle", "a step without next ends when its buffered total is reached")
h:eq(lastMachine:getPhase(), "idle", "the buffered last step ends idle")

-- Cancelling -----------------------------------------------------------------

local cancelLog = newEventLog()
local cancelMachine = ComboMachine.new(makeSteps(), { onPhase = cancelLog.callback })
cancelMachine:press(0)
cancelMachine:press(0.125)
cancelMachine:cancel(0.25)
h:eq(cancelLog.phases(), "windup,idle", "cancel during windup emits idle")
h:eq(cancelLog.items[1].step, "light1", "cancel idle names the cancelled step")
h:eq(cancelLog.items[2].step, "light1", "cancel idle names the cancelled step for the idle event")
h:eq(cancelLog.items[2].now, 0.25, "cancel idle reports the cancel time")
h:eq(cancelMachine:getPhase(), "idle", "cancel leaves the machine idle")
h:eq(cancelMachine:getStep(), nil, "cancel clears the step")
h:eq(cancelMachine:getStepName(), nil, "cancel clears the step name")
h:eq(cancelMachine:isBusy(), false, "cancel leaves the machine free")
cancelMachine:update(10)
h:eq(#cancelLog.items, 2, "update after cancel emits nothing")
h:eq(cancelMachine:getPhase(), "idle", "update after cancel keeps the machine idle")
cancelMachine:press(20)
h:eq(cancelLog.items[3].step, "light1", "pressing after cancel starts from the first step")
h:eq(cancelLog.items[3].now, 20, "pressing after cancel restarts at the new time")
cancelMachine:update(20.25)
cancelMachine:update(20.5)
h:eq(cancelMachine:getStepName(), "light1", "cancel cleared the buffered press")
h:eq(cancelMachine:getPhase(), "recovery", "fresh combo is recovering at 20.5")

local activeCancelLog = newEventLog()
local activeCancel = ComboMachine.new(makeSteps(), { onPhase = activeCancelLog.callback })
activeCancel:press(0)
activeCancel:update(0.25)
activeCancel:press(0.375)
activeCancel:cancel(0.5)
h:eq(activeCancelLog.phases(), "windup,active,idle", "cancel during active emits idle")
h:eq(activeCancelLog.items[3].now, 0.5, "cancel during active reports the cancel time")
h:eq(activeCancel:getPhase(), "idle", "cancel during active leaves the machine idle")
activeCancel:update(5)
h:eq(#activeCancelLog.items, 3, "a buffered press is dropped by cancel")

local recoveryCancelLog = newEventLog()
local recoveryCancel = ComboMachine.new(makeSteps(), { onPhase = recoveryCancelLog.callback })
recoveryCancel:press(0)
recoveryCancel:update(0.25)
recoveryCancel:update(0.5)
recoveryCancel:cancel(0.625)
h:eq(recoveryCancelLog.phases(), "windup,active,recovery,idle", "cancel during recovery emits idle")
h:eq(recoveryCancelLog.items[4].now, 0.625, "cancel during recovery reports the cancel time")
h:eq(recoveryCancel:getPhase(), "idle", "cancel during recovery leaves the machine idle")

local idleCancelLog = newEventLog()
local idleCancel = ComboMachine.new(makeSteps(), { onPhase = idleCancelLog.callback })
idleCancel:cancel(3)
h:eq(#idleCancelLog.items, 0, "cancel while idle emits nothing")
h:eq(idleCancel:getPhase(), "idle", "cancel while idle keeps the machine idle")

local guardedLog = newEventLog()
local guarded = ComboMachine.new(makeSteps(), { onPhase = guardedLog.callback })
guarded:press(0)
h:raises(function()
    guarded:cancel(0 / 0)
end, "ComboMachine:cancel needs a finite time", "cancel rejects NaN")
h:raises(function()
    guarded:cancel(math.huge)
end, "ComboMachine:cancel needs a finite time", "cancel rejects infinity")
h:raises(function()
    guarded:cancel(-math.huge)
end, "ComboMachine:cancel needs a finite time", "cancel rejects negative infinity")
h:raises(function()
    guarded:cancel("1")
end, "ComboMachine:cancel needs a finite time", "cancel rejects a string")
h:eq(guarded:getPhase(), "windup", "a rejected cancel leaves the combo running")
h:eq(guarded:getStepName(), "light1", "a rejected cancel keeps the current step")
h:eq(guarded:press(0.125), true, "a rejected cancel leaves the machine usable")
guarded:update(0.25)
guarded:update(0.5)
h:eq(guarded:getPhase(), "recovery", "the preserved buffer waits through light1 recovery")
h:eq(guarded:getStepName(), "light1", "the preserved buffer stays on light1 before cancelAt")
guarded:update(0.75)
h:eq(guarded:getStepName(), "light2", "a rejected cancel preserved the buffered press")
h:eq(#guardedLog.items, 4, "the preserved buffer advances normally")

-- Input validation -----------------------------------------------------------

local guard = ComboMachine.new(makeSteps())
h:raises(function()
    guard:press(nil)
end, "ComboMachine:press needs a finite time", "press rejects nil")
h:raises(function()
    guard:press("0")
end, "ComboMachine:press needs a finite time", "press rejects a string")
h:raises(function()
    guard:press(0 / 0)
end, "ComboMachine:press needs a finite time", "press rejects NaN")
h:raises(function()
    guard:press(math.huge)
end, "ComboMachine:press needs a finite time", "press rejects infinity")
h:raises(function()
    guard:press(-math.huge)
end, "ComboMachine:press needs a finite time", "press rejects negative infinity")
h:eq(guard:getPhase(), "idle", "rejected presses leave the machine idle")

h:raises(function()
    guard:update(nil)
end, "ComboMachine:update needs a finite time", "update rejects nil while idle")
h:raises(function()
    guard:update("0")
end, "ComboMachine:update needs a finite time", "update rejects a string while idle")
h:raises(function()
    guard:update(0 / 0)
end, "ComboMachine:update needs a finite time", "update rejects NaN while idle")
h:raises(function()
    guard:update(math.huge)
end, "ComboMachine:update needs a finite time", "update rejects infinity while idle")
h:raises(function()
    guard:update(-math.huge)
end, "ComboMachine:update needs a finite time", "update rejects negative infinity while idle")

h:raises(function()
    guard:getElapsed(nil)
end, "ComboMachine:getElapsed needs a finite time", "getElapsed rejects nil")
h:raises(function()
    guard:getElapsed("0")
end, "ComboMachine:getElapsed needs a finite time", "getElapsed rejects a string")
h:raises(function()
    guard:getElapsed(0 / 0)
end, "ComboMachine:getElapsed needs a finite time", "getElapsed rejects NaN")
h:raises(function()
    guard:getElapsed(math.huge)
end, "ComboMachine:getElapsed needs a finite time", "getElapsed rejects infinity")

guard:press(0)
h:raises(function()
    guard:update(nil)
end, "ComboMachine:update needs a finite time", "update rejects nil while busy")
h:raises(function()
    guard:update(0 / 0)
end, "ComboMachine:update needs a finite time", "update rejects NaN while busy")
h:eq(guard:getPhase(), "windup", "rejected updates leave the current phase running")
h:raises(function()
    guard:press(math.huge)
end, "ComboMachine:press needs a finite time", "press rejects infinity while busy")
h:raises(function()
    guard:getElapsed(0 / 0)
end, "ComboMachine:getElapsed needs a finite time", "getElapsed rejects NaN while busy")
guard:update(0.25)
h:eq(guard:getPhase(), "active", "valid updates still work after rejected calls")

-- Negative finite times are valid; only non-finite values are rejected.
local negativeLog = newEventLog()
local negative = ComboMachine.new(makeSteps(), { onPhase = negativeLog.callback })
h:eq(negative:press(-1), true, "negative finite press times are accepted")
h:eq(negativeLog.items[1].now, -1, "windup reports the negative press time")
h:eq(negative:getElapsed(-0.5), 0.5, "elapsed is measured across negative times")
h:eq(negative:getElapsed(-2), 0, "elapsed clamps a time before a negative start")
negative:update(0)
h:eq(
    negativeLog.phases(),
    "windup,active,recovery,idle",
    "a negative start runs through every boundary once time reaches zero"
)
h:eq(negative:getPhase(), "idle", "negative-start combo ends idle")

-- A clock that moves backwards never regresses the phase.
local backLog = newEventLog()
local backward = ComboMachine.new(makeSteps(), { onPhase = backLog.callback })
backward:press(10)
backward:update(9.5)
h:eq(backward:getPhase(), "windup", "a backwards update during windup does not advance")
h:eq(#backLog.items, 1, "a backwards update emits nothing")
backward:update(10.25)
h:eq(backward:getPhase(), "active", "time moving forward again advances to active")
backward:update(10)
h:eq(backward:getPhase(), "active", "a backwards update during active does not regress the phase")
h:eq(backLog.phases(), "windup,active", "a backwards update during active emits nothing")
backward:update(10.5)
h:eq(backward:getPhase(), "recovery", "time moving forward again advances to recovery")
h:eq(backLog.phases(), "windup,active,recovery", "recovery emits once")

-- Reset ----------------------------------------------------------------------

local resetLog = newEventLog()
local resetMachine = ComboMachine.new(makeSteps(), { onPhase = resetLog.callback })
resetMachine:press(0)
resetMachine:press(0.125)
resetMachine:update(0.25)
h:eq(resetMachine:getPhase(), "active", "reset setup is active")
resetMachine:reset()
h:eq(resetMachine:getPhase(), "idle", "reset returns the machine to idle")
h:eq(resetMachine:getStep(), nil, "reset clears the step")
h:eq(resetMachine:getStepName(), nil, "reset clears the step name")
h:eq(resetMachine:isBusy(), false, "reset clears the busy flag")
h:eq(resetMachine:getElapsed(0.5), 0, "reset clears elapsed")
h:eq(resetLog.phases(), "windup,active", "reset emits no phase events")
resetMachine:update(0.5)
h:eq(resetMachine:getPhase(), "idle", "update after reset does nothing")
h:eq(#resetLog.items, 2, "update after reset emits nothing")
h:eq(resetMachine:press(1), true, "press after reset starts from the first step")
h:eq(resetLog.items[3].step, "light1", "press after reset is on light1")
h:eq(resetLog.items[3].now, 1, "press after reset uses the new time")
resetMachine:update(1.25)
resetMachine:update(1.5)
h:eq(resetMachine:getStepName(), "light1", "reset cleared the buffered press")
h:eq(resetMachine:getPhase(), "recovery", "post-reset combo is recovering at 1.5")
resetMachine:reset()
h:eq(resetMachine:getPhase(), "idle", "second reset returns to idle")
resetMachine:reset()
h:eq(resetMachine:getPhase(), "idle", "reset while idle is harmless")
h:eq(resetMachine:press(2), true, "press works after resetting an idle machine")
h:eq(resetLog.items[#resetLog.items].step, "light1", "press after repeated resets starts from light1")

-- Step identity in getStep and callbacks -------------------------------------

local identitySteps = makeSteps()
local identitySeen = {}
local identityMachine
identityMachine = ComboMachine.new(identitySteps, {
    onPhase = function(step, phase, now)
        identitySeen[#identitySeen + 1] = { step = step, phase = phase, now = now, current = identityMachine:getStep() }
    end,
})
identityMachine:press(0)
h:eq(identityMachine:getStep(), identitySteps[1], "getStep returns the definition table")
h:eq(identitySeen[1].step, identitySteps[1], "the windup callback receives the definition table")
h:eq(identitySeen[1].current, identitySteps[1], "getStep during the windup callback returns the same step")
identityMachine:update(0.25)
h:eq(identitySeen[2].step, identitySteps[1], "the active callback receives the definition table")
identityMachine:update(0.5)
h:eq(identitySeen[3].step, identitySteps[1], "the recovery callback receives the definition table")
h:eq(identitySeen[3].current, identitySteps[1], "getStep during the recovery callback returns the same step")
identityMachine:update(1)
h:eq(identitySeen[4].phase, "idle", "the idle callback runs at the end")
h:eq(identitySeen[4].step, identitySteps[1], "the idle callback receives the finished step")
h:eq(identitySeen[4].current, nil, "getStep during the idle callback is already nil")
h:eq(identityMachine:getStep(), nil, "getStep is nil after the idle callback")

h:finish()
