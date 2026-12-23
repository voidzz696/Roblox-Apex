--!nocheck
-- tests/QuestLog.spec.luau
-- Runtime contract checks for patterns/QuestLog.luau: definition validation
-- (including prerequisite cycles), locked/available/active/ready/completed
-- transitions, clamped event progress, repeatable turn-in, abandon, change
-- notifications, and strict snapshot/restore.

local Harness = require("./harness")
local QuestLog = require("../patterns/QuestLog")

local h = Harness.new("QuestLog")

local questWarnings = {}
getfenv(QuestLog.new).warn = function(message)
    questWarnings[#questWarnings + 1] = tostring(message)
end

local function makeDefs()
    return {
        intro = {
            objectives = {
                { id = "talk", event = "npc.talked", target = 1 },
                { id = "ore", event = "item.gained.ore", target = 3 },
            },
        },
        forge = {
            prerequisites = { "intro" },
            objectives = { { id = "lanterns", event = "quest.forge_lantern", target = 2 } },
            repeatable = true,
        },
        arena = {
            prerequisites = { "intro", "forge" },
            objectives = { { id = "duel", event = "arena.won", target = 2 } },
            repeatable = true,
        },
        finale = {
            prerequisites = { "arena" },
            objectives = { { id = "boss", event = "boss.killed", target = 1 } },
        },
    }
end

local function single(objective, extra)
    local def = { objectives = { objective } }
    for key, value in pairs(extra or {}) do
        def[key] = value
    end
    return { q = def }
end

local function cloneSnapshot(snapshot)
    local states = {}
    for questId, record in pairs(snapshot.states) do
        local progress = {}
        for key, value in pairs(record.progress) do
            progress[key] = value
        end
        states[questId] = {
            status = record.status,
            progress = progress,
            completedCount = record.completedCount,
        }
    end
    return { version = snapshot.version, states = states }
end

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

-- Definition and option validation --------------------------------------------

h:raises(function()
    QuestLog.new(nil)
end, "definitions must be a table", "definitions table required")
h:raises(function()
    QuestLog.new({})
end, "at least one quest", "at least one quest required")
h:raises(function()
    QuestLog.new({ [""] = { objectives = { { id = "a", event = "e", target = 1 } } } })
end, "quest id must be a non-empty string", "empty quest id")
h:raises(function()
    QuestLog.new({ [string.rep("q", 65)] = { objectives = { { id = "a", event = "e", target = 1 } } } })
end, "quest id must be a non-empty string", "quest id over 64 characters")
h:raises(function()
    QuestLog.new({ q = "not a table" })
end, "must be a table", "definition must be a table")
h:raises(function()
    QuestLog.new({ q = {} })
end, "needs an objectives array", "objectives required")
h:raises(function()
    QuestLog.new({ q = { objectives = {} } })
end, "must have 1-16 objectives", "at least one objective")
h:raises(function()
    local objectives = {}
    for index = 1, 17 do
        objectives[index] = { id = "o" .. index, event = "e", target = 1 }
    end
    QuestLog.new({ q = { objectives = objectives } })
end, "must have 1-16 objectives", "more than 16 objectives")
h:raises(function()
    QuestLog.new({ q = { objectives = { "nope" } } })
end, "objective 1 of q must be a table", "objective must be a table")
h:raises(function()
    QuestLog.new(single({ id = "", event = "e", target = 1 }))
end, "objective id for q must be a non-empty string", "empty objective id")
h:raises(function()
    QuestLog.new(single({ id = string.rep("o", 65), event = "e", target = 1 }))
end, "objective id for q must be a non-empty string", "objective id over 64 characters")
h:raises(function()
    QuestLog.new(single({ id = "a", event = "e", target = 1 }, {
        objectives = {
            { id = "a", event = "e", target = 1 },
            { id = "a", event = "other", target = 1 },
        },
    }))
end, "duplicate objective id a", "duplicate objective id")
h:raises(function()
    QuestLog.new(single({ id = "a", event = "", target = 1 }))
end, "objective event for a must be a non-empty string", "empty objective event")
h:raises(function()
    QuestLog.new(single({ id = "a", event = string.rep("e", 65), target = 1 }))
end, "objective event for a must be a non-empty string", "objective event over 64 characters")
h:raises(function()
    QuestLog.new(single({ id = "a", event = "e", target = 0 }))
end, "target for a must be a positive integer", "zero target")
h:raises(function()
    QuestLog.new(single({ id = "a", event = "e", target = 1.5 }))
end, "target for a must be a positive integer", "fractional target")
h:raises(function()
    QuestLog.new(single({ id = "a", event = "e", target = 1000001 }))
end, "target for a must be a positive integer", "target above 1e6")
h:raises(function()
    QuestLog.new(single({ id = "a", event = "e", target = 1 }, { prerequisites = "intro" }))
end, "prerequisites for q must be an array", "prerequisites must be an array")
h:raises(function()
    local prerequisites = {}
    for index = 1, 33 do
        prerequisites[index] = "p" .. index
    end
    QuestLog.new(single({ id = "a", event = "e", target = 1 }, { prerequisites = prerequisites }))
end, "has too many prerequisites", "more than 32 prerequisites")
h:raises(function()
    QuestLog.new(single({ id = "a", event = "e", target = 1 }, { prerequisites = { "" } }))
end, "must be a quest id", "empty prerequisite")
h:raises(function()
    QuestLog.new(single({ id = "a", event = "e", target = 1 }, { prerequisites = { "q" } }))
end, "cannot require itself", "self prerequisite")
h:raises(function()
    QuestLog.new({
        a = { objectives = { { id = "a", event = "e", target = 1 } } },
        b = { objectives = { { id = "b", event = "e", target = 1 } }, prerequisites = { "a", "a" } },
    })
end, "duplicate prerequisite a", "duplicate prerequisite")
h:raises(function()
    QuestLog.new(single({ id = "a", event = "e", target = 1 }, { prerequisites = { "ghost" } }))
end, "requires unknown quest ghost", "unknown prerequisite")
h:raises(function()
    QuestLog.new(single({ id = "a", event = "e", target = 1 }, { repeatable = "yes" }))
end, "repeatable for q must be a boolean", "repeatable must be boolean")
h:raises(function()
    QuestLog.new({
        a = { objectives = { { id = "a", event = "e", target = 1 } }, prerequisites = { "b" } },
        b = { objectives = { { id = "b", event = "e", target = 1 } }, prerequisites = { "a" } },
    })
end, "prerequisite cycle involving", "two-quest cycle")
h:raises(function()
    QuestLog.new({
        a = { objectives = { { id = "a", event = "e", target = 1 } }, prerequisites = { "c" } },
        b = { objectives = { { id = "b", event = "e", target = 1 } }, prerequisites = { "a" } },
        c = { objectives = { { id = "c", event = "e", target = 1 } }, prerequisites = { "b" } },
    })
end, "prerequisite cycle involving", "three-quest cycle")

local maxDefs = {}
for index = 1, 512 do
    maxDefs["quest" .. index] = { objectives = { { id = "o", event = "e", target = 1 } } }
end
h:eq(QuestLog.new(maxDefs):hasQuest("quest512"), true, "512 quests are accepted")
maxDefs["quest513"] = { objectives = { { id = "o", event = "e", target = 1 } } }
h:raises(function()
    QuestLog.new(maxDefs)
end, "exceed 512", "more than 512 quests")

local wideObjectives = {}
for index = 1, 16 do
    wideObjectives[index] = { id = "o" .. index, event = "e" .. index, target = index }
end
h:eq(
    QuestLog.new(single(nil, { objectives = wideObjectives })):hasQuest("q"),
    true,
    "16 objectives are accepted"
)
h:raises(function()
    QuestLog.new(makeDefs(), "nope")
end, "options must be a table", "options must be a table")
h:raises(function()
    QuestLog.new(makeDefs(), { onChanged = 5 })
end, "onChanged must be a function", "onChanged must be callable")

local diamond = {
    root = { objectives = { { id = "r", event = "e", target = 1 } } },
    left = { prerequisites = { "root" }, objectives = { { id = "l", event = "e", target = 1 } } },
    right = { prerequisites = { "root" }, objectives = { { id = "r2", event = "e", target = 1 } } },
    leaf = { prerequisites = { "left", "right" }, objectives = { { id = "f", event = "e", target = 1 } } },
}
h:eq(QuestLog.new(diamond):hasQuest("leaf"), true, "shared prerequisites without a cycle are accepted")

-- Status flow ----------------------------------------------------------------

local log = QuestLog.new(makeDefs())
h:eq(log:hasQuest("intro"), true, "hasQuest finds a defined quest")
h:eq(log:hasQuest("nope"), false, "hasQuest rejects an unknown quest")
h:eq(log:hasQuest(5), false, "hasQuest rejects a non-string id")
h:eq(log:hasQuest(nil), false, "hasQuest rejects nil")
h:eq(log:getStatus("intro"), "available", "a quest with no prerequisites starts available")
h:eq(log:getStatus("forge"), "locked", "a quest with an incomplete prerequisite is locked")
h:raises(function()
    log:getStatus("nope")
end, "unknown quest id: nope", "getStatus of unknown quest")
h:raises(function()
    log:getStatus(5)
end, "unknown quest id: 5", "getStatus of non-string id")
h:raises(function()
    log:getState("nope")
end, "unknown quest id: nope", "getState of unknown quest")

local initialState = log:getState("intro")
h:eq(initialState.status, "available", "getState derives available")
h:eq(initialState.completedCount, 0, "getState starts completedCount at zero")
h:eq(initialState.progress.talk, 0, "getState reports zero progress for talk")
h:eq(initialState.progress.ore, 0, "getState reports zero progress for ore")
initialState.progress.talk = 99
initialState.status = "completed"
h:eq(log:getState("intro").progress.talk, 0, "getState returns a copy of progress")
h:eq(log:getStatus("intro"), "available", "mutating getState output does not change status")

local lockedState = log:getState("forge")
h:eq(lockedState.status, "locked", "getState derives locked")
h:eq(lockedState.progress.lanterns, 0, "locked state still lists objective progress")

local availableList = log:getAvailable()
h:eq(#availableList, 1, "only intro is available at the start")
h:eq(availableList[1], "intro", "getAvailable names intro")
h:eq(#log:getActive(), 0, "nothing is active at the start")
h:eq(log:accept("forge").reason, "locked", "a locked quest cannot be accepted")
h:eq(log:turnIn("intro").reason, "not_ready", "an available quest cannot be turned in")
h:eq(log:abandon("intro").reason, "not_active", "an available quest cannot be abandoned")
h:eq(log:abandon("forge").reason, "not_active", "a locked quest cannot be abandoned")

local accepted = log:accept("intro")
h:eq(accepted.ok, true, "accept succeeds")
h:eq(accepted.questId, "intro", "accept echoes the quest id")
h:eq(accepted.status, "active", "accept reports active")
h:eq(log:getStatus("intro"), "active", "accepted quest is active")
h:eq(log:accept("intro").reason, "already_active", "a quest cannot be accepted twice while active")
local activeList = log:getActive()
h:eq(#activeList, 1, "one active quest")
h:eq(activeList[1], "intro", "getActive lists intro")
h:eq(#log:getAvailable(), 0, "an active quest is not available")
h:eq(log:turnIn("intro").reason, "not_ready", "an active quest cannot be turned in yet")

local firstRecord = log:record("npc.talked")
h:eq(firstRecord.ok, true, "record succeeds")
h:eq(firstRecord.changed, true, "matching event marks changed")
h:eq(#firstRecord.updates, 1, "one objective advanced")
h:eq(firstRecord.updates[1].questId, "intro", "update names the quest")
h:eq(firstRecord.updates[1].objectiveId, "talk", "update names the objective")
h:eq(firstRecord.updates[1].progress, 1, "default amount advances by one")
h:eq(firstRecord.updates[1].target, 1, "update reports the target")
h:eq(#firstRecord.ready, 0, "quest is not ready while ore is incomplete")
h:eq(log:getState("intro").progress.talk, 1, "state stores talk progress")

local repeatTalk = log:record("npc.talked")
h:eq(repeatTalk.changed, false, "progress at target does not change")
h:eq(#repeatTalk.updates, 0, "no updates once an objective is capped")
h:eq(#repeatTalk.ready, 0, "no ready entries on a no-op record")
h:eq(log:getState("intro").progress.talk, 1, "progress never exceeds its target")

local orePartial = log:record("item.gained.ore", 2)
h:eq(orePartial.changed, true, "partial ore progress changes")
h:eq(orePartial.updates[1].objectiveId, "ore", "ore objective advanced")
h:eq(orePartial.updates[1].progress, 2, "ore progress adds the amount")
h:eq(#orePartial.ready, 0, "two of three ore is not ready")
h:eq(log:getStatus("intro"), "active", "quest stays active until every objective is done")

local oreDone = log:record("item.gained.ore", 5)
h:eq(oreDone.changed, true, "over-target amount still changes progress")
h:eq(oreDone.updates[1].progress, 3, "progress clamps to the target")
h:eq(#oreDone.ready, 1, "final objective readies the quest")
h:eq(oreDone.ready[1], "intro", "ready list names intro")
h:eq(log:getStatus("intro"), "ready", "quest status becomes ready")
h:eq(log:getActive()[1], "intro", "ready quests still count as active work")
h:eq(log:accept("intro").reason, "already_ready", "a ready quest cannot be accepted")

local cappedAgain = log:record("item.gained.ore", 1)
h:eq(cappedAgain.changed, false, "a ready quest ignores more progress events")
h:eq(#cappedAgain.updates, 0, "ready quest produces no updates")
h:eq(log:getStatus("intro"), "ready", "status stays ready")

local turnIn = log:turnIn("intro")
h:eq(turnIn.ok, true, "turnIn succeeds on a ready quest")
h:eq(turnIn.questId, "intro", "turnIn echoes the quest id")
h:eq(turnIn.firstCompletion, true, "first completion is flagged")
h:eq(turnIn.completedCount, 1, "completedCount increments to one")
h:eq(turnIn.repeatable, false, "intro is not repeatable")
h:eq(turnIn.status, "completed", "non-repeatable quest completes")
h:eq(log:getStatus("intro"), "completed", "status stays completed")
h:eq(log:turnIn("intro").reason, "already_completed", "turnIn is idempotent against double grants")
h:eq(log:accept("intro").reason, "already_completed", "a completed quest cannot be accepted")
h:eq(#log:getActive(), 0, "completed quest leaves the active list")
h:eq(log:getState("intro").completedCount, 1, "state stores completedCount")
h:eq(log:getState("intro").progress.ore, 3, "completed state keeps final progress")

-- Repeatable quests and unlock chains ------------------------------------------

h:eq(log:getStatus("forge"), "available", "completing intro unlocks forge")
h:eq(log:getStatus("arena"), "locked", "arena still needs forge completion")
h:eq(log:getStatus("finale"), "locked", "finale is still locked")
local secondAvailable = log:getAvailable()
h:eq(#secondAvailable, 1, "only forge is available now")
h:eq(secondAvailable[1], "forge", "getAvailable names forge")

h:eq(log:accept("forge").ok, true, "repeatable quest accepts")
h:eq(log:record("quest.forge_lantern", 2).ready[1], "forge", "forge becomes ready")
local forgeTurnIn = log:turnIn("forge")
h:eq(forgeTurnIn.ok, true, "repeatable turnIn succeeds")
h:eq(forgeTurnIn.repeatable, true, "turnIn reports repeatable")
h:eq(forgeTurnIn.status, "available", "repeatable quest returns to available")
h:eq(forgeTurnIn.firstCompletion, true, "first repeatable completion is flagged")
h:eq(forgeTurnIn.completedCount, 1, "repeatable count starts at one")
h:eq(log:getStatus("forge"), "available", "repeatable quest is available again")
h:eq(log:getState("forge").progress.lanterns, 0, "repeatable progress resets")
h:eq(log:getState("forge").completedCount, 1, "repeatable count persists")
h:eq(log:accept("forge").ok, true, "repeatable quest can be accepted again")
h:eq(log:record("quest.forge_lantern", 2).ready[1], "forge", "second run becomes ready")
local forgeSecond = log:turnIn("forge")
h:eq(forgeSecond.ok, true, "second repeatable turnIn succeeds")
h:eq(forgeSecond.firstCompletion, false, "second completion is not the first")
h:eq(forgeSecond.completedCount, 2, "repeatable completedCount increments")
h:eq(forgeSecond.status, "available", "second turnIn returns to available")

h:eq(log:accept("forge").ok, true, "third run starts")
h:eq(log:record("quest.forge_lantern", 1).updates[1].progress, 1, "partial repeatable progress")
local abandoned = log:abandon("forge")
h:eq(abandoned.ok, true, "abandon succeeds while active")
h:eq(abandoned.questId, "forge", "abandon echoes the quest id")
h:eq(abandoned.status, "available", "abandon returns the quest to available")
h:eq(log:getState("forge").progress.lanterns, 0, "abandon resets progress")
h:eq(log:getState("forge").completedCount, 2, "abandon preserves completedCount")
h:eq(log:getStatus("forge"), "available", "abandoned quest is available")
h:eq(log:abandon("forge").reason, "not_active", "a second abandon is refused")
h:eq(log:abandon("intro").reason, "not_active", "a completed quest cannot be abandoned")
h:raises(function()
    log:abandon("nope")
end, "unknown quest id: nope", "abandon of unknown quest")
h:raises(function()
    log:accept("nope")
end, "unknown quest id: nope", "accept of unknown quest")
h:raises(function()
    log:turnIn(5)
end, "unknown quest id: 5", "turnIn of non-string id")

h:eq(log:getStatus("arena"), "available", "arena unlocks after intro and forge completions")
h:eq(log:getStatus("finale"), "locked", "finale still waits on arena")
h:eq(log:accept("arena").ok, true, "arena accepts")
h:eq(log:record("arena.won", 1).updates[1].progress, 1, "arena partial progress")
h:eq(log:record("arena.won").ready[1], "arena", "default amount readies arena")
local arenaTurnIn = log:turnIn("arena")
h:eq(arenaTurnIn.ok, true, "arena turns in")
h:eq(arenaTurnIn.repeatable, true, "arena is repeatable")
h:eq(arenaTurnIn.status, "available", "arena returns to available")
h:eq(log:getStatus("finale"), "available", "finale unlocks after arena completion")
h:eq(log:accept("finale").ok, true, "finale accepts")
h:eq(log:abandon("finale").ok, true, "finale can be abandoned before completion")
h:eq(log:accept("finale").ok, true, "finale can be accepted again after abandon")
h:eq(log:record("boss.killed").ready[1], "finale", "boss event readies finale")
local finaleTurnIn = log:turnIn("finale")
h:eq(finaleTurnIn.ok, true, "finale turns in")
h:eq(finaleTurnIn.status, "completed", "non-repeatable finale completes")
h:eq(finaleTurnIn.completedCount, 1, "finale completedCount is one")
h:eq(finaleTurnIn.firstCompletion, true, "finale first completion")

local endAvailable = log:getAvailable()
h:eq(#endAvailable, 2, "two repeatable quests remain available")
h:eq(endAvailable[1], "arena", "getAvailable is sorted: arena first")
h:eq(endAvailable[2], "forge", "getAvailable is sorted: forge second")
h:eq(#log:getActive(), 0, "nothing is active at the end")
h:eq(log:getState("finale").status, "completed", "finale state is completed")

local idle = log:record("nobody.listens")
h:eq(idle.ok, true, "an unmatched event is still ok")
h:eq(idle.changed, false, "an unmatched event changes nothing")
h:eq(#idle.updates, 0, "unmatched event produces no updates")
h:eq(#idle.ready, 0, "unmatched event produces no ready quests")

-- record input validation ------------------------------------------------------

h:raises(function()
    log:record("")
end, "eventName must be a non-empty string", "empty event name")
h:raises(function()
    log:record(5)
end, "eventName must be a non-empty string", "non-string event name")
h:raises(function()
    log:record(string.rep("e", 65))
end, "eventName must be a non-empty string", "event name over 64 characters")
h:eq(log:record(string.rep("e", 64)).ok, true, "event name of 64 characters is accepted")
h:raises(function()
    log:record("npc.talked", 0)
end, "amount must be a positive integer", "zero amount")
h:raises(function()
    log:record("npc.talked", -1)
end, "amount must be a positive integer", "negative amount")
h:raises(function()
    log:record("npc.talked", 1.5)
end, "amount must be a positive integer", "fractional amount")
h:raises(function()
    log:record("npc.talked", "1")
end, "amount must be a positive integer", "string amount")

local clampLog = QuestLog.new(makeDefs())
clampLog:accept("intro")
local bigRecord = clampLog:record("item.gained.ore", 1000000)
h:eq(bigRecord.updates[1].progress, 3, "huge amount clamps to the target")
clampLog:record("npc.talked")
h:eq(clampLog:turnIn("intro").ok, true, "clamp setup completes intro")
h:eq(clampLog:accept("forge").ok, true, "clamp setup accepts forge")
local hugeRecord = clampLog:record("quest.forge_lantern", 1000000)
h:eq(hugeRecord.updates[1].progress, 2, "huge repeatable amount clamps to the target")
h:eq(hugeRecord.ready[1], "forge", "huge amount still readies the quest")

-- Multiple quests can advance from one event.
local multi = QuestLog.new({
    q1 = {
        objectives = {
            { id = "a", event = "hit", target = 2 },
            { id = "b", event = "hit", target = 1 },
        },
    },
    q2 = {
        objectives = { { id = "c", event = "hit", target = 3 } },
    },
})
multi:accept("q1")
multi:accept("q2")
local m1 = multi:record("hit", 1)
h:eq(m1.changed, true, "multi event changes quests")
h:eq(#m1.updates, 3, "one update per matching objective")
h:eq(m1.updates[1].questId, "q1", "updates follow sorted quest order: q1")
h:eq(m1.updates[1].objectiveId, "a", "q1 objective a advances")
h:eq(m1.updates[2].questId, "q1", "second q1 objective also advances")
h:eq(m1.updates[2].objectiveId, "b", "q1 objective b advances")
h:eq(m1.updates[3].questId, "q2", "q2 follows q1")
h:eq(m1.updates[3].objectiveId, "c", "q2 objective c advances")
h:eq(#m1.ready, 0, "no quest is ready after one hit")
local m2 = multi:record("hit", 1)
h:eq(#m2.updates, 2, "completed objectives are skipped")
h:eq(m2.updates[1].objectiveId, "a", "q1 objective a gets its last point")
h:eq(m2.updates[1].progress, 2, "q1 objective a reaches its target")
h:eq(m2.updates[2].objectiveId, "c", "q2 objective c advances")
h:eq(#m2.ready, 1, "q1 becomes ready")
h:eq(m2.ready[1], "q1", "ready names q1")
h:eq(multi:getStatus("q1"), "ready", "q1 status is ready")
h:eq(multi:getStatus("q2"), "active", "q2 is still active")
local m3 = multi:record("hit", 1)
h:eq(#m3.updates, 1, "ready q1 no longer advances")
h:eq(m3.updates[1].questId, "q2", "q2 continues alone")
h:eq(m3.ready[1], "q2", "q2 becomes ready on its third hit")

-- Change notifications -------------------------------------------------------

local events = {}
local watched = QuestLog.new(makeDefs(), {
    onChanged = function(kind, questId, detail)
        events[#events + 1] = { kind = kind, questId = questId, detail = detail }
    end,
})
watched:accept("intro")
h:eq(#events, 1, "accept fires one event")
h:eq(events[1].kind, "accept", "accept event kind")
h:eq(events[1].questId, "intro", "accept event quest")
events = {}
watched:record("npc.talked")
h:eq(#events, 1, "progress fires one event")
h:eq(events[1].kind, "progress", "progress event kind")
h:eq(events[1].questId, "intro", "progress event quest")
events = {}
watched:record("item.gained.ore", 3)
h:eq(#events, 2, "finishing a quest fires progress then ready")
h:eq(events[1].kind, "progress", "progress notification precedes ready")
h:eq(events[2].kind, "ready", "ready notification follows")
h:eq(events[2].questId, "intro", "ready event quest")
events = {}
local watchedTurnIn = watched:turnIn("intro")
h:eq(#events, 1, "turnIn fires one event")
h:eq(events[1].kind, "complete", "complete event kind")
h:eq(events[1].questId, "intro", "complete event quest")
h:eq(events[1].detail.firstCompletion, true, "complete detail firstCompletion")
h:eq(events[1].detail.completedCount, 1, "complete detail completedCount")
h:eq(events[1].detail.repeatable, false, "complete detail repeatable")
h:eq(watchedTurnIn.ok, true, "watched turnIn ok")
events = {}
watched:accept("forge")
watched:abandon("forge")
h:eq(#events, 2, "accept then abandon fire two events")
h:eq(events[1].kind, "accept", "accept event before abandon")
h:eq(events[2].kind, "abandon", "abandon event kind")
h:eq(events[2].questId, "forge", "abandon event quest")
events = {}
watched:accept("forge")
watched:record("quest.forge_lantern", 2)
watched:turnIn("forge")
h:eq(#events, 4, "repeatable run fires accept, progress, ready, complete")
h:eq(events[1].kind, "accept", "repeatable accept event")
h:eq(events[2].kind, "progress", "repeatable progress event")
h:eq(events[3].kind, "ready", "repeatable ready event")
h:eq(events[4].kind, "complete", "repeatable complete event")
h:eq(events[4].detail.repeatable, true, "repeatable complete detail")
h:eq(events[4].detail.firstCompletion, true, "repeatable first completion detail")
events = {}
watched:accept("forge")
watched:record("quest.forge_lantern", 2)
watched:turnIn("forge")
h:eq(events[4].detail.firstCompletion, false, "repeatable second completion detail")
h:eq(events[4].detail.completedCount, 2, "repeatable second completedCount detail")
events = {}
local watchedSnapshot = watched:getSnapshot()
h:eq(watched:restore(watchedSnapshot), true, "watched restore succeeds")
h:eq(#events, 0, "restore fires no events")
watched:record("npc.talked")
watched:turnIn("intro")
h:eq(#events, 0, "no-op events on completed or ready quests fire nothing")

local warningCount = #questWarnings
local exploding = QuestLog.new(makeDefs(), {
    onChanged = function()
        error("listener boom")
    end,
})
local explodingAccept = exploding:accept("intro")
h:eq(explodingAccept.ok, true, "a throwing onChanged does not fail accept")
h:eq(exploding:getStatus("intro"), "active", "accept still changed state when onChanged threw")
h:eq(#questWarnings, warningCount + 1, "a throwing onChanged reports through warn")
h:check(
    string.find(questWarnings[#questWarnings], "QuestLog onChanged failed", 1, true) ~= nil,
    "warn text mentions the failed QuestLog callback"
)

-- Snapshot and restore -------------------------------------------------------

local snapLog = QuestLog.new(makeDefs())
local emptySnap = snapLog:getSnapshot()
h:eq(emptySnap.version, 1, "snapshot version")
h:check(next(emptySnap.states) == nil, "snapshot omits quests without records")

snapLog:accept("intro")
snapLog:record("npc.talked")
snapLog:record("item.gained.ore", 2)
local snap = snapLog:getSnapshot()
local introSnap = snap.states.intro
h:eq(introSnap.status, "active", "snapshot stores active status")
h:eq(introSnap.completedCount, 0, "snapshot stores completedCount")
h:eq(introSnap.progress.talk, 1, "snapshot stores objective progress")
h:eq(introSnap.progress.ore, 2, "snapshot stores partial progress")
h:check(snap.states.forge == nil, "untouched quests stay out of the snapshot")

introSnap.progress.talk = 99
introSnap.status = "completed"
h:eq(snapLog:getState("intro").progress.talk, 1, "snapshot is a deep copy of progress")
h:eq(snapLog:getStatus("intro"), "active", "snapshot is a deep copy of status")
snap = snapLog:getSnapshot()

local restored = QuestLog.new(makeDefs())
h:eq(restored:restore(snap), true, "valid snapshot restores")
h:eq(restored:getStatus("intro"), "active", "restore recovers active status")
h:eq(restored:getState("intro").progress.talk, 1, "restore recovers talk progress")
h:eq(restored:getState("intro").progress.ore, 2, "restore recovers partial progress")
h:eq(restored:getStatus("forge"), "locked", "restore keeps prerequisites locked")
h:eq(restored:record("item.gained.ore", 1).ready[1], "intro", "restored state continues to advance")
h:eq(restored:turnIn("intro").ok, true, "restored state can be turned in")
h:eq(restored:getStatus("forge"), "available", "restored completion unlocks dependents")

snapLog:record("item.gained.ore", 1)
snapLog:turnIn("intro")
snapLog:accept("forge")
snapLog:record("quest.forge_lantern", 2)
local readySnap = snapLog:getSnapshot()
h:eq(readySnap.states.intro.status, "completed", "snapshot stores completed intro")
h:eq(readySnap.states.intro.completedCount, 1, "snapshot stores completed intro count")
h:eq(readySnap.states.forge.status, "ready", "snapshot stores ready forge")
local readyRestore = QuestLog.new(makeDefs())
h:eq(readyRestore:restore(readySnap), true, "snapshot with completed and ready quests restores")
h:eq(readyRestore:getStatus("intro"), "completed", "restored intro is completed")
h:eq(readyRestore:getStatus("forge"), "ready", "restored forge is ready")
local readyTurnIn = readyRestore:turnIn("forge")
h:eq(readyTurnIn.ok, true, "restored ready quest turns in")
h:eq(readyTurnIn.completedCount, 1, "restored repeatable count starts from the snapshot")
h:eq(readyRestore:getStatus("arena"), "available", "repeatable completion from restored state unlocks arena")

readyRestore:accept("arena")
readyRestore:record("arena.won", 1)
local baseSnap = readyRestore:getSnapshot()
local baseCheck = QuestLog.new(makeDefs())
h:eq(baseCheck:restore(baseSnap), true, "mixed-state snapshot restores")
h:eq(baseCheck:getAvailable()[1], "forge", "mixed restore reports forge available")
h:eq(baseCheck:getActive()[1], "arena", "mixed restore reports arena active")
h:eq(baseCheck:getState("arena").progress.duel, 1, "mixed restore keeps arena progress")
h:eq(baseCheck:getState("forge").completedCount, 1, "mixed restore keeps repeatable count")

h:eq(readyRestore:restore({ version = 1, states = {} }), true, "empty states snapshot restores")
h:eq(readyRestore:getStatus("intro"), "available", "empty restore resets intro to available")
h:eq(#readyRestore:getActive(), 0, "empty restore clears active quests")
h:eq(readyRestore:getState("intro").progress.talk, 0, "empty restore resets progress")
h:eq(readyRestore:getState("forge").completedCount, 0, "empty restore resets completedCount")

h:eq(
    readyRestore:restore({
        version = 1,
        states = {
            forge = {
                status = "available",
                progress = { lanterns = 0 },
                completedCount = 5,
            },
            arena = {
                status = "active",
                progress = { duel = 1 },
                completedCount = 2,
            },
            intro = {
                status = "completed",
                progress = { talk = 1, ore = 3 },
                completedCount = 1,
            },
        },
    }),
    true,
    "repeatable counts above one restore for available and active states"
)
h:eq(readyRestore:getState("forge").completedCount, 5, "available repeatable count restored")
h:eq(readyRestore:getState("arena").completedCount, 2, "active repeatable count restored")

-- Corrupt snapshots never half-load.
local victim = QuestLog.new(makeDefs())
victim:accept("intro")
victim:record("npc.talked")

local nilOk, nilIssues = victim:restore(nil)
h:eq(nilOk, false, "nil snapshot is rejected")
h:eq(nilIssues[1], "snapshot must be a table", "nil snapshot issue")
local textOk, textIssues = victim:restore("nope")
h:eq(textOk, false, "non-table snapshot is rejected")
h:eq(textIssues[1], "snapshot must be a table", "non-table snapshot issue")

local badVersion = cloneSnapshot(baseSnap)
badVersion.version = 2
expectRejected(victim, badVersion, "unsupported snapshot version", "version 2")

local badStates = cloneSnapshot(baseSnap)
badStates.states = "nope"
expectRejected(victim, badStates, "states must be a table", "states not a table")

local unknownQuest = cloneSnapshot(baseSnap)
unknownQuest.states.ghost = { status = "active", progress = {}, completedCount = 0 }
expectRejected(victim, unknownQuest, "quest ghost: unknown quest id", "unknown quest id")

local badState = cloneSnapshot(baseSnap)
badState.states.intro = "nope"
expectRejected(victim, badState, "quest intro: state must be a table", "state not a table")

local badStatus = cloneSnapshot(baseSnap)
badStatus.states.intro.status = "locked"
expectRejected(victim, badStatus, "quest intro: invalid status", "invalid status")

local numericStatus = cloneSnapshot(baseSnap)
numericStatus.states.intro.status = 5
expectRejected(victim, numericStatus, "quest intro: invalid status", "numeric status")

local badCount = cloneSnapshot(baseSnap)
badCount.states.intro.completedCount = -1
expectRejected(victim, badCount, "completedCount must be a non-negative integer", "negative completedCount")
local fractionalCount = cloneSnapshot(baseSnap)
fractionalCount.states.intro.completedCount = 1.5
expectRejected(victim, fractionalCount, "completedCount must be a non-negative integer", "fractional completedCount")
local stringCount = cloneSnapshot(baseSnap)
stringCount.states.intro.completedCount = "1"
expectRejected(victim, stringCount, "completedCount must be a non-negative integer", "string completedCount")

local badProgress = cloneSnapshot(baseSnap)
badProgress.states.intro.progress = "nope"
expectRejected(victim, badProgress, "progress must be a table", "progress not a table")

local repeatableCompleted = cloneSnapshot(baseSnap)
repeatableCompleted.states.forge.status = "completed"
expectRejected(victim, repeatableCompleted, "repeatable quests cannot be stored as completed", "repeatable completed")

local completedZero = cloneSnapshot(baseSnap)
completedZero.states.intro.completedCount = 0
expectRejected(victim, completedZero, "completed quest needs completedCount >= 1", "completed with zero count")

local availableCounted = cloneSnapshot(baseSnap)
availableCounted.states.intro.status = "available"
availableCounted.states.intro.completedCount = 1
expectRejected(victim, availableCounted, "non-repeatable available quest needs completedCount 0", "available with a count")

local missingPrereq = cloneSnapshot(baseSnap)
missingPrereq.states.intro = nil
expectRejected(victim, missingPrereq, "prerequisite not completed: intro", "repeatable state without its prerequisite")

local negativeProgress = cloneSnapshot(baseSnap)
negativeProgress.states.arena.progress.duel = -1
expectRejected(victim, negativeProgress, "invalid progress for objective duel", "negative progress")

local overProgress = cloneSnapshot(baseSnap)
overProgress.states.arena.progress.duel = 3
expectRejected(victim, overProgress, "invalid progress for objective duel", "progress over target")

local fractionalProgress = cloneSnapshot(baseSnap)
fractionalProgress.states.arena.progress.duel = 1.5
expectRejected(victim, fractionalProgress, "invalid progress for objective duel", "fractional progress")

local missingObjective = cloneSnapshot(baseSnap)
missingObjective.states.intro.progress.ore = nil
expectRejected(victim, missingObjective, "invalid progress for objective ore", "missing objective progress")

local extraObjective = cloneSnapshot(baseSnap)
extraObjective.states.arena.progress.extra = 1
expectRejected(victim, extraObjective, "unknown objective in progress: extra", "unknown objective key")

local availableProgress = cloneSnapshot(baseSnap)
availableProgress.states.forge.progress.lanterns = 1
expectRejected(victim, availableProgress, "available quest progress must be zero", "available with progress")

local activeComplete = cloneSnapshot(baseSnap)
activeComplete.states.intro.status = "active"
activeComplete.states.intro.progress.talk = 1
activeComplete.states.intro.progress.ore = 3
expectRejected(victim, activeComplete, "active quest cannot already have all objectives at target", "active all done")

local readyIncomplete = cloneSnapshot(baseSnap)
readyIncomplete.states.arena.status = "ready"
readyIncomplete.states.arena.progress.duel = 1
expectRejected(victim, readyIncomplete, "ready/completed quest must have all objectives at target", "ready short of target")

local activeNonRepeatable = cloneSnapshot(baseSnap)
activeNonRepeatable.states.intro.status = "active"
activeNonRepeatable.states.intro.progress.talk = 0
activeNonRepeatable.states.intro.progress.ore = 1
activeNonRepeatable.states.intro.completedCount = 1
expectRejected(
    victim,
    activeNonRepeatable,
    "non-repeatable active/ready quest needs completedCount 0",
    "non-repeatable active with count"
)

local completedTwice = cloneSnapshot(baseSnap)
completedTwice.states.intro.completedCount = 2
expectRejected(victim, completedTwice, "non-repeatable completed quest needs completedCount 1", "non-repeatable completed twice")

local combined = cloneSnapshot(baseSnap)
combined.version = 3
combined.states.ghost = { status = "active", progress = {}, completedCount = 0 }
local combinedOk, combinedIssues = victim:restore(combined)
h:eq(combinedOk, false, "combined snapshot problems are rejected")
h:eq(#combinedIssues, 2, "combined snapshot reports version and state problems")

h:eq(victim:getStatus("intro"), "active", "rejected restores leave status untouched")
h:eq(victim:getState("intro").progress.talk, 1, "rejected restores leave progress untouched")
h:eq(victim:getState("intro").progress.ore, 0, "rejected restores leave untouched objectives at zero")
h:eq(victim:record("item.gained.ore", 3).ready[1], "intro", "the victim log still works after rejected restores")
h:eq(victim:turnIn("intro").ok, true, "the victim log can still complete quests")

-- destroy --------------------------------------------------------------------

local doomed = QuestLog.new(makeDefs())
doomed:accept("intro")
doomed:destroy()
h:eq(pcall(function()
    doomed:destroy()
end), true, "destroy is idempotent")
h:raises(function()
    doomed:hasQuest("intro")
end, "has been destroyed", "hasQuest after destroy")
h:raises(function()
    doomed:getStatus("intro")
end, "has been destroyed", "getStatus after destroy")
h:raises(function()
    doomed:getState("intro")
end, "has been destroyed", "getState after destroy")
h:raises(function()
    doomed:getAvailable()
end, "has been destroyed", "getAvailable after destroy")
h:raises(function()
    doomed:getActive()
end, "has been destroyed", "getActive after destroy")
h:raises(function()
    doomed:accept("intro")
end, "has been destroyed", "accept after destroy")
h:raises(function()
    doomed:record("npc.talked")
end, "has been destroyed", "record after destroy")
h:raises(function()
    doomed:turnIn("intro")
end, "has been destroyed", "turnIn after destroy")
h:raises(function()
    doomed:abandon("intro")
end, "has been destroyed", "abandon after destroy")
h:raises(function()
    doomed:getSnapshot()
end, "has been destroyed", "getSnapshot after destroy")
h:raises(function()
    doomed:restore({ version = 1, states = {} })
end, "has been destroyed", "restore after destroy")

h:finish()
