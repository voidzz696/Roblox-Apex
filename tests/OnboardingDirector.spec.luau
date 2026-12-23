--!nocheck
-- tests/OnboardingDirector.spec.luau
-- Runtime contract checks for patterns/OnboardingDirector.luau: step
-- validation, start/record/skip/reset transitions, one-step-per-record
-- clamping, hint keys, allowSkip, and strict snapshot/restore.

local Harness = require("./harness")
local OnboardingDirector = require("../patterns/OnboardingDirector")

local h = Harness.new("OnboardingDirector")

local function makeSteps()
    return {
        { id = "move", event = "player.reached_zone", target = 1, hintKey = "onboarding.move" },
        { id = "gather", event = "item.gained.cinder", target = 3, hintKey = "onboarding.gather" },
        { id = "light", event = "quest.brazier_lit", target = 1, hintKey = "onboarding.light" },
    }
end

local function cloneSnapshot(snapshot)
    return {
        version = snapshot.version,
        started = snapshot.started,
        skipped = snapshot.skipped,
        completed = snapshot.completed,
        stepIndex = snapshot.stepIndex,
        progress = snapshot.progress,
    }
end

-- Validation ----------------------------------------------------------------

h:raises(function()
    OnboardingDirector.new(nil)
end, "needs an array of steps", "steps table required")
h:raises(function()
    OnboardingDirector.new({})
end, "needs 1-64 steps, got 0", "at least one step")
local manySteps = {}
for index = 1, 65 do
    manySteps[index] = { id = "s" .. index, event = "go" }
end
h:raises(function()
    OnboardingDirector.new(manySteps)
end, "needs 1-64 steps, got 65", "more than 64 steps")
local steps64 = {}
for index = 1, 64 do
    steps64[index] = { id = "s" .. index, event = "go" }
end
h:eq(OnboardingDirector.new(steps64):getState().stepCount, 64, "64 steps are accepted")

h:raises(function()
    OnboardingDirector.new({ "nope" })
end, "step 1 must be a table", "step must be a table")
h:raises(function()
    OnboardingDirector.new({ { event = "go" } })
end, "step 1 needs an id", "step id required")
h:raises(function()
    OnboardingDirector.new({ { id = "", event = "go" } })
end, "step 1 needs an id", "empty step id")
h:raises(function()
    OnboardingDirector.new({ { id = "   ", event = "go" } })
end, "step 1 needs an id", "whitespace step id")
h:raises(function()
    OnboardingDirector.new({ { id = string.rep("s", 49), event = "go" } })
end, "step 1 needs an id", "step id over 48 characters")
h:eq(
    OnboardingDirector.new({ { id = string.rep("s", 48), event = "go" } }):getRemainingCount(),
    1,
    "step id of 48 characters is accepted"
)
h:eq(
    OnboardingDirector.new({ { id = " padded ", event = "go" } }):getRemainingCount(),
    1,
    "step id with inner spaces is accepted"
)
h:raises(function()
    OnboardingDirector.new({
        { id = "same", event = "a" },
        { id = "same", event = "b" },
    })
end, "duplicate onboarding step id: same", "duplicate step id")
h:raises(function()
    OnboardingDirector.new({ { id = "a" } })
end, "step a needs an event", "step event required")
h:raises(function()
    OnboardingDirector.new({ { id = "a", event = "" } })
end, "step a needs an event", "empty step event")
h:raises(function()
    OnboardingDirector.new({ { id = "a", event = "   " } })
end, "step a needs an event", "whitespace step event")
h:raises(function()
    OnboardingDirector.new({ { id = "a", event = string.rep("e", 65) } })
end, "step a needs an event", "step event over 64 characters")
h:eq(
    OnboardingDirector.new({ { id = "a", event = string.rep("e", 64) } }):getState().stepCount,
    1,
    "step event of 64 characters is accepted"
)
h:raises(function()
    OnboardingDirector.new({ { id = "a", event = "go", target = 0 } })
end, "step a target must be an integer in 1-1000", "zero target")
h:raises(function()
    OnboardingDirector.new({ { id = "a", event = "go", target = 1.5 } })
end, "step a target must be an integer in 1-1000", "fractional target")
h:raises(function()
    OnboardingDirector.new({ { id = "a", event = "go", target = 1001 } })
end, "step a target must be an integer in 1-1000", "target above 1000")
h:raises(function()
    OnboardingDirector.new({ { id = "a", event = "go", target = "1" } })
end, "step a target must be an integer in 1-1000", "string target")
h:eq(
    OnboardingDirector.new({ { id = "a", event = "go" } }):getCurrentStep(),
    nil,
    "current step is nil before start"
)
local defaultTarget = OnboardingDirector.new({ { id = "a", event = "go" } })
defaultTarget:start()
h:eq(defaultTarget:getCurrentStep().target, 1, "target defaults to 1")
h:eq(defaultTarget:getCurrentStep().hintKey, "", "hintKey defaults to an empty string")
h:eq(defaultTarget:getHintKey(), nil, "empty hintKey reports no hint")
h:eq(
    OnboardingDirector.new({ { id = "a", event = "go", target = 1000 } }):getCurrentStep(),
    nil,
    "maximum target is accepted"
)
h:raises(function()
    OnboardingDirector.new({ { id = "a", event = "go", hintKey = 5 } })
end, "step a hintKey must be a string", "non-string hintKey")
h:raises(function()
    OnboardingDirector.new({ { id = "a", event = "go", hintKey = string.rep("h", 97) } })
end, "step a hintKey must be a string", "hintKey over 96 characters")
local maxHint = OnboardingDirector.new({ { id = "a", event = "go", hintKey = string.rep("h", 96) } })
maxHint:start()
h:eq(maxHint:getHintKey(), string.rep("h", 96), "hintKey of 96 characters is accepted")

h:raises(function()
    OnboardingDirector.new(makeSteps(), "nope")
end, "options must be a table", "options must be a table")
h:raises(function()
    OnboardingDirector.new(makeSteps(), { allowSkip = "yes" })
end, "allowSkip must be a boolean", "allowSkip must be boolean")
h:raises(function()
    OnboardingDirector.new(makeSteps(), { allowSkip = 1 })
end, "allowSkip must be a boolean", "allowSkip rejects numbers")
h:eq(OnboardingDirector.new(makeSteps(), { allowSkip = false }):getState().stepCount, 3, "options nil or valid table accepted")

-- Main flow ------------------------------------------------------------------

local director = OnboardingDirector.new(makeSteps())
h:eq(director:getStatus(), "not_started", "starts not_started")
h:eq(director:getCurrentStep(), nil, "no current step before start")
h:eq(director:getHintKey(), nil, "no hint before start")
h:eq(director:getRemainingCount(), 3, "remaining count before start is the step count")
local initial = director:getState()
h:eq(initial.status, "not_started", "state status before start")
h:eq(initial.started, false, "state started before start")
h:eq(initial.skipped, false, "state skipped before start")
h:eq(initial.completed, false, "state completed before start")
h:eq(initial.stepIndex, 1, "state stepIndex before start")
h:eq(initial.stepCount, 3, "state stepCount")
h:eq(initial.progress, 0, "state progress before start")
h:eq(initial.currentStepId, nil, "state currentStepId before start")

local earlyRecord = director:record("player.reached_zone")
h:eq(earlyRecord.ok, false, "record before start is refused")
h:eq(earlyRecord.reason, "not_started", "record before start reason")
h:eq(director:getStatus(), "not_started", "record before start changes nothing")
h:eq(director:skip().reason, "not_started", "skip before start is refused")

local firstStart = director:start()
h:eq(firstStart.ok, true, "start succeeds")
h:eq(firstStart.alreadyStarted, false, "first start is not repeated")
h:eq(director:getStatus(), "active", "status is active after start")
local secondStart = director:start()
h:eq(secondStart.ok, true, "second start is still ok")
h:eq(secondStart.alreadyStarted, true, "second start reports alreadyStarted")
h:eq(director:getState().started, true, "state started is true")

local current = director:getCurrentStep()
h:eq(current.id, "move", "first step id")
h:eq(current.event, "player.reached_zone", "first step event")
h:eq(current.target, 1, "first step target")
h:eq(current.hintKey, "onboarding.move", "first step hint key")
h:eq(current.progress, 0, "first step starts at zero progress")
current.progress = 99
current.id = "tampered"
h:eq(director:getCurrentStep().progress, 0, "getCurrentStep returns a copy of progress")
h:eq(director:getCurrentStep().id, "move", "getCurrentStep returns a copy of id")
h:eq(director:getHintKey(), "onboarding.move", "hint key of the current step")
h:eq(director:getRemainingCount(), 3, "remaining count on the first step")
h:eq(director:getState().currentStepId, "move", "state reports the current step id")

local wrongEvent = director:record("item.gained.cinder")
h:eq(wrongEvent.ok, false, "wrong event is refused")
h:eq(wrongEvent.reason, "not_current", "wrong event reason")
h:eq(wrongEvent.expectedEvent, "player.reached_zone", "wrong event reports the expected event")
h:eq(director:getCurrentStep().progress, 0, "wrong event leaves progress at zero")

local firstAdvance = director:record("player.reached_zone")
h:eq(firstAdvance.ok, true, "current event advances the first step")
h:eq(firstAdvance.advanced, true, "first step completes")
h:eq(firstAdvance.stepId, "move", "first step result names the completed step")
h:eq(firstAdvance.stepCompleted, true, "first step result flags stepCompleted")
h:eq(firstAdvance.completed, false, "first step does not complete the run")
h:eq(firstAdvance.nextStepId, "gather", "first step reports the next step")
h:eq(director:getCurrentStep().id, "gather", "current step moves to gather")
h:eq(director:getCurrentStep().progress, 0, "next step starts at zero progress")
h:eq(director:getRemainingCount(), 2, "remaining count after the first step")
h:eq(director:getState().stepIndex, 2, "state stepIndex after the first step")
h:eq(director:getHintKey(), "onboarding.gather", "hint key follows the current step")

local partial = director:record("item.gained.cinder")
h:eq(partial.ok, true, "current event adds progress")
h:eq(partial.advanced, false, "below target does not advance")
h:eq(partial.stepId, "gather", "partial result names the current step")
h:eq(partial.progress, 1, "default amount adds one")
h:eq(partial.target, 3, "partial result reports the target")
h:eq(director:getCurrentStep().progress, 1, "current progress is one")
local partialAgain = director:record("item.gained.cinder", 1)
h:eq(partialAgain.progress, 2, "second hit reaches two")
h:eq(partialAgain.advanced, false, "two of three still does not advance")

local capped = director:record("item.gained.cinder", 5)
h:eq(capped.ok, true, "over-target event is ok")
h:eq(capped.advanced, true, "over-target event completes the step")
h:eq(capped.stepId, "gather", "completed step id")
h:eq(capped.stepCompleted, true, "completed step flag")
h:eq(capped.completed, false, "run is not complete yet")
h:eq(capped.nextStepId, "light", "next step id")
h:eq(director:getCurrentStep().id, "light", "moved to the last step")
h:eq(director:getCurrentStep().progress, 0, "overflow is clamped and never leaks into the next step")
h:eq(director:getRemainingCount(), 1, "one step remains")

local lastStep = director:record("quest.brazier_lit", 1000)
h:eq(lastStep.ok, true, "final event is ok")
h:eq(lastStep.advanced, true, "final event advances")
h:eq(lastStep.stepId, "light", "final step id")
h:eq(lastStep.stepCompleted, true, "final step flag")
h:eq(lastStep.completed, true, "run reports completed")
h:eq(lastStep.nextStepId, nil, "final step has no next step")
h:eq(director:getStatus(), "completed", "status is completed")
h:eq(director:getState().completed, true, "state completed flag")
h:eq(director:getState().stepIndex, 3, "state stays on the final step index")
h:eq(director:getState().progress, 1, "final step progress is capped at its target")
h:eq(director:getCurrentStep(), nil, "completed run has no current step")
h:eq(director:getHintKey(), nil, "completed run has no hint")
h:eq(director:getRemainingCount(), 0, "completed run has no remaining steps")

h:eq(director:record("quest.brazier_lit").reason, "already_completed", "record after completion is refused")
h:eq(director:start().reason, "completed", "start after completion is refused")
h:eq(director:skip().reason, "already_completed", "skip after completion is refused")
h:eq(director:reset(), true, "reset returns true")
h:eq(director:getStatus(), "not_started", "reset returns to not_started")
h:eq(director:getRemainingCount(), 3, "reset restores the remaining count")
h:eq(director:getState().stepIndex, 1, "reset returns to the first step")
h:eq(director:getState().progress, 0, "reset clears progress")
local replay = director:start()
h:eq(replay.ok, true, "start works after reset")
h:eq(replay.alreadyStarted, false, "restart is a fresh start")
h:eq(director:getCurrentStep().id, "move", "replay starts on the first step")

-- record input validation ------------------------------------------------------

local fresh = OnboardingDirector.new(makeSteps())
h:raises(function()
    fresh:record("")
end, "needs a non-empty event name", "empty event name")
h:raises(function()
    fresh:record("   ")
end, "needs a non-empty event name", "whitespace event name")
h:raises(function()
    fresh:record(5)
end, "needs a non-empty event name", "numeric event name")
h:raises(function()
    fresh:record(nil)
end, "needs a non-empty event name", "nil event name")
h:raises(function()
    fresh:record(string.rep("e", 4097))
end, "needs a non-empty event name", "event name over 4096 characters")
h:eq(fresh:record(string.rep("e", 4096)).reason, "not_started", "event name of 4096 characters passes validation")
h:eq(fresh:record(string.rep("e", 4096)).reason, "not_started", "valid event name still reports not_started")
h:raises(function()
    fresh:record("player.reached_zone", 0)
end, "amount must be an integer in 1-1000", "zero amount")
h:raises(function()
    fresh:record("player.reached_zone", -1)
end, "amount must be an integer in 1-1000", "negative amount")
h:raises(function()
    fresh:record("player.reached_zone", 1.5)
end, "amount must be an integer in 1-1000", "fractional amount")
h:raises(function()
    fresh:record("player.reached_zone", 1001)
end, "amount must be an integer in 1-1000", "amount above 1000")
h:raises(function()
    fresh:record("player.reached_zone", "1")
end, "amount must be an integer in 1-1000", "string amount")
fresh:start()
h:eq(fresh:record("player.reached_zone", 1000).ok, true, "amount of 1000 passes validation")

local clampedRun = OnboardingDirector.new(makeSteps())
clampedRun:start()
clampedRun:record("player.reached_zone")
clampedRun:record("item.gained.cinder", 1)
local clampedStep = clampedRun:record("item.gained.cinder", 1000)
h:eq(clampedStep.ok, true, "large amount completes the step")
h:eq(clampedStep.stepId, "gather", "large amount completes the current step")
h:eq(clampedRun:getCurrentStep().id, "light", "large amount still advances only one step")
h:eq(clampedRun:getCurrentStep().progress, 0, "large amount never carries into the next step")

-- skip -----------------------------------------------------------------------

local skippable = OnboardingDirector.new(makeSteps(), { allowSkip = true })
skippable:start()
skippable:record("player.reached_zone")
skippable:record("item.gained.cinder", 1)
local skippedResult = skippable:skip()
h:eq(skippedResult.ok, true, "skip succeeds when allowSkip is true")
h:eq(skippedResult.alreadySkipped, false, "first skip is not repeated")
h:eq(skippable:getStatus(), "skipped", "status is skipped")
local skippedState = skippable:getState()
h:eq(skippedState.skipped, true, "state skipped flag")
h:eq(skippedState.started, true, "skipped state stays started")
h:eq(skippedState.completed, false, "skipped state is not completed")
h:eq(skippedState.stepIndex, 2, "skip preserves the step index")
h:eq(skippedState.progress, 1, "skip preserves progress")
h:eq(skippable:getCurrentStep(), nil, "skipped run has no current step")
h:eq(skippable:getHintKey(), nil, "skipped run has no hint")
h:eq(skippable:getRemainingCount(), 0, "skipped run has no remaining steps")
local skipAgain = skippable:skip()
h:eq(skipAgain.ok, true, "second skip is ok")
h:eq(skipAgain.alreadySkipped, true, "second skip reports alreadySkipped")
h:eq(skippable:start().reason, "skipped", "start after skip is refused")
h:eq(skippable:record("item.gained.cinder").reason, "skipped", "record after skip is refused")
h:eq(skippable:reset(), true, "reset clears a skip")
h:eq(skippable:getStatus(), "not_started", "skipped reset returns to not_started")
h:eq(skippable:getState().stepIndex, 1, "reset after skip returns to step 1")
h:eq(skippable:getState().progress, 0, "reset after skip clears progress")
h:eq(skippable:start().ok, true, "start works after a skipped run is reset")

local optional = OnboardingDirector.new(makeSteps())
optional:start()
h:eq(optional:skip().ok, true, "allowSkip defaults to true")

local locked = OnboardingDirector.new(makeSteps(), { allowSkip = false })
locked:start()
local lockedSkip = locked:skip()
h:eq(lockedSkip.ok, false, "skip is refused when allowSkip is false")
h:eq(lockedSkip.reason, "skip_disabled", "skip_disabled reason")
h:eq(locked:getStatus(), "active", "refused skip keeps the run active")
h:eq(locked:getCurrentStep().id, "move", "refused skip keeps the current step")
h:eq(locked:record("player.reached_zone").ok, true, "recording still works when skip is disabled")

-- Snapshot and restore -------------------------------------------------------

local snapDirector = OnboardingDirector.new(makeSteps())
local emptySnap = snapDirector:snapshot()
h:eq(emptySnap.version, 1, "snapshot version")
h:eq(emptySnap.started, false, "empty snapshot started")
h:eq(emptySnap.skipped, false, "empty snapshot skipped")
h:eq(emptySnap.completed, false, "empty snapshot completed")
h:eq(emptySnap.stepIndex, 1, "empty snapshot stepIndex")
h:eq(emptySnap.progress, 0, "empty snapshot progress")

snapDirector:start()
snapDirector:record("player.reached_zone")
snapDirector:record("item.gained.cinder", 2)
local activeSnap = snapDirector:snapshot()
h:eq(activeSnap.started, true, "active snapshot started")
h:eq(activeSnap.stepIndex, 2, "active snapshot stepIndex")
h:eq(activeSnap.progress, 2, "active snapshot progress")
activeSnap.stepIndex = 3
activeSnap.progress = 0
h:eq(snapDirector:getState().stepIndex, 2, "mutating a snapshot does not change the director")
h:eq(snapDirector:getState().progress, 2, "mutating snapshot progress does not change the director")
activeSnap = snapDirector:snapshot()

local restored = OnboardingDirector.new(makeSteps())
h:eq(restored:restore(activeSnap), true, "active snapshot restores")
local restoredState = restored:getState()
h:eq(restoredState.status, "active", "restored status is active")
h:eq(restoredState.stepIndex, 2, "restored stepIndex")
h:eq(restoredState.progress, 2, "restored progress")
h:eq(restored:getCurrentStep().id, "gather", "restored current step id")
h:eq(restored:getCurrentStep().progress, 2, "restored current step progress")
local restoredFinish = restored:record("item.gained.cinder", 1)
h:eq(restoredFinish.ok, true, "restored state continues to advance")
h:eq(restoredFinish.nextStepId, "light", "restored progress completes the step")
h:eq(restored:getCurrentStep().id, "light", "restored run reaches the last step")

local completedRun = OnboardingDirector.new(makeSteps())
completedRun:start()
completedRun:record("player.reached_zone")
completedRun:record("item.gained.cinder", 3)
completedRun:record("quest.brazier_lit")
local completedSnap = completedRun:snapshot()
h:eq(completedSnap.completed, true, "completed snapshot completed")
h:eq(completedSnap.stepIndex, 3, "completed snapshot stepIndex")
h:eq(completedSnap.progress, 1, "completed snapshot progress")
local completedRestore = OnboardingDirector.new(makeSteps())
h:eq(completedRestore:restore(completedSnap), true, "completed snapshot restores")
h:eq(completedRestore:getStatus(), "completed", "restored run is completed")
h:eq(completedRestore:start().reason, "completed", "restored completed run refuses start")
h:eq(completedRestore:record("quest.brazier_lit").reason, "already_completed", "restored completed run refuses record")
h:eq(completedRestore:getRemainingCount(), 0, "restored completed run has no remaining steps")

completedRun:reset()
completedRun:start()
completedRun:record("player.reached_zone")
completedRun:record("item.gained.cinder", 1)
completedRun:skip()
local skippedSnap = completedRun:snapshot()
h:eq(skippedSnap.skipped, true, "skipped snapshot skipped")
h:eq(skippedSnap.stepIndex, 2, "skipped snapshot stepIndex")
h:eq(skippedSnap.progress, 1, "skipped snapshot progress")
local skipRestore = OnboardingDirector.new(makeSteps(), { allowSkip = true })
h:eq(skipRestore:restore(skippedSnap), true, "skipped snapshot restores when skipping is allowed")
h:eq(skipRestore:getStatus(), "skipped", "restored run is skipped")
local noSkipRestore = OnboardingDirector.new(makeSteps(), { allowSkip = false })
h:eq(noSkipRestore:restore(skippedSnap), false, "skipped snapshot is refused when skipping is disabled")

h:eq(restored:restore(emptySnap), true, "empty snapshot restores")
h:eq(restored:getStatus(), "not_started", "empty restore returns to not_started")
h:eq(restored:getState().stepIndex, 1, "empty restore resets the step index")
h:eq(restored:getRemainingCount(), 3, "empty restore restores the remaining count")

local validSnapshots = {
    { started = false, skipped = false, completed = false, stepIndex = 1, progress = 0 },
    { started = true, skipped = false, completed = false, stepIndex = 1, progress = 0 },
    { started = true, skipped = false, completed = false, stepIndex = 2, progress = 2 },
    { started = true, skipped = false, completed = false, stepIndex = 3, progress = 0 },
    { started = true, skipped = true, completed = false, stepIndex = 2, progress = 2 },
    { started = true, skipped = true, completed = false, stepIndex = 3, progress = 0 },
    { started = true, skipped = false, completed = true, stepIndex = 3, progress = 1 },
}
for _, case in ipairs(validSnapshots) do
    local snap = cloneSnapshot(case)
    snap.version = 1
    local target = OnboardingDirector.new(makeSteps())
    h:eq(target:restore(snap), true, "valid snapshot restores: " .. target:getStatus())
    h:eq(target:getStatus(), case.completed and "completed" or (case.skipped and "skipped" or (case.started and "active" or "not_started")), "restored status matches")
    h:eq(target:getState().stepIndex, case.stepIndex, "restored step index matches")
    h:eq(target:getState().progress, case.progress, "restored progress matches")
end

-- Corrupt snapshots never half-load.
local victim = OnboardingDirector.new(makeSteps())
victim:start()
victim:record("player.reached_zone")
victim:record("item.gained.cinder", 1)

local function expectRejected(target, snapshot, fragment, label)
    local ok, issues = target:restore(snapshot)
    h:eq(ok, false, label .. ": rejected")
    h:check(type(issues) == "table" and #issues >= 1, label .. ": returns a non-empty issue list")
    local found = false
    if type(issues) == "table" then
        for _, issue in ipairs(issues) do
            if type(issue) == "string" and string.find(issue, fragment, 1, true) ~= nil then
                found = true
                break
            end
        end
    end
    h:check(found, label .. ": issue list mentions '" .. fragment .. "'")
end

local function snapshot(overrides)
    local base = {
        version = 1,
        started = true,
        skipped = false,
        completed = false,
        stepIndex = 2,
        progress = 1,
    }
    for key, value in pairs(overrides or {}) do
        base[key] = value
    end
    return base
end

local nilOk, nilIssues = victim:restore(nil)
h:eq(nilOk, false, "nil snapshot is rejected")
h:eq(nilIssues[1], "snapshot must be a table", "nil snapshot issue")
expectRejected(victim, "nope", "snapshot must be a table", "non-table snapshot")
expectRejected(victim, snapshot({ version = 2 }), "unsupported snapshot version", "version 2")
expectRejected(victim, snapshot({ started = "true" }), "started must be a boolean", "string started")
local missingStarted = snapshot()
missingStarted.started = nil
expectRejected(victim, missingStarted, "started must be a boolean", "missing started")
expectRejected(victim, snapshot({ skipped = 1 }), "skipped must be a boolean", "numeric skipped")
local missingCompleted = snapshot()
missingCompleted.completed = nil
expectRejected(victim, missingCompleted, "completed must be a boolean", "missing completed")
expectRejected(victim, snapshot({ stepIndex = 0 }), "stepIndex must be an integer in 1-3", "stepIndex zero")
expectRejected(victim, snapshot({ stepIndex = 4 }), "stepIndex must be an integer in 1-3", "stepIndex past the last step")
expectRejected(victim, snapshot({ stepIndex = 1.5 }), "stepIndex must be an integer in 1-3", "fractional stepIndex")
expectRejected(victim, snapshot({ stepIndex = "2" }), "stepIndex must be an integer in 1-3", "string stepIndex")
expectRejected(victim, snapshot({ progress = -1 }), "progress must be a non-negative integer", "negative progress")
expectRejected(victim, snapshot({ progress = 1.5 }), "progress must be a non-negative integer", "fractional progress")
expectRejected(victim, snapshot({ progress = "1" }), "progress must be a non-negative integer", "string progress")
expectRejected(victim, snapshot({ progress = 0 / 0 }), "progress must be a non-negative integer", "NaN progress")
expectRejected(
    victim,
    snapshot({ started = false, skipped = true }),
    "unstarted onboarding cannot be skipped or completed",
    "unstarted and skipped"
)
expectRejected(
    victim,
    snapshot({ started = false, completed = true }),
    "unstarted onboarding cannot be skipped or completed",
    "unstarted and completed"
)
expectRejected(
    victim,
    snapshot({ started = false, skipped = false, completed = false, stepIndex = 2, progress = 0 }),
    "unstarted onboarding must be at step 1 with zero progress",
    "unstarted at step 2"
)
expectRejected(
    victim,
    snapshot({ started = false, skipped = false, completed = false, stepIndex = 1, progress = 1 }),
    "unstarted onboarding must be at step 1 with zero progress",
    "unstarted with progress"
)
expectRejected(
    victim,
    snapshot({ skipped = true, completed = true, stepIndex = 3, progress = 1 }),
    "onboarding cannot be both skipped and completed",
    "skipped and completed"
)
expectRejected(
    victim,
    snapshot({ skipped = true, stepIndex = 1, progress = 1 }),
    "skipped step progress must be below its target",
    "skipped progress at target"
)
expectRejected(
    victim,
    snapshot({ completed = true, stepIndex = 2, progress = 3 }),
    "completed onboarding must be on the final step",
    "completed before the final step"
)
expectRejected(
    victim,
    snapshot({ completed = true, stepIndex = 3, progress = 0 }),
    "completed onboarding must hold full final progress",
    "completed with low progress"
)
expectRejected(
    victim,
    snapshot({ completed = true, stepIndex = 3, progress = 2 }),
    "completed onboarding must hold full final progress",
    "completed with over-target progress"
)
expectRejected(
    victim,
    snapshot({ stepIndex = 1, progress = 1 }),
    "active step progress must be below its target",
    "active progress at target"
)
expectRejected(
    victim,
    snapshot({ stepIndex = 2, progress = 3 }),
    "active step progress must be below its target",
    "active progress above target"
)

local combined = snapshot({ version = 9, started = "yes", progress = -1 })
local combinedOk, combinedIssues = victim:restore(combined)
h:eq(combinedOk, false, "combined snapshot problems are rejected")
h:eq(#combinedIssues, 3, "combined snapshot reports version, type, and progress problems")

local shortDirector = OnboardingDirector.new({
    { id = "one", event = "go" },
    { id = "two", event = "go" },
}, { allowSkip = false })
expectRejected(
    shortDirector,
    snapshot({ stepIndex = 3, progress = 0 }),
    "stepIndex must be an integer in 1-2",
    "step index beyond a shorter step list"
)
expectRejected(
    shortDirector,
    snapshot({ skipped = true, stepIndex = 2, progress = 0 }),
    "skipping is disabled for this onboarding run",
    "skip snapshot with allowSkip false"
)
h:eq(shortDirector:getStatus(), "not_started", "rejected restores leave a fresh director untouched")

h:eq(victim:getStatus(), "active", "rejected restores leave status untouched")
h:eq(victim:getState().stepIndex, 2, "rejected restores leave stepIndex untouched")
h:eq(victim:getState().progress, 1, "rejected restores leave progress untouched")
h:eq(victim:record("item.gained.cinder", 2).nextStepId, "light", "victim still advances after rejected restores")

h:finish()
