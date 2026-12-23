--!nocheck
-- tests/WaveDirector.spec.luau
-- Runtime contract checks for patterns/WaveDirector.luau: wave definition
-- validation, idle/active/intermission/victory/defeat flow, intermission
-- resolution (custom, default, zero), monotonic time clamping and fail-closed
-- clock handling, spawn copy isolation, reset, and strict snapshot/restore.

local Harness = require("./harness")
local WaveDirector = require("../patterns/WaveDirector")

local h = Harness.new("WaveDirector")

local function makeWaves()
    return {
        { id = "wave1", spawns = { { enemyId = "grunt", count = 4 } } },
        {
            id = "wave2",
            intermission = 5,
            spawns = {
                { enemyId = "grunt", count = 4 },
                { enemyId = "brute", count = 1 },
            },
        },
        { id = "wave3", intermission = 0, spawns = { { enemyId = "boss", count = 1 } } },
        { id = "wave4", spawns = { { enemyId = "grunt", count = 2 } } },
    }
end

local function wave(id, spawns, intermission)
    local def = { id = id, spawns = spawns or { { enemyId = "grunt", count = 1 } } }
    if intermission ~= nil then
        def.intermission = intermission
    end
    return def
end

-- Definition and option validation --------------------------------------------

h:raises(function()
    WaveDirector.new(nil)
end, "waves must be an array", "waves table required")
h:raises(function()
    WaveDirector.new({})
end, "needs 1-128 waves", "at least one wave")
local waves129 = {}
for index = 1, 129 do
    waves129[index] = wave("w" .. index)
end
h:raises(function()
    WaveDirector.new(waves129)
end, "needs 1-128 waves", "more than 128 waves")
local waves128 = {}
for index = 1, 128 do
    waves128[index] = wave("w" .. index)
end
h:eq(WaveDirector.new(waves128):getState().totalWaves, 128, "128 waves are accepted")

h:raises(function()
    WaveDirector.new({ "nope" })
end, "WaveDirector wave 1 must be a table", "wave must be a table")
h:raises(function()
    WaveDirector.new({ { id = "", spawns = { { enemyId = "g", count = 1 } } } })
end, "wave 1 id must be a non-empty string", "empty wave id")
h:raises(function()
    WaveDirector.new({ { id = string.rep("w", 65), spawns = { { enemyId = "g", count = 1 } } } })
end, "wave 1 id must be a non-empty string", "wave id over 64 characters")
h:raises(function()
    WaveDirector.new({ wave("same"), wave("same") })
end, "duplicate wave id same", "duplicate wave id")
h:raises(function()
    WaveDirector.new({ { id = "w1" } })
end, "wave 1 needs a spawns array", "spawns required")
h:raises(function()
    WaveDirector.new({ { id = "w1", spawns = {} } })
end, "wave 1 needs 1-32 spawn entries", "at least one spawn entry")
local spawns33 = {}
for index = 1, 33 do
    spawns33[index] = { enemyId = "grunt", count = 1 }
end
h:raises(function()
    WaveDirector.new({ { id = "w1", spawns = spawns33 } })
end, "wave 1 needs 1-32 spawn entries", "more than 32 spawn entries")
h:raises(function()
    WaveDirector.new({ { id = "w1", spawns = { "nope" } } })
end, "wave 1 spawn 1 must be a table", "spawn must be a table")
h:raises(function()
    WaveDirector.new({ { id = "w1", spawns = { { enemyId = "", count = 1 } } } })
end, "spawn 1 enemyId must be a non-empty string", "empty enemyId")
h:raises(function()
    WaveDirector.new({ { id = "w1", spawns = { { enemyId = string.rep("e", 65), count = 1 } } } })
end, "spawn 1 enemyId must be a non-empty string", "enemyId over 64 characters")
h:raises(function()
    WaveDirector.new({ { id = "w1", spawns = { { enemyId = "grunt", count = 0 } } } })
end, "count must be a positive integer <= 1000", "zero spawn count")
h:raises(function()
    WaveDirector.new({ { id = "w1", spawns = { { enemyId = "grunt", count = 1.5 } } } })
end, "count must be a positive integer <= 1000", "fractional spawn count")
h:raises(function()
    WaveDirector.new({ { id = "w1", spawns = { { enemyId = "grunt", count = 1001 } } } })
end, "count must be a positive integer <= 1000", "spawn count above 1000")
h:raises(function()
    WaveDirector.new({
        {
            id = "w1",
            spawns = {
                { enemyId = "grunt", count = 600 },
                { enemyId = "brute", count = 401 },
            },
        },
    })
end, "wave 1 total enemies exceed 1000", "wave total above 1000")
h:eq(
    WaveDirector.new({ { id = "w1", spawns = { { enemyId = "grunt", count = 1000 } } } }):start(0).ok,
    true,
    "wave total of exactly 1000 is accepted"
)

h:raises(function()
    WaveDirector.new({ wave("w1", nil, -1) })
end, "intermission must be a finite number in 0..3600", "negative intermission")
h:raises(function()
    WaveDirector.new({ wave("w1", nil, 3601) })
end, "intermission must be a finite number in 0..3600", "intermission above 3600")
h:raises(function()
    WaveDirector.new({ wave("w1", nil, 0 / 0) })
end, "intermission must be a finite number in 0..3600", "NaN intermission")
h:raises(function()
    WaveDirector.new({ wave("w1", nil, math.huge) })
end, "intermission must be a finite number in 0..3600", "infinite intermission")
h:eq(WaveDirector.new({ wave("w1", nil, 0), wave("w2", nil, 3600) }):getState().totalWaves, 2, "intermission bounds 0 and 3600 are accepted")
h:eq(WaveDirector.new({ wave("w1", nil, 2.5), wave("w2") }):getState().totalWaves, 2, "fractional intermission is accepted")

h:raises(function()
    WaveDirector.new(makeWaves(), "nope")
end, "options must be a table", "options must be a table")
h:raises(function()
    WaveDirector.new(makeWaves(), { defaultIntermission = -1 })
end, "defaultIntermission must be a finite number in 0..3600", "negative default intermission")
h:raises(function()
    WaveDirector.new(makeWaves(), { defaultIntermission = 3601 })
end, "defaultIntermission must be a finite number in 0..3600", "default intermission above 3600")
h:raises(function()
    WaveDirector.new(makeWaves(), { defaultIntermission = 0 / 0 })
end, "defaultIntermission must be a finite number in 0..3600", "NaN default intermission")
h:raises(function()
    WaveDirector.new(makeWaves(), { defaultIntermission = "3" })
end, "defaultIntermission must be a finite number in 0..3600", "string default intermission")
h:raises(function()
    WaveDirector.new(makeWaves(), { clock = 5 })
end, "clock must be a function", "clock must be callable")

-- Main flow ------------------------------------------------------------------

local clockState = { now = 0, mode = "ok" }
local clock = function()
    if clockState.mode == "throw" then
        error("clock down")
    elseif clockState.mode == "nan" then
        return 0 / 0
    elseif clockState.mode == "inf" then
        return math.huge
    end
    return clockState.now
end

local director = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
local initial = director:getState()
h:eq(initial.state, "idle", "starts idle")
h:eq(initial.waveIndex, 0, "idle waveIndex is zero")
h:eq(initial.totalWaves, 4, "totalWaves counts the definitions")
h:eq(initial.waveId, nil, "idle has no waveId")
h:eq(initial.resumeAt, nil, "idle has no resumeAt")

h:eq(director:notifyWaveCleared().reason, "not_active", "notify in idle is not_active")
h:eq(director:fail().reason, "not_running", "fail in idle is not_running")
local idleUpdate = director:update()
h:eq(idleUpdate.ok, true, "update in idle is ok")
h:eq(idleUpdate.spawned, false, "update in idle spawns nothing")
h:eq(idleUpdate.state, "idle", "update in idle reports idle")
h:eq(idleUpdate.waveIndex, 0, "update in idle reports waveIndex zero")
h:eq(director:getState().state, "idle", "idle update leaves state idle")

clockState.now = 10
local started = director:start()
h:eq(started.ok, true, "start succeeds from idle")
h:eq(started.state, "active", "start reports active")
h:eq(started.waveIndex, 1, "start reports wave 1")
h:eq(#started.spawns, 1, "wave 1 has one spawn entry")
h:eq(started.spawns[1].enemyId, "grunt", "wave 1 spawns grunts")
h:eq(started.spawns[1].count, 4, "wave 1 spawns four grunts")
started.spawns[1].count = 999
local activeState = director:getState()
h:eq(activeState.state, "active", "director is active")
h:eq(activeState.waveIndex, 1, "active waveIndex is one")
h:eq(activeState.waveId, "wave1", "active waveId")
h:eq(activeState.resumeAt, nil, "active state has no resumeAt")
h:eq(director:start().reason, "already_started", "start while active is already_started")
local activeUpdate = director:update()
h:eq(activeUpdate.ok, true, "update while active is ok")
h:eq(activeUpdate.spawned, false, "update while active spawns nothing")
h:eq(activeUpdate.state, "active", "update while active reports active")
h:eq(activeUpdate.waveIndex, 1, "update while active reports the wave index")

clockState.now = 12
local intermission = director:notifyWaveCleared()
h:eq(intermission.ok, true, "clearing wave 1 succeeds")
h:eq(intermission.state, "intermission", "wave 2 has a positive intermission")
h:eq(intermission.waveIndex, 2, "intermission belongs to wave 2")
h:eq(intermission.resumeAt, 17, "resumeAt uses the wave's own intermission of five")
h:eq(intermission.spawns, nil, "intermission result carries no spawns")
local intermissionState = director:getState()
h:eq(intermissionState.state, "intermission", "state is intermission")
h:eq(intermissionState.waveIndex, 2, "intermission waveIndex is two")
h:eq(intermissionState.waveId, "wave2", "intermission waveId names the upcoming wave")
h:eq(intermissionState.resumeAt, 17, "intermission resumeAt is stored")
h:eq(director:notifyWaveCleared().reason, "not_active", "notify during intermission is not_active")

clockState.now = 16
local waiting = director:update()
h:eq(waiting.ok, true, "update before resumeAt is ok")
h:eq(waiting.spawned, false, "update before resumeAt spawns nothing")
h:eq(waiting.state, "intermission", "update before resumeAt keeps intermission")
h:eq(waiting.waveIndex, 2, "update before resumeAt keeps the upcoming wave index")
h:eq(director:getState().state, "intermission", "waiting update left state in intermission")

local woken = director:update(17)
h:eq(woken.ok, true, "update at resumeAt is ok")
h:eq(woken.spawned, true, "update at resumeAt spawns")
h:eq(woken.state, "active", "update at resumeAt activates the wave")
h:eq(woken.waveIndex, 2, "update at resumeAt activates wave 2")
h:eq(#woken.spawns, 2, "wave 2 has two spawn entries")
h:eq(woken.spawns[1].enemyId, "grunt", "wave 2 first spawn enemy")
h:eq(woken.spawns[1].count, 4, "wave 2 first spawn count is fresh, not the mutated copy")
h:eq(woken.spawns[2].enemyId, "brute", "wave 2 second spawn enemy")
h:eq(woken.spawns[2].count, 1, "wave 2 second spawn count")
h:eq(director:getState().resumeAt, nil, "active wave clears resumeAt")

local zeroIntermission = director:notifyWaveCleared()
h:eq(zeroIntermission.ok, true, "clearing wave 2 succeeds")
h:eq(zeroIntermission.state, "active", "wave 3's zero intermission advances immediately")
h:eq(zeroIntermission.waveIndex, 3, "zero intermission advances to wave 3")
h:eq(#zeroIntermission.spawns, 1, "zero intermission returns the next wave's spawns")
h:eq(zeroIntermission.spawns[1].enemyId, "boss", "wave 3 spawns the boss")
h:eq(zeroIntermission.spawns[1].count, 1, "wave 3 spawn count")
h:eq(director:getState().state, "active", "state is active after zero intermission")

local defaultIntermission = director:notifyWaveCleared()
h:eq(defaultIntermission.ok, true, "clearing wave 3 succeeds")
h:eq(defaultIntermission.state, "intermission", "wave 4 falls back to the default intermission")
h:eq(defaultIntermission.waveIndex, 4, "intermission belongs to wave 4")
h:eq(defaultIntermission.resumeAt, 20, "default intermission of three uses the clamped time")
h:eq(director:getState().waveId, "wave4", "wave 4 waveId during intermission")

local stillWaiting = director:update()
h:eq(stillWaiting.spawned, false, "clock default update still waits before resumeAt")
h:eq(stillWaiting.state, "intermission", "default clock update keeps intermission")
local finalWave = director:update(20)
h:eq(finalWave.spawned, true, "wave 4 spawns at its resumeAt")
h:eq(finalWave.waveIndex, 4, "wave 4 is active")
h:eq(finalWave.spawns[1].enemyId, "grunt", "wave 4 spawn enemy")
h:eq(finalWave.spawns[1].count, 2, "wave 4 does not inherit the earlier mutated copy")

local victory = director:notifyWaveCleared()
h:eq(victory.ok, true, "clearing the final wave succeeds")
h:eq(victory.state, "victory", "clearing the final wave wins")
h:eq(victory.waveIndex, 4, "victory reports the final wave index")
local victoryState = director:getState()
h:eq(victoryState.state, "victory", "state is victory")
h:eq(victoryState.waveIndex, 4, "victory waveIndex")
h:eq(victoryState.waveId, "wave4", "victory waveId")
h:eq(victoryState.resumeAt, nil, "victory has no resumeAt")
h:eq(director:notifyWaveCleared().reason, "not_active", "notify after victory is not_active")
h:eq(director:fail().reason, "not_running", "fail after victory is not_running")
h:eq(director:start().reason, "already_started", "start after victory is already_started")
local victoryUpdate = director:update()
h:eq(victoryUpdate.spawned, false, "update after victory spawns nothing")
h:eq(victoryUpdate.state, "victory", "update after victory reports victory")

local resetResult = director:reset()
h:eq(resetResult.ok, true, "reset succeeds")
h:eq(resetResult.state, "idle", "reset reports idle")
h:eq(director:getState().waveIndex, 0, "reset clears waveIndex")
h:eq(director:getState().waveId, nil, "reset clears waveId")
local restarted = director:start(5)
h:eq(restarted.ok, true, "start after reset succeeds")
h:eq(restarted.state, "active", "restart is active")
h:eq(director:start().reason, "already_started", "restart cannot start twice")
director:reset()
h:eq(director:getState().state, "idle", "reset from active returns idle")

-- Zero default intermission chains through waves immediately.
local fast = WaveDirector.new({
    { id = "a", spawns = { { enemyId = "grunt", count = 1 } } },
    { id = "b", spawns = { { enemyId = "grunt", count = 2 } } },
    { id = "c", spawns = { { enemyId = "grunt", count = 3 } } },
}, { defaultIntermission = 0, clock = clock })
h:eq(fast:start(0).waveIndex, 1, "fast run starts on wave 1")
local fastB = fast:notifyWaveCleared(0)
h:eq(fastB.state, "active", "zero default intermission immediately activates wave 2")
h:eq(fastB.waveIndex, 2, "fast run jumps to wave 2")
h:eq(fastB.spawns[1].count, 2, "fast jump includes wave 2 spawns")
local fastC = fast:notifyWaveCleared(0)
h:eq(fastC.state, "active", "zero default intermission immediately activates wave 3")
h:eq(fastC.waveIndex, 3, "fast run jumps to wave 3")
h:eq(fastC.spawns[1].count, 3, "fast jump includes wave 3 spawns")
h:eq(fast:notifyWaveCleared(0).state, "victory", "fast run reaches victory")

-- fail() and reset() from other states.
local failing = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
failing:start(0)
local defeated = failing:fail()
h:eq(defeated.ok, true, "fail while active succeeds")
h:eq(defeated.state, "defeat", "fail reports defeat")
h:eq(defeated.waveIndex, 1, "fail reports the current wave")
local defeatState = failing:getState()
h:eq(defeatState.state, "defeat", "state is defeat")
h:eq(defeatState.waveIndex, 1, "defeat keeps the wave index")
h:eq(defeatState.waveId, "wave1", "defeat keeps the wave id")
h:eq(failing:notifyWaveCleared().reason, "not_active", "notify after defeat is not_active")
h:eq(failing:update().spawned, false, "update after defeat spawns nothing")
h:eq(failing:fail().reason, "not_running", "a second fail is not_running")
failing:reset()
h:eq(failing:getState().state, "idle", "reset from defeat returns idle")

local failingMid = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
failingMid:start(0)
failingMid:notifyWaveCleared(0)
local defeatMid = failingMid:fail()
h:eq(defeatMid.ok, true, "fail during intermission succeeds")
h:eq(defeatMid.state, "defeat", "intermission fail reports defeat")
h:eq(defeatMid.waveIndex, 2, "intermission fail keeps the upcoming wave index")
h:eq(failingMid:getState().waveId, "wave2", "intermission defeat waveId names the upcoming wave")
h:eq(failingMid:getState().resumeAt, nil, "defeat clears resumeAt")
failingMid:reset()
h:eq(failingMid:getState().state, "idle", "reset from intermission defeat returns idle")

-- Monotonic clamping and clock failures --------------------------------------

local rollback = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
rollback:start(100)
local clampedClear = rollback:notifyWaveCleared(90)
h:eq(clampedClear.ok, true, "rollback notify still succeeds")
h:eq(clampedClear.state, "intermission", "rollback notify enters intermission")
h:eq(clampedClear.resumeAt, 105, "rollback time clamps to the last seen time before adding the delay")
h:eq(rollback:update(50).spawned, false, "rollback update stays clamped and waits")
h:eq(rollback:update(104.999).spawned, false, "fractionally early update still waits")
h:eq(rollback:update(105).spawned, true, "update at the clamped resumeAt spawns")

local clockDrop = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
clockState.now = 200
clockDrop:start()
clockState.now = 190
local dropClear = clockDrop:notifyWaveCleared()
h:eq(dropClear.resumeAt, 205, "clock drop clamps to the high-water time")
clockState.now = 205
h:eq(clockDrop:update().spawned, true, "update after a clock drop resumes at the clamped time")

local invalid = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
h:eq(invalid:start(0 / 0).reason, "invalid_time", "start rejects NaN time")
h:eq(invalid:start(math.huge).reason, "invalid_time", "start rejects infinite time")
h:eq(invalid:start("10").reason, "invalid_time", "start rejects string time")
clockState.mode = "throw"
h:eq(invalid:start().reason, "invalid_time", "start fails closed on a throwing clock")
h:eq(invalid:getState().state, "idle", "failed start leaves the director idle")
clockState.mode = "nan"
h:eq(invalid:start().reason, "invalid_time", "start rejects a NaN clock reading")
clockState.mode = "inf"
h:eq(invalid:start().reason, "invalid_time", "start rejects an infinite clock reading")
clockState.mode = "ok"
h:eq(invalid:start(5).ok, true, "start works once the clock recovers")

clockState.mode = "throw"
h:eq(invalid:notifyWaveCleared().reason, "invalid_time", "notify fails closed on a throwing clock")
h:eq(invalid:getState().state, "active", "failed notify leaves the wave active")
h:eq(invalid:getState().waveIndex, 1, "failed notify leaves the wave index")
clockState.mode = "nan"
h:eq(invalid:notifyWaveCleared().reason, "invalid_time", "notify rejects a NaN clock")
clockState.mode = "ok"
h:eq(invalid:notifyWaveCleared(6).resumeAt, 11, "explicit time works while the clock is throwing")
clockState.mode = "throw"
h:eq(invalid:update().reason, "invalid_time", "update fails closed on a throwing clock")
h:eq(invalid:getState().state, "intermission", "failed update leaves the intermission in place")
h:eq(invalid:getState().waveIndex, 2, "failed update leaves the intermission wave index")
h:eq(invalid:update(0 / 0).reason, "invalid_time", "update rejects explicit NaN time")
h:eq(invalid:update(11).spawned, true, "explicit update succeeds while the clock is throwing")
clockState.mode = "ok"

clockState.now = 11
local fastWave3 = invalid:notifyWaveCleared()
h:eq(fastWave3.state, "active", "clock notify after the explicit update clears wave 2")
h:eq(fastWave3.waveIndex, 3, "zero intermission activates wave 3 immediately")
h:eq(fastWave3.spawns[1].enemyId, "boss", "zero intermission returns wave 3 spawns")

-- Snapshot and restore -------------------------------------------------------

local snapDirector = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
snapDirector:start(10)
local activeSnap = snapDirector:getSnapshot()
h:eq(activeSnap.version, 1, "snapshot version")
h:eq(activeSnap.state, "active", "snapshot stores active")
h:eq(activeSnap.waveIndex, 1, "snapshot stores the wave index")
h:eq(activeSnap.resumeAt, nil, "active snapshot has no resumeAt")
snapDirector:notifyWaveCleared(12)
local interSnap = snapDirector:getSnapshot()
h:eq(interSnap.state, "intermission", "snapshot stores intermission")
h:eq(interSnap.waveIndex, 2, "intermission snapshot stores the upcoming wave index")
h:eq(interSnap.resumeAt, 17, "intermission snapshot stores resumeAt")
h:eq(snapDirector:getSnapshot().resumeAt, 17, "snapshot is a plain state copy")

local restoredDirector = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
h:eq(restoredDirector:restore(interSnap), true, "intermission snapshot restores")
local restoredState = restoredDirector:getState()
h:eq(restoredState.state, "intermission", "restore recovers intermission")
h:eq(restoredState.waveIndex, 2, "restore recovers the wave index")
h:eq(restoredState.waveId, "wave2", "restore recovers the wave id")
h:eq(restoredState.resumeAt, 17, "restore recovers resumeAt")
h:eq(restoredDirector:update(16).spawned, false, "restored intermission still waits")
local restoredWave = restoredDirector:update(17)
h:eq(restoredWave.spawned, true, "restored intermission spawns at resumeAt")
h:eq(restoredWave.waveIndex, 2, "restored intermission spawns wave 2")
h:eq(restoredWave.spawns[1].count, 4, "restored spawns come from the definitions")

local stateSnapshots = {
    { "idle", 0, nil, nil },
    { "active", 1, nil, "wave1" },
    { "active", 4, nil, "wave4" },
    { "intermission", 2, 15, "wave2" },
    { "intermission", 4, 0, "wave4" },
    { "victory", 4, nil, "wave4" },
    { "defeat", 3, nil, "wave3" },
}
for _, case in ipairs(stateSnapshots) do
    local snap = { version = 1, state = case[1], waveIndex = case[2], resumeAt = case[3] }
    local target = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
    h:eq(target:restore(snap), true, "valid snapshot restores: " .. case[1] .. " " .. case[2])
    local state = target:getState()
    h:eq(state.state, case[1], "restored state: " .. case[1])
    h:eq(state.waveIndex, case[2], "restored waveIndex: " .. case[1])
    h:eq(state.waveId, case[4], "restored waveId: " .. case[1] .. " " .. case[2])
    if case[3] ~= nil then
        h:eq(state.resumeAt, case[3], "restored resumeAt is preserved")
    end
end

local restoredActive = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
restoredActive:restore({ version = 1, state = "active", waveIndex = 2, resumeAt = nil })
local restoredFail = restoredActive:fail()
h:eq(restoredFail.ok, true, "restored active state can fail")
h:eq(restoredFail.state, "defeat", "restored active failure reports defeat")
h:eq(restoredFail.waveIndex, 2, "restored active failure keeps its wave index")

local restoredFinal = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
restoredFinal:restore({ version = 1, state = "active", waveIndex = 4, resumeAt = nil })
h:eq(restoredFinal:notifyWaveCleared(0).state, "victory", "restored final wave can be cleared to victory")

-- restore resets the monotonic clock tracker
local tracker = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
tracker:start(500)
h:eq(tracker:restore({ version = 1, state = "intermission", waveIndex = 2, resumeAt = 50 }), true, "tracker test restore succeeds")
h:eq(tracker:update(40).spawned, false, "restore cleared lastTime, so an earlier time is not clamped upward")
h:eq(tracker:getState().state, "intermission", "tracker restore keeps waiting before resumeAt")
h:eq(tracker:update(50).spawned, true, "tracker restore spawns at resumeAt")

-- Corrupt snapshots never half-load.
local victim = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
victim:start(10)
victim:notifyWaveCleared(10)

local function expectRejected(snapshot, fragment, label)
    local ok, issues = victim:restore(snapshot)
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

local nilOk, nilIssues = victim:restore(nil)
h:eq(nilOk, false, "nil snapshot is rejected")
h:eq(nilIssues[1], "snapshot must be a table", "nil snapshot issue")
expectRejected("nope", "snapshot must be a table", "non-table snapshot")
expectRejected({ version = 2, state = "idle", waveIndex = 0 }, "unsupported snapshot version", "version 2")
expectRejected({ version = 1, state = "paused", waveIndex = 1 }, "invalid state", "unknown state")
expectRejected({ version = 1, state = 5, waveIndex = 1 }, "invalid state", "numeric state")
expectRejected({ version = 1, state = "idle", waveIndex = -1 }, "waveIndex must be a non-negative integer", "negative waveIndex")
expectRejected({ version = 1, state = "idle", waveIndex = 0.5 }, "waveIndex must be a non-negative integer", "fractional waveIndex")
expectRejected({ version = 1, state = "idle", waveIndex = "0" }, "waveIndex must be a non-negative integer", "string waveIndex")
expectRejected({ version = 1, state = "idle", waveIndex = 1 }, "idle state must have waveIndex 0", "idle with a wave index")
expectRejected({ version = 1, state = "active", waveIndex = 0 }, "active state needs waveIndex in 1..4", "active at wave 0")
expectRejected({ version = 1, state = "active", waveIndex = 5 }, "active state needs waveIndex in 1..4", "active past the last wave")
expectRejected({ version = 1, state = "defeat", waveIndex = 0 }, "defeat state needs waveIndex in 1..4", "defeat at wave 0")
expectRejected({ version = 1, state = "defeat", waveIndex = 5 }, "defeat state needs waveIndex in 1..4", "defeat past the last wave")
expectRejected(
    { version = 1, state = "intermission", waveIndex = 1, resumeAt = 10 },
    "intermission state needs waveIndex in 2..4",
    "intermission on wave 1"
)
expectRejected(
    { version = 1, state = "intermission", waveIndex = 5, resumeAt = 10 },
    "intermission state needs waveIndex in 2..4",
    "intermission past the last wave"
)
expectRejected(
    { version = 1, state = "victory", waveIndex = 3 },
    "victory state needs waveIndex equal to 4",
    "victory before the last wave"
)
expectRejected(
    { version = 1, state = "intermission", waveIndex = 2 },
    "intermission state needs a finite resumeAt",
    "intermission without resumeAt"
)
expectRejected(
    { version = 1, state = "intermission", waveIndex = 2, resumeAt = 0 / 0 },
    "intermission state needs a finite resumeAt",
    "intermission with NaN resumeAt"
)
expectRejected(
    { version = 1, state = "intermission", waveIndex = 2, resumeAt = math.huge },
    "intermission state needs a finite resumeAt",
    "intermission with infinite resumeAt"
)
expectRejected(
    { version = 1, state = "intermission", waveIndex = 2, resumeAt = "15" },
    "intermission state needs a finite resumeAt",
    "intermission with string resumeAt"
)
expectRejected({ version = 1, state = "idle", waveIndex = 0, resumeAt = 5 }, "resumeAt is only valid during intermission", "idle with resumeAt")
expectRejected({ version = 1, state = "active", waveIndex = 1, resumeAt = 5 }, "resumeAt is only valid during intermission", "active with resumeAt")
expectRejected({ version = 1, state = "victory", waveIndex = 4, resumeAt = 5 }, "resumeAt is only valid during intermission", "victory with resumeAt")

local combinedSnapshot = { version = 7, state = "active", waveIndex = 0, resumeAt = 5 }
local combinedOk, combinedIssues = victim:restore(combinedSnapshot)
h:eq(combinedOk, false, "combined snapshot problems are rejected")
h:eq(#combinedIssues, 3, "combined snapshot reports version, wave index, and resumeAt problems")

h:eq(victim:getState().state, "intermission", "rejected restores leave state untouched")
h:eq(victim:getState().waveIndex, 2, "rejected restores leave waveIndex untouched")
h:eq(victim:getState().resumeAt, 15, "rejected restores leave resumeAt untouched")
h:eq(victim:update(14).spawned, false, "victim still waits before its resumeAt")
h:eq(victim:update(15).spawned, true, "victim still spawns at its resumeAt")
h:eq(victim:getState().waveIndex, 2, "victim spawned the expected wave")

-- Default clock smoke check ---------------------------------------------------

local defaultClock = WaveDirector.new(makeWaves())
local defaultStarted = defaultClock:start()
h:eq(defaultStarted.ok, true, "default os.clock start succeeds in the Luau CLI")
h:eq(defaultStarted.state, "active", "default clock start is active")
local defaultClear = defaultClock:notifyWaveCleared()
h:eq(defaultClear.state, "intermission", "default clock notify enters intermission")
h:eq(type(defaultClear.resumeAt), "number", "default clock computes a numeric resumeAt")

-- destroy --------------------------------------------------------------------

local doomed = WaveDirector.new(makeWaves(), { defaultIntermission = 3, clock = clock })
doomed:start(0)
doomed:destroy()
h:eq(pcall(function()
    doomed:destroy()
end), true, "destroy is idempotent")
h:raises(function()
    doomed:start(0)
end, "has been destroyed", "start after destroy")
h:raises(function()
    doomed:notifyWaveCleared(0)
end, "has been destroyed", "notify after destroy")
h:raises(function()
    doomed:update(0)
end, "has been destroyed", "update after destroy")
h:raises(function()
    doomed:fail()
end, "has been destroyed", "fail after destroy")
h:raises(function()
    doomed:reset()
end, "has been destroyed", "reset after destroy")
h:raises(function()
    doomed:getState()
end, "has been destroyed", "getState after destroy")
h:raises(function()
    doomed:getSnapshot()
end, "has been destroyed", "getSnapshot after destroy")
h:raises(function()
    doomed:restore({ version = 1, state = "idle", waveIndex = 0 })
end, "has been destroyed", "restore after destroy")

h:finish()
