--!nocheck
-- WaveDirector.luau
-- Server-authoritative wave state machine for arenas, horde events, and boss
-- gauntlets: validated wave definitions, explicit intermission timing, victory
-- and defeat, reset, and strict snapshot/restore.
--
-- local director = WaveDirector.new({
--     { id = "wave1", spawns = { { enemyId = "grunt", count = 4 } } },
--     { id = "wave2", intermission = 5, spawns = {
--         { enemyId = "grunt", count = 4 },
--         { enemyId = "brute", count = 1 },
--     } },
-- }, { defaultIntermission = 3 })
--
-- local started = director:start()          -- { ok = true, state = "active", waveIndex = 1, spawns = { ... } }
-- local cleared = director:notifyWaveCleared() -- advances to intermission or victory (or next wave if intermission <= 0)
-- local tick = director:update()            -- call every Heartbeat; returns spawn copies when intermission ends
--
-- Rules:
--   * Server only. The server spawns enemies from the returned spawn copies,
--     tracks alive enemies itself, and calls notifyWaveCleared() only when it
--     has confirmed the wave is actually cleared. This module does not spawn
--     or track enemies, talk to services, or use remotes.
--   * States: idle -> active <-> intermission -> victory | defeat.
--     notifyWaveCleared() is valid only while active. fail() is valid while
--     active or intermission. reset() returns to idle from any state.
--   * Intermission belongs to the wave that comes next (wave.intermission or
--     defaultIntermission). A zero intermission advances immediately inside
--     notifyWaveCleared() and includes the next wave's spawn copies.
--   * `update(now)` advances intermission -> active when now >= resumeAt and
--     returns fresh copies of the wave's spawns. `now` defaults to the injected
--     clock. Time is clamped monotonic via lastTime so a clock rollback can
--     never end an intermission early. Invalid or throwing clock readings fail
--     closed without changing state.
--   * The default clock is os.clock, which is process-local: a saved resumeAt
--     is only meaningful within the same server process. For cross-server
--     persistence inject an epoch clock (for example workspace:GetServerTimeNow)
--     and store resumeAt as an epoch timestamp.
--   * Snapshots are validated atomically: a corrupt snapshot never half-loads.
--   * No Instance.new, services, or waits.

local WaveDirector = {}
WaveDirector.__index = WaveDirector

local SNAPSHOT_VERSION = 1
local MAX_WAVES = 128
local MAX_SPAWN_ENTRIES = 32
local MAX_WAVE_TOTAL = 1000
local MAX_ID_LENGTH = 64
local MAX_INTERMISSION = 3600

local VALID_STATE = {
    idle = true,
    active = true,
    intermission = true,
    victory = true,
    defeat = true,
}

local function isFiniteNumber(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isPositiveInteger(value)
    return isFiniteNumber(value) and value >= 1 and math.floor(value) == value
end

local function isNonNegativeInteger(value)
    return isFiniteNumber(value) and value >= 0 and math.floor(value) == value
end

local function validateWaves(waves)
    assert(type(waves) == "table", "WaveDirector waves must be an array")
    local count = #waves
    assert(count >= 1 and count <= MAX_WAVES, "WaveDirector needs 1-" .. MAX_WAVES .. " waves")

    local defs = {}
    local seenIds = {}
    for index = 1, count do
        local wave = waves[index]
        local label = "WaveDirector wave " .. index
        assert(type(wave) == "table", label .. " must be a table")
        assert(
            type(wave.id) == "string" and wave.id ~= "" and #wave.id <= MAX_ID_LENGTH,
            label .. " id must be a non-empty string <= " .. MAX_ID_LENGTH .. " chars"
        )
        assert(not seenIds[wave.id], "WaveDirector duplicate wave id " .. wave.id)
        seenIds[wave.id] = true

        assert(type(wave.spawns) == "table", label .. " needs a spawns array")
        local spawnCount = #wave.spawns
        assert(spawnCount >= 1 and spawnCount <= MAX_SPAWN_ENTRIES, label .. " needs 1-" .. MAX_SPAWN_ENTRIES .. " spawn entries")

        local spawns = {}
        local total = 0
        for spawnIndex = 1, spawnCount do
            local spawn = wave.spawns[spawnIndex]
            local spawnLabel = label .. " spawn " .. spawnIndex
            assert(type(spawn) == "table", spawnLabel .. " must be a table")
            assert(
                type(spawn.enemyId) == "string" and spawn.enemyId ~= "" and #spawn.enemyId <= MAX_ID_LENGTH,
                spawnLabel .. " enemyId must be a non-empty string <= " .. MAX_ID_LENGTH .. " chars"
            )
            assert(
                isPositiveInteger(spawn.count) and spawn.count <= MAX_WAVE_TOTAL,
                spawnLabel .. " count must be a positive integer <= " .. MAX_WAVE_TOTAL
            )
            total += spawn.count
            assert(total <= MAX_WAVE_TOTAL, label .. " total enemies exceed " .. MAX_WAVE_TOTAL)
            spawns[spawnIndex] = { enemyId = spawn.enemyId, count = spawn.count }
        end

        local intermission = wave.intermission
        if intermission ~= nil then
            assert(
                isFiniteNumber(intermission) and intermission >= 0 and intermission <= MAX_INTERMISSION,
                label .. " intermission must be a finite number in 0.." .. MAX_INTERMISSION
            )
        end

        defs[index] = {
            id = wave.id,
            spawns = spawns,
            intermission = intermission,
        }
    end

    return defs
end

function WaveDirector.new(waves, options)
    local defs = validateWaves(waves)
    local opts = options or {}
    assert(type(opts) == "table", "WaveDirector options must be a table")

    local defaultIntermission = opts.defaultIntermission
    if defaultIntermission == nil then
        defaultIntermission = 3
    end
    assert(
        isFiniteNumber(defaultIntermission) and defaultIntermission >= 0 and defaultIntermission <= MAX_INTERMISSION,
        "WaveDirector defaultIntermission must be a finite number in 0.." .. MAX_INTERMISSION
    )

    local clock = opts.clock
    if clock == nil then
        clock = function()
            return os.clock()
        end
    end
    assert(type(clock) == "function", "WaveDirector clock must be a function")

    local self = setmetatable({}, WaveDirector)
    self.waves = defs
    self.totalWaves = #defs
    self.defaultIntermission = defaultIntermission
    self.clock = clock
    self.state = "idle"
    self.waveIndex = 0
    self.resumeAt = nil
    self.lastTime = nil
    self.destroyed = false
    return self
end

-- Read an explicit timestamp when given, otherwise the injected clock. Any
-- error or non-finite value returns nil so the caller can fail closed.
function WaveDirector:_readTime(now)
    if now ~= nil then
        if isFiniteNumber(now) then
            return now
        end
        return nil
    end
    local ok, value = pcall(self.clock)
    if not ok or not isFiniteNumber(value) then
        return nil
    end
    return value
end

function WaveDirector:_clampTime(now)
    local effective = now
    if self.lastTime ~= nil and effective < self.lastTime then
        effective = self.lastTime
    end
    self.lastTime = effective
    return effective
end

function WaveDirector:_copySpawns(index)
    local source = self.waves[index].spawns
    local copy = {}
    for spawnIndex = 1, #source do
        local spawn = source[spawnIndex]
        copy[spawnIndex] = { enemyId = spawn.enemyId, count = spawn.count }
    end
    return copy
end

function WaveDirector:_intermissionFor(index)
    local custom = self.waves[index].intermission
    if custom ~= nil then
        return custom
    end
    return self.defaultIntermission
end

-- Begin wave 1 from idle. Returns
--   { ok = true, state = "active", waveIndex = 1, spawns = { { enemyId, count }, ... } }
-- or { ok = false, reason = "already_started" | "invalid_time" }.
function WaveDirector:start(now)
    assert(not self.destroyed, "WaveDirector has been destroyed")
    if self.state ~= "idle" then
        return { ok = false, reason = "already_started" }
    end
    local time = self:_readTime(now)
    if time == nil then
        return { ok = false, reason = "invalid_time" }
    end

    self.lastTime = time
    self.state = "active"
    self.waveIndex = 1
    self.resumeAt = nil
    return {
        ok = true,
        state = "active",
        waveIndex = 1,
        spawns = self:_copySpawns(1),
    }
end

-- Report that the current wave is fully cleared. Valid only while active.
-- Returns one of:
--   { ok = true, state = "victory", waveIndex = totalWaves }
--   { ok = true, state = "intermission", waveIndex = nextIndex, resumeAt = time }
--   { ok = true, state = "active", waveIndex = nextIndex, spawns = { ... } }  (zero intermission)
-- or { ok = false, reason = "not_active" | "invalid_time" }.
function WaveDirector:notifyWaveCleared(now)
    assert(not self.destroyed, "WaveDirector has been destroyed")
    if self.state ~= "active" then
        return { ok = false, reason = "not_active" }
    end
    local time = self:_readTime(now)
    if time == nil then
        return { ok = false, reason = "invalid_time" }
    end
    time = self:_clampTime(time)

    if self.waveIndex >= self.totalWaves then
        self.state = "victory"
        self.resumeAt = nil
        return { ok = true, state = "victory", waveIndex = self.totalWaves }
    end

    local nextIndex = self.waveIndex + 1
    self.waveIndex = nextIndex
    local delay = self:_intermissionFor(nextIndex)
    if delay <= 0 then
        self.state = "active"
        self.resumeAt = nil
        return {
            ok = true,
            state = "active",
            waveIndex = nextIndex,
            spawns = self:_copySpawns(nextIndex),
        }
    end

    local resumeAt = time + delay
    if not isFiniteNumber(resumeAt) then
        -- Should be unreachable with bounded inputs; fail closed without
        -- leaving a half-applied intermission.
        self.waveIndex = nextIndex - 1
        return { ok = false, reason = "invalid_time" }
    end
    self.state = "intermission"
    self.resumeAt = resumeAt
    return {
        ok = true,
        state = "intermission",
        waveIndex = nextIndex,
        resumeAt = resumeAt,
    }
end

-- Advance an intermission to the next wave once its timer has elapsed.
-- `now` defaults to the injected clock. Call every Heartbeat (or on a timer).
-- Returns
--   { ok = true, spawned = false, state = currentState, waveIndex = currentIndex }
-- or, when an intermission ends,
--   { ok = true, spawned = true, state = "active", waveIndex = nextIndex, spawns = { ... } }
-- or { ok = false, reason = "invalid_time" } without changing state.
function WaveDirector:update(now)
    assert(not self.destroyed, "WaveDirector has been destroyed")
    if self.state ~= "intermission" then
        return {
            ok = true,
            spawned = false,
            state = self.state,
            waveIndex = self.waveIndex,
        }
    end
    local time = self:_readTime(now)
    if time == nil then
        return { ok = false, reason = "invalid_time" }
    end
    time = self:_clampTime(time)

    if time < self.resumeAt then
        return {
            ok = true,
            spawned = false,
            state = "intermission",
            waveIndex = self.waveIndex,
        }
    end

    self.state = "active"
    self.resumeAt = nil
    return {
        ok = true,
        spawned = true,
        state = "active",
        waveIndex = self.waveIndex,
        spawns = self:_copySpawns(self.waveIndex),
    }
end

-- End the run in defeat. Valid while active or during an intermission.
-- Returns { ok = true, state = "defeat", waveIndex } or
-- { ok = false, reason = "not_running" }.
function WaveDirector:fail()
    assert(not self.destroyed, "WaveDirector has been destroyed")
    if self.state ~= "active" and self.state ~= "intermission" then
        return { ok = false, reason = "not_running" }
    end
    self.state = "defeat"
    self.resumeAt = nil
    return { ok = true, state = "defeat", waveIndex = self.waveIndex }
end

-- Return to idle from any state so the run can be restarted with start().
function WaveDirector:reset()
    assert(not self.destroyed, "WaveDirector has been destroyed")
    self.state = "idle"
    self.waveIndex = 0
    self.resumeAt = nil
    self.lastTime = nil
    return { ok = true, state = "idle" }
end

-- Copy of the current director state. `waveId` is the current wave while
-- active, or the upcoming wave during intermission.
function WaveDirector:getState()
    assert(not self.destroyed, "WaveDirector has been destroyed")
    local waveId = nil
    if self.waveIndex >= 1 and self.waveIndex <= self.totalWaves then
        waveId = self.waves[self.waveIndex].id
    end
    return {
        state = self.state,
        waveIndex = self.waveIndex,
        totalWaves = self.totalWaves,
        waveId = waveId,
        resumeAt = self.resumeAt,
    }
end

-- Deep copy of the state needed to resume a run. The monotonic clock tracker
-- is intentionally not stored.
function WaveDirector:getSnapshot()
    assert(not self.destroyed, "WaveDirector has been destroyed")
    return {
        version = SNAPSHOT_VERSION,
        state = self.state,
        waveIndex = self.waveIndex,
        resumeAt = self.resumeAt,
    }
end

-- Strict restore. Validates the whole snapshot first and swaps state only if
-- every field is valid: version, known state, wave index consistent with that
-- state (idle 0; active 1..totalWaves; intermission 2..totalWaves because it
-- always belongs to the upcoming wave; victory exactly totalWaves; defeat in
-- 1..totalWaves), and resumeAt present and finite only for intermission.
-- Returns true, or false plus a list of issues. Resets the clock tracker.
function WaveDirector:restore(snapshot)
    assert(not self.destroyed, "WaveDirector has been destroyed")
    if type(snapshot) ~= "table" then
        return false, { "snapshot must be a table" }
    end

    local issues = {}
    if snapshot.version ~= SNAPSHOT_VERSION then
        issues[#issues + 1] = "unsupported snapshot version"
    end

    local state = snapshot.state
    if type(state) ~= "string" or not VALID_STATE[state] then
        issues[#issues + 1] = "invalid state"
        return false, issues
    end

    local waveIndex = snapshot.waveIndex
    if not isNonNegativeInteger(waveIndex) then
        issues[#issues + 1] = "waveIndex must be a non-negative integer"
    else
        if state == "idle" and waveIndex ~= 0 then
            issues[#issues + 1] = "idle state must have waveIndex 0"
        elseif (state == "active" or state == "defeat") and (waveIndex < 1 or waveIndex > self.totalWaves) then
            issues[#issues + 1] = state .. " state needs waveIndex in 1.." .. self.totalWaves
        elseif state == "intermission" and (waveIndex < 2 or waveIndex > self.totalWaves) then
            issues[#issues + 1] = "intermission state needs waveIndex in 2.." .. self.totalWaves
        elseif state == "victory" and waveIndex ~= self.totalWaves then
            issues[#issues + 1] = "victory state needs waveIndex equal to " .. self.totalWaves
        end
    end

    local resumeAt = snapshot.resumeAt
    if state == "intermission" then
        if not isFiniteNumber(resumeAt) then
            issues[#issues + 1] = "intermission state needs a finite resumeAt"
        end
    elseif resumeAt ~= nil then
        issues[#issues + 1] = "resumeAt is only valid during intermission"
    end

    if #issues > 0 then
        return false, issues
    end

    self.state = state
    self.waveIndex = waveIndex
    if state == "intermission" then
        self.resumeAt = resumeAt
    else
        self.resumeAt = nil
    end
    self.lastTime = nil
    return true
end

function WaveDirector:destroy()
    self.destroyed = true
    self.state = "idle"
    self.waveIndex = 0
    self.resumeAt = nil
    self.lastTime = nil
    self.waves = {}
    self.totalWaves = 0
end

return WaveDirector
