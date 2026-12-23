--!nocheck
-- QuestLog.luau
-- Server-authoritative quest state machine with event-driven objectives,
-- prerequisites, repeatable quests, idempotent completion, and strict
-- snapshot/restore.
--
-- local log = QuestLog.new({
--     intro = {
--         objectives = {
--             { id = "talk", event = "npc.talked", target = 1 },
--             { id = "ore", event = "item.gained.ore", target = 3 },
--         },
--     },
--     forge = {
--         prerequisites = { "intro" },
--         objectives = { { id = "lanterns", event = "quest.forge_lantern", target = 5 } },
--         repeatable = true,
--     },
-- })
--
-- local accepted = log:accept("intro")             -- { ok = true, ... }
-- local update = log:record("npc.talked", 1)       -- advances matching active objectives
-- local turnIn = log:turnIn("intro")               -- { ok = true, firstCompletion = true, ... }
--
-- Rules:
--   * Server only. The server calls record() from authoritative gameplay
--     events (kills, pickups, interactions) and grants rewards only when
--     turnIn() returns ok = true. This module does not talk to services.
--   * Statuses: locked (derived, no record) -> available -> active -> ready
--     -> completed. A repeatable quest returns to available after turnIn.
--   * accept() is the only way to start a quest; prerequisites must have
--     completedCount >= 1. Definitions may not contain prerequisite cycles.
--   * record() only advances active quests and caps progress at each target.
--     A quest becomes ready when every objective reaches its target.
--   * turnIn() transitions ready -> completed (or available for repeatable)
--     exactly once per completion, so callers can grant rewards on ok = true
--     without risking a double grant on retry/replay. firstCompletion marks
--     the first-ever completion of that quest.
--   * snapshots are validated atomically: a corrupt snapshot never half-loads.
--   * No Instance.new, services, or waits.

local QuestLog = {}
QuestLog.__index = QuestLog

local SNAPSHOT_VERSION = 1
local MAX_QUESTS = 512
local MAX_OBJECTIVES = 16
local MAX_PREREQUISITES = 32
local MAX_TARGET = 1000000
local MAX_ID_LENGTH = 64
local MAX_EVENT_LENGTH = 64

local VALID_STATUS = {
    available = true,
    active = true,
    ready = true,
    completed = true,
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

local function validateDefinitions(definitions)
    assert(type(definitions) == "table", "QuestLog definitions must be a table keyed by quest id")
    local defs = {}
    local order = {}
    local count = 0

    for questId, def in pairs(definitions) do
        count += 1
        assert(count <= MAX_QUESTS, "QuestLog definitions exceed " .. MAX_QUESTS)
        assert(
            type(questId) == "string" and questId ~= "" and #questId <= MAX_ID_LENGTH,
            "QuestLog quest id must be a non-empty string <= " .. MAX_ID_LENGTH .. " chars"
        )
        assert(type(def) == "table", "QuestLog definition for " .. questId .. " must be a table")
        assert(type(def.objectives) == "table", "QuestLog quest " .. questId .. " needs an objectives array")

        local objectiveCount = #def.objectives
        assert(
            objectiveCount >= 1 and objectiveCount <= MAX_OBJECTIVES,
            "QuestLog quest " .. questId .. " must have 1-" .. MAX_OBJECTIVES .. " objectives"
        )
        local objectives = {}
        local seenObjective = {}
        for index = 1, objectiveCount do
            local objective = def.objectives[index]
            assert(type(objective) == "table", "QuestLog objective " .. index .. " of " .. questId .. " must be a table")
            assert(
                type(objective.id) == "string" and objective.id ~= "" and #objective.id <= MAX_ID_LENGTH,
                "QuestLog objective id for " .. questId .. " must be a non-empty string <= " .. MAX_ID_LENGTH .. " chars"
            )
            assert(not seenObjective[objective.id], "QuestLog duplicate objective id " .. objective.id .. " in " .. questId)
            seenObjective[objective.id] = true
            assert(
                type(objective.event) == "string" and objective.event ~= "" and #objective.event <= MAX_EVENT_LENGTH,
                "QuestLog objective event for " .. objective.id .. " must be a non-empty string <= " .. MAX_EVENT_LENGTH .. " chars"
            )
            assert(
                isPositiveInteger(objective.target) and objective.target <= MAX_TARGET,
                "QuestLog objective target for " .. objective.id .. " must be a positive integer <= " .. MAX_TARGET
            )
            objectives[index] = { id = objective.id, event = objective.event, target = objective.target }
        end

        local prereqInput = def.prerequisites
        local prerequisites = {}
        if prereqInput ~= nil then
            assert(type(prereqInput) == "table", "QuestLog prerequisites for " .. questId .. " must be an array")
            assert(#prereqInput <= MAX_PREREQUISITES, "QuestLog quest " .. questId .. " has too many prerequisites")
            local seenPrereq = {}
            for index = 1, #prereqInput do
                local prereq = prereqInput[index]
                assert(type(prereq) == "string" and prereq ~= "", "QuestLog prerequisite " .. index .. " of " .. questId .. " must be a quest id")
                assert(prereq ~= questId, "QuestLog quest " .. questId .. " cannot require itself")
                assert(not seenPrereq[prereq], "QuestLog duplicate prerequisite " .. prereq .. " in " .. questId)
                seenPrereq[prereq] = true
                prerequisites[index] = prereq
            end
        end

        local repeatable = def.repeatable
        if repeatable == nil then
            repeatable = false
        end
        assert(type(repeatable) == "boolean", "QuestLog repeatable for " .. questId .. " must be a boolean")

        defs[questId] = {
            id = questId,
            objectives = objectives,
            prerequisites = prerequisites,
            repeatable = repeatable,
        }
        order[#order + 1] = questId
    end

    assert(count >= 1, "QuestLog definitions must contain at least one quest")
    table.sort(order)

    for index = 1, #order do
        local def = defs[order[index]]
        for prereqIndex = 1, #def.prerequisites do
            local prereq = def.prerequisites[prereqIndex]
            assert(defs[prereq] ~= nil, "QuestLog quest " .. def.id .. " requires unknown quest " .. prereq)
        end
    end

    local visiting = {}
    local visited = {}
    local function visit(questId)
        if visited[questId] then
            return false
        end
        if visiting[questId] then
            return true
        end
        visiting[questId] = true
        local def = defs[questId]
        for index = 1, #def.prerequisites do
            if visit(def.prerequisites[index]) then
                return true
            end
        end
        visiting[questId] = nil
        visited[questId] = true
        return false
    end

    for index = 1, #order do
        local questId = order[index]
        if not visited[questId] and visit(questId) then
            error("QuestLog prerequisite cycle involving " .. questId)
        end
    end

    return defs, order
end

function QuestLog.new(definitions, options)
    local defs, order = validateDefinitions(definitions)
    local opts = options or {}
    assert(type(opts) == "table", "QuestLog options must be a table")
    local onChanged = opts.onChanged
    if onChanged ~= nil then
        assert(type(onChanged) == "function", "QuestLog onChanged must be a function")
    end

    local self = setmetatable({}, QuestLog)
    self.defs = defs
    self.questOrder = order
    self.states = {}
    self.onChanged = onChanged
    self.destroyed = false
    return self
end

function QuestLog:_def(questId)
    local def = self.defs[questId]
    assert(def ~= nil, "QuestLog unknown quest id: " .. tostring(questId))
    return def
end

function QuestLog:_notify(kind, questId, detail)
    if self.onChanged == nil then
        return
    end
    local ok, err = pcall(self.onChanged, kind, questId, detail)
    if not ok then
        warn("QuestLog onChanged failed: " .. tostring(err))
    end
end

function QuestLog:_blankProgress(def)
    local progress = {}
    for index = 1, #def.objectives do
        progress[def.objectives[index].id] = 0
    end
    return progress
end

function QuestLog:_prereqsMet(questId, states)
    local def = self.defs[questId]
    local prereqs = def.prerequisites
    for index = 1, #prereqs do
        local record = states[prereqs[index]]
        if record == nil or record.completedCount < 1 then
            return false
        end
    end
    return true
end

function QuestLog:hasQuest(questId)
    assert(not self.destroyed, "QuestLog has been destroyed")
    return type(questId) == "string" and self.defs[questId] ~= nil
end

-- "locked" | "available" | "active" | "ready" | "completed"
function QuestLog:getStatus(questId)
    assert(not self.destroyed, "QuestLog has been destroyed")
    self:_def(questId)
    local record = self.states[questId]
    if record ~= nil then
        return record.status
    end
    if self:_prereqsMet(questId, self.states) then
        return "available"
    end
    return "locked"
end

-- Copy of one quest's state: { status, progress = { [objectiveId] = n }, completedCount }.
function QuestLog:getState(questId)
    assert(not self.destroyed, "QuestLog has been destroyed")
    local def = self:_def(questId)
    local record = self.states[questId]
    if record == nil then
        return {
            status = self:_prereqsMet(questId, self.states) and "available" or "locked",
            progress = self:_blankProgress(def),
            completedCount = 0,
        }
    end
    local progress = {}
    for index = 1, #def.objectives do
        local objective = def.objectives[index]
        progress[objective.id] = record.progress[objective.id] or 0
    end
    return {
        status = record.status,
        progress = progress,
        completedCount = record.completedCount,
    }
end

function QuestLog:getAvailable()
    assert(not self.destroyed, "QuestLog has been destroyed")
    local available = {}
    for index = 1, #self.questOrder do
        local questId = self.questOrder[index]
        if self:getStatus(questId) == "available" then
            available[#available + 1] = questId
        end
    end
    return available
end

-- Quests currently in progress: active or ready to turn in, in sorted order.
function QuestLog:getActive()
    assert(not self.destroyed, "QuestLog has been destroyed")
    local active = {}
    for index = 1, #self.questOrder do
        local questId = self.questOrder[index]
        local record = self.states[questId]
        if record ~= nil and (record.status == "active" or record.status == "ready") then
            active[#active + 1] = questId
        end
    end
    return active
end

-- Start a quest. Returns { ok = true, questId, status = "active" } or
-- { ok = false, reason = "locked" | "already_active" | "already_ready" | "already_completed" }.
function QuestLog:accept(questId)
    assert(not self.destroyed, "QuestLog has been destroyed")
    local def = self:_def(questId)
    local status = self:getStatus(questId)
    if status == "active" then
        return { ok = false, reason = "already_active" }
    end
    if status == "ready" then
        return { ok = false, reason = "already_ready" }
    end
    if status == "completed" then
        return { ok = false, reason = "already_completed" }
    end
    if status == "locked" then
        return { ok = false, reason = "locked" }
    end

    local record = self.states[questId]
    if record == nil then
        self.states[questId] = {
            status = "active",
            progress = self:_blankProgress(def),
            completedCount = 0,
        }
    else
        record.status = "active"
        record.progress = self:_blankProgress(def)
    end

    self:_notify("accept", questId, nil)
    return { ok = true, questId = questId, status = "active" }
end

-- Advance every active quest objective listening to `eventName` by `amount`
-- (default 1, positive integer). Returns:
--   { ok = true, changed = boolean,
--     updates = { { questId, objectiveId, progress, target }, ... },
--     ready = { questId, ... } }
-- Quests that hit their final target become ready; they do not auto-complete.
function QuestLog:record(eventName, amount)
    assert(not self.destroyed, "QuestLog has been destroyed")
    assert(
        type(eventName) == "string" and eventName ~= "" and #eventName <= MAX_EVENT_LENGTH,
        "QuestLog eventName must be a non-empty string <= " .. MAX_EVENT_LENGTH .. " chars"
    )
    if amount == nil then
        amount = 1
    end
    assert(isPositiveInteger(amount), "QuestLog amount must be a positive integer")

    local changed = false
    local updates = {}
    local ready = {}
    local changedQuests = {}

    for index = 1, #self.questOrder do
        local questId = self.questOrder[index]
        local record = self.states[questId]
        if record ~= nil and record.status == "active" then
            local def = self.defs[questId]
            local questTouched = false
            for objectiveIndex = 1, #def.objectives do
                local objective = def.objectives[objectiveIndex]
                local current = record.progress[objective.id] or 0
                if objective.event == eventName and current < objective.target then
                    local nextValue = current + amount
                    if nextValue > objective.target or nextValue < current then
                        nextValue = objective.target
                    end
                    record.progress[objective.id] = nextValue
                    updates[#updates + 1] = {
                        questId = questId,
                        objectiveId = objective.id,
                        progress = nextValue,
                        target = objective.target,
                    }
                    questTouched = true
                    changed = true
                end
            end

            if questTouched then
                changedQuests[#changedQuests + 1] = questId
                local allDone = true
                for objectiveIndex = 1, #def.objectives do
                    local objective = def.objectives[objectiveIndex]
                    if (record.progress[objective.id] or 0) < objective.target then
                        allDone = false
                        break
                    end
                end
                if allDone then
                    record.status = "ready"
                    ready[#ready + 1] = questId
                end
            end
        end
    end

    for index = 1, #changedQuests do
        self:_notify("progress", changedQuests[index], nil)
    end
    for index = 1, #ready do
        self:_notify("ready", ready[index], nil)
    end

    return { ok = true, changed = changed, updates = updates, ready = ready }
end

-- Complete a ready quest. The ready -> completed (or repeatable -> available)
-- transition happens once per completion, so callers may grant rewards on
-- ok = true without a second guard. Returns:
--   { ok = true, questId, firstCompletion, completedCount, repeatable, status }
-- or { ok = false, reason = "not_ready" | "already_completed" }.
function QuestLog:turnIn(questId)
    assert(not self.destroyed, "QuestLog has been destroyed")
    local def = self:_def(questId)
    local record = self.states[questId]
    if record == nil then
        return { ok = false, reason = "not_ready" }
    end
    if record.status == "completed" then
        return { ok = false, reason = "already_completed" }
    end
    if record.status ~= "ready" then
        return { ok = false, reason = "not_ready" }
    end

    record.completedCount += 1
    local firstCompletion = record.completedCount == 1
    local repeatable = def.repeatable
    if repeatable then
        record.status = "available"
        record.progress = self:_blankProgress(def)
    else
        record.status = "completed"
    end

    self:_notify("complete", questId, {
        firstCompletion = firstCompletion,
        completedCount = record.completedCount,
        repeatable = repeatable,
    })

    return {
        ok = true,
        questId = questId,
        firstCompletion = firstCompletion,
        completedCount = record.completedCount,
        repeatable = repeatable,
        status = record.status,
    }
end

-- Abandon an active quest: resets progress and returns it to available.
-- completedCount is preserved. Returns { ok = true, questId, status = "available" }
-- or { ok = false, reason = "not_active" }.
function QuestLog:abandon(questId)
    assert(not self.destroyed, "QuestLog has been destroyed")
    local def = self:_def(questId)
    local record = self.states[questId]
    if record == nil or record.status ~= "active" then
        return { ok = false, reason = "not_active" }
    end
    record.status = "available"
    record.progress = self:_blankProgress(def)
    self:_notify("abandon", questId, nil)
    return { ok = true, questId = questId, status = "available" }
end

-- Deep copy of all stored quest states. Quests with no record are omitted
-- (their locked/available status is derived from prerequisites).
function QuestLog:getSnapshot()
    assert(not self.destroyed, "QuestLog has been destroyed")
    local states = {}
    for index = 1, #self.questOrder do
        local questId = self.questOrder[index]
        local record = self.states[questId]
        if record ~= nil then
            local def = self.defs[questId]
            local progress = {}
            for objectiveIndex = 1, #def.objectives do
                local objective = def.objectives[objectiveIndex]
                progress[objective.id] = record.progress[objective.id] or 0
            end
            states[questId] = {
                status = record.status,
                progress = progress,
                completedCount = record.completedCount,
            }
        end
    end
    return {
        version = SNAPSHOT_VERSION,
        states = states,
    }
end

-- Strict restore. Validates the entire snapshot first and swaps state only if
-- every quest state is valid, so a corrupt snapshot never half-loads. Checks:
-- version, known quest ids, valid status, non-negative integer completedCount,
-- objective progress integers within 0..target, no unknown objectives, status
-- consistency (available => zero progress, active => not all at target,
-- ready/completed => all at target, repeatable quests never stored as completed,
-- non-repeatable active/ready => completedCount 0, non-repeatable completed =>
-- completedCount 1), and prerequisites satisfied.
-- Returns true, or false plus a list of issues. Does not fire onChanged.
function QuestLog:restore(snapshot)
    assert(not self.destroyed, "QuestLog has been destroyed")
    if type(snapshot) ~= "table" then
        return false, { "snapshot must be a table" }
    end
    local issues = {}
    if snapshot.version ~= SNAPSHOT_VERSION then
        issues[#issues + 1] = "unsupported snapshot version"
    end
    local states = snapshot.states
    if type(states) ~= "table" then
        issues[#issues + 1] = "states must be a table"
        return false, issues
    end

    local completedSet = {}
    for questId, record in pairs(states) do
        if
            type(questId) == "string"
            and self.defs[questId] ~= nil
            and type(record) == "table"
            and isNonNegativeInteger(record.completedCount)
            and record.completedCount >= 1
        then
            completedSet[questId] = true
        end
    end

    local tempStates = {}
    for questId, record in pairs(states) do
        local label = "quest " .. tostring(questId)
        local def = type(questId) == "string" and self.defs[questId] or nil
        if def == nil then
            issues[#issues + 1] = label .. ": unknown quest id"
        elseif type(record) ~= "table" then
            issues[#issues + 1] = label .. ": state must be a table"
        else
            local status = record.status
            local completedCount = record.completedCount
            local progress = record.progress
            local okRecord = true

            if type(status) ~= "string" or not VALID_STATUS[status] then
                issues[#issues + 1] = label .. ": invalid status"
                okRecord = false
            end
            if not isNonNegativeInteger(completedCount) then
                issues[#issues + 1] = label .. ": completedCount must be a non-negative integer"
                okRecord = false
            end
            if type(progress) ~= "table" then
                issues[#issues + 1] = label .. ": progress must be a table"
                okRecord = false
            end

            if okRecord then
                if status == "completed" and def.repeatable then
                    issues[#issues + 1] = label .. ": repeatable quests cannot be stored as completed"
                    okRecord = false
                elseif status == "completed" and completedCount < 1 then
                    issues[#issues + 1] = label .. ": completed quest needs completedCount >= 1"
                    okRecord = false
                elseif status == "available" and not def.repeatable and completedCount ~= 0 then
                    issues[#issues + 1] = label .. ": non-repeatable available quest needs completedCount 0"
                    okRecord = false
                end

                local prereqs = def.prerequisites
                for index = 1, #prereqs do
                    if not completedSet[prereqs[index]] then
                        issues[#issues + 1] = label .. ": prerequisite not completed: " .. prereqs[index]
                        okRecord = false
                        break
                    end
                end
            end

            if okRecord then
                local cleanProgress = {}
                local objectiveMap = {}
                local allZero = true
                local allTarget = true
                for index = 1, #def.objectives do
                    local objective = def.objectives[index]
                    objectiveMap[objective.id] = true
                    local value = progress[objective.id]
                    if not isNonNegativeInteger(value) or value > objective.target then
                        issues[#issues + 1] = label .. ": invalid progress for objective " .. objective.id
                        okRecord = false
                    else
                        cleanProgress[objective.id] = value
                        if value > 0 then
                            allZero = false
                        end
                        if value < objective.target then
                            allTarget = false
                        end
                    end
                end
                for key in pairs(progress) do
                    if objectiveMap[key] == nil then
                        issues[#issues + 1] = label .. ": unknown objective in progress: " .. tostring(key)
                        okRecord = false
                    end
                end

                if okRecord then
                    if status == "available" and not allZero then
                        issues[#issues + 1] = label .. ": available quest progress must be zero"
                        okRecord = false
                    elseif status == "active" and allTarget then
                        issues[#issues + 1] = label .. ": active quest cannot already have all objectives at target"
                        okRecord = false
                    elseif (status == "ready" or status == "completed") and not allTarget then
                        issues[#issues + 1] = label .. ": ready/completed quest must have all objectives at target"
                        okRecord = false
                    end
                end

                if okRecord and (status == "active" or status == "ready") and not def.repeatable and completedCount ~= 0 then
                    issues[#issues + 1] = label .. ": non-repeatable active/ready quest needs completedCount 0"
                    okRecord = false
                end
                if okRecord and status == "completed" and not def.repeatable and completedCount ~= 1 then
                    issues[#issues + 1] = label .. ": non-repeatable completed quest needs completedCount 1"
                    okRecord = false
                end

                if okRecord then
                    tempStates[questId] = {
                        status = status,
                        progress = cleanProgress,
                        completedCount = completedCount,
                    }
                end
            end
        end
    end

    if #issues > 0 then
        return false, issues
    end

    self.states = tempStates
    return true
end

function QuestLog:destroy()
    self.destroyed = true
    self.states = {}
    self.onChanged = nil
end

return QuestLog
