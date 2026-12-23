--!nocheck
-- tests/Inventory.spec.luau
-- Runtime contract checks for patterns/Inventory.luau: definition and option
-- validation, first-fit stacking, unique uids, atomic add/remove/move,
-- uid-conflict rejection and uid adoption, bounded requestId idempotency,
-- strict snapshot/restore, change notifications, and destroy().

local Harness = require("./harness")
local Inventory = require("../patterns/Inventory")

local h = Harness.new("Inventory")

-- The Luau CLI gives each required module its own environment and defines no
-- `warn` global. Patch the Inventory module environment so the onChanged
-- failure path reports where this spec can observe it.
local warnings = {}
getfenv(Inventory.new).warn = function(message)
    warnings[#warnings + 1] = tostring(message)
end

local function makeDefs()
    return {
        sword = { stackable = false },
        shield = { stackable = false },
        potion = { stackable = true, maxStack = 3 },
        coin = { stackable = true, maxStack = 1000 },
    }
end

local function make(options)
    local merged = { capacity = 3 }
    for key, value in pairs(options or {}) do
        merged[key] = value
    end
    return Inventory.new(makeDefs(), merged)
end

local function cloneSnapshot(snapshot)
    local entries = {}
    for index = 1, #snapshot.entries do
        local entry = snapshot.entries[index]
        entries[index] = {
            slot = entry.slot,
            itemId = entry.itemId,
            count = entry.count,
            uid = entry.uid,
        }
    end
    return {
        version = snapshot.version,
        capacity = snapshot.capacity,
        nextUid = snapshot.nextUid,
        entries = entries,
    }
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

-- Construction validation ----------------------------------------------------

h:raises(function()
    Inventory.new(nil, { capacity = 1 })
end, "definitions must be a table", "definitions table required")
h:raises(function()
    Inventory.new({}, { capacity = 1 })
end, "at least one item", "at least one definition required")
h:raises(function()
    Inventory.new({ [""] = { stackable = false } }, { capacity = 1 })
end, "item id must be a non-empty string", "empty item id")
h:raises(function()
    Inventory.new({ [string.rep("x", 65)] = { stackable = false } }, { capacity = 1 })
end, "item id must be a non-empty string", "item id over 64 characters")
h:eq(
    Inventory.new({ [string.rep("x", 64)] = { stackable = false } }, { capacity = 1 }):getFreeSlots(),
    1,
    "item id of 64 characters is accepted"
)
h:raises(function()
    Inventory.new({ sword = "not a table" }, { capacity = 1 })
end, "must be a table", "definition must be a table")
h:raises(function()
    Inventory.new({ sword = { stackable = "no" } }, { capacity = 1 })
end, "stackable for sword must be a boolean", "stackable must be boolean")
h:raises(function()
    Inventory.new({ potion = { stackable = true, maxStack = 0 } }, { capacity = 1 })
end, "maxStack", "stackable maxStack must be positive")
h:raises(function()
    Inventory.new({ potion = { stackable = true, maxStack = 1.5 } }, { capacity = 1 })
end, "maxStack", "stackable maxStack must be whole")
h:raises(function()
    Inventory.new({ potion = { stackable = true, maxStack = 1000001 } }, { capacity = 1 })
end, "maxStack", "stackable maxStack above 1e6")
h:eq(
    Inventory.new({ potion = { stackable = true, maxStack = 1000000 } }, { capacity = 1 }):add("potion", 1000000).ok,
    true,
    "stackable maxStack of 1e6 is accepted"
)
h:eq(
    Inventory.new({ potion = { stackable = true } }, { capacity = 1 }):add("potion", 99).ok,
    true,
    "stackable maxStack defaults to 99"
)
h:eq(
    Inventory.new({ potion = { stackable = true } }, { capacity = 1 }):add("potion", 100).ok,
    false,
    "default maxStack of 99 bounds a single slot"
)
h:raises(function()
    Inventory.new({ sword = { stackable = false, maxStack = 2 } }, { capacity = 1 })
end, "cannot set maxStack above 1", "non-stackable maxStack must be 1")
h:eq(
    Inventory.new({ sword = { stackable = false, maxStack = 1 } }, { capacity = 1 }):add("sword", 1).ok,
    true,
    "non-stackable maxStack 1 is accepted"
)

local manyDefs = {}
for index = 1, 4096 do
    manyDefs["item" .. index] = { stackable = false }
end
h:eq(Inventory.new(manyDefs, { capacity = 1 }):getFreeSlots(), 1, "4096 definitions are accepted")
manyDefs["item4097"] = { stackable = false }
h:raises(function()
    Inventory.new(manyDefs, { capacity = 1 })
end, "exceed 4096", "more than 4096 definitions")

h:raises(function()
    Inventory.new(makeDefs())
end, "capacity must be a positive integer", "capacity required")
h:raises(function()
    make({ capacity = 0 })
end, "capacity must be a positive integer", "capacity zero")
h:raises(function()
    make({ capacity = 1001 })
end, "capacity must be a positive integer", "capacity above 1000")
h:raises(function()
    make({ capacity = 1.5 })
end, "capacity must be a positive integer", "capacity fractional")
h:eq(Inventory.new(makeDefs(), { capacity = 1000 }):getFreeSlots(), 1000, "capacity 1000 is accepted")
h:raises(function()
    make({ uidPrefix = "" })
end, "uidPrefix", "empty prefix")
h:raises(function()
    make({ uidPrefix = string.rep("p", 33) })
end, "uidPrefix", "prefix over 32 characters")
h:raises(function()
    make({ uidPrefix = "bad prefix!" })
end, "uidPrefix", "prefix with disallowed characters")
h:eq(
    Inventory.new(makeDefs(), { capacity = 1, uidPrefix = string.rep("p", 32) }):add("sword", 1).ok,
    true,
    "prefix of 32 characters is accepted"
)
h:raises(function()
    make({ maxRequests = 0 })
end, "maxRequests", "maxRequests zero")
h:raises(function()
    make({ maxRequests = 10001 })
end, "maxRequests", "maxRequests above 10000")
h:raises(function()
    make({ maxRequests = 1.5 })
end, "maxRequests", "maxRequests fractional")
h:eq(make({ maxRequests = 10000 }).maxRequests, 10000, "maxRequests 10000 is accepted")
h:eq(make().maxRequests, 256, "maxRequests defaults to 256")
h:raises(function()
    make({ onChanged = "nope" })
end, "onChanged must be a function", "onChanged must be callable")

-- First-fit stacking and counts ----------------------------------------------

local stacked = make({ capacity = 3 })
local added = stacked:add("potion", 2)
h:eq(added.ok, true, "stackable add succeeds")
h:eq(added.added, 2, "stackable add reports the amount")
h:eq(stacked:count("potion"), 2, "count reports stackable units")
local slot1 = stacked:getSlot(1)
h:eq(slot1.slot, 1, "getSlot reports the slot number")
h:eq(slot1.itemId, "potion", "getSlot reports the item")
h:eq(slot1.count, 2, "getSlot reports the count")
h:eq(slot1.uid, nil, "stackable slots carry no uid")
slot1.count = 999
h:eq(stacked:getSlot(1).count, 2, "getSlot returns a copy")
h:eq(stacked:getFreeSlots(), 2, "two free slots remain")

added = stacked:add("potion", 4)
h:eq(added.ok, true, "overflow stacks across slots")
h:eq(added.added, 4, "overflow reports the full amount")
h:eq(stacked:getSlot(1).count, 3, "existing partial stack fills first")
h:eq(stacked:getSlot(2).count, 3, "remainder opens the next slot")
h:eq(stacked:getSlot(3), nil, "second slot holds the overflow")
h:eq(stacked:getFreeSlots(), 1, "one free slot remains")

local denied = stacked:add("potion", 4)
h:eq(denied.ok, false, "an add that does not fit is refused")
h:eq(denied.reason, "no_space", "no_space reason when only three units fit")
h:eq(denied.added, 0, "no_space add reports zero added")
h:eq(stacked:count("potion"), 6, "a refused add changes nothing")
h:eq(stacked:getSlot(3), nil, "a refused add leaves the empty slot empty")

h:eq(stacked:add("potion", 3).ok, true, "exact remaining room is accepted")
h:eq(stacked:getSlot(3).count, 3, "third slot filled")
h:eq(stacked:getFreeSlots(), 0, "inventory is full")
h:eq(stacked:getSlot(0), nil, "slot 0 is invalid")
h:eq(stacked:getSlot(4), nil, "slot past capacity is invalid")
h:eq(stacked:getSlot(1.5), nil, "fractional slot is invalid")
h:eq(stacked:getSlot("1"), nil, "string slot is invalid")
h:eq(stacked:add("potion", 1).reason, "no_space", "full inventory refuses more units")
h:eq(stacked:canAdd("potion", 1), false, "canAdd is false when full")
h:eq(stacked:canAdd("unknown", 1), false, "canAdd is false for unknown items")
h:eq(stacked:canAdd("potion", 0), false, "canAdd rejects zero counts")
h:eq(stacked:canAdd("potion", 1.5), false, "canAdd rejects fractional counts")
h:eq(stacked:canAdd("potion", "1"), false, "canAdd rejects string counts")
h:eq(stacked:count("unknown"), 0, "count of an unknown item is zero")
h:eq(stacked:count(42), 0, "count of a non-string item is zero")

local room = make({ capacity = 3 })
h:eq(room:add("potion", 5).ok, true, "room setup: five potions")
h:eq(room:add("coin", 1).ok, true, "room setup: coin in the last free slot")
h:eq(room:add("coin", 2500).reason, "no_space", "partial stack room counts toward no_space")
h:eq(room:count("coin"), 1, "refused coin add changes nothing")
h:eq(room:canAdd("coin", 999), true, "room counts the existing partial stack")
h:eq(room:canAdd("coin", 1000), false, "room does not ignore the stack limit")

local removing = make({ capacity = 3 })
removing:add("potion", 5)
h:eq(removing:getSlot(1).count, 3, "remove setup: slot 1 holds three")
h:eq(removing:getSlot(2).count, 2, "remove setup: slot 2 holds two")
local removed = removing:remove("potion", 4)
h:eq(removed.ok, true, "remove succeeds")
h:eq(removed.removed, 4, "remove reports the amount")
h:eq(removing:getSlot(1).count, 1, "remove drains higher slots first")
h:eq(removing:getSlot(2), nil, "empty higher slot is cleared")
local short = removing:remove("potion", 2)
h:eq(short.ok, false, "removing more than held is refused")
h:eq(short.reason, "not_enough", "not_enough reason")
h:eq(short.have, 1, "not_enough reports the held amount")
h:eq(short.removed, 0, "not_enough reports zero removed")
h:eq(removing:count("potion"), 1, "refused remove changes nothing")
h:eq(removing:remove("potion").removed, 1, "remove defaults to one unit")
h:eq(removing:count("potion"), 0, "default remove empties the stack")
h:eq(removing:getFreeSlots(), 3, "all slots free after removing")

local defaults = make({ capacity = 2 })
local defaultAdd = defaults:add("potion")
h:eq(defaultAdd.ok, true, "add defaults to one unit")
h:eq(defaultAdd.added, 1, "default add reports one")
h:eq(defaults:getSlot(1).count, 1, "default add inserts one unit")
h:eq(defaults:remove("potion").removed, 1, "default remove removes that unit")

local invalidAdds = {
    { "unknown item", "gem", 1, { ok = false, reason = "unknown_item", added = 0 } },
    { "non-string item", 5, 1, { ok = false, reason = "unknown_item", added = 0 } },
    { "zero count", "potion", 0, { ok = false, reason = "invalid_count", added = 0 } },
    { "negative count", "potion", -1, { ok = false, reason = "invalid_count", added = 0 } },
    { "fractional count", "potion", 1.5, { ok = false, reason = "invalid_count", added = 0 } },
    { "string count", "potion", "2", { ok = false, reason = "invalid_count", added = 0 } },
    { "count above 1e6", "potion", 1000001, { ok = false, reason = "invalid_count", added = 0 } },
}
for _, case in ipairs(invalidAdds) do
    local result = defaults:add(case[2], case[3])
    h:eq(result.ok, case[4].ok, "add rejects " .. case[1])
    h:eq(result.reason, case[4].reason, "add reason for " .. case[1])
    h:eq(result.added, case[4].added, "add reports zero for " .. case[1])
end
h:eq(defaults:add("potion", 1, "nope").reason, "invalid_options", "add rejects non-table options")
h:eq(defaults:add("potion", 1, { requestId = "" }).reason, "invalid_request_id", "empty requestId")
h:eq(defaults:add("potion", 1, { requestId = 5 }).reason, "invalid_request_id", "numeric requestId")
h:eq(
    defaults:add("potion", 1, { requestId = string.rep("r", 129) }).reason,
    "invalid_request_id",
    "requestId over 128 characters"
)
h:eq(defaults:remove("potion", 1, "nope").reason, "invalid_options", "remove rejects non-table options")
h:eq(defaults:remove("potion", 1, { requestId = 5 }).reason, "invalid_request_id", "remove checks requestId")
h:eq(defaults:count("potion"), 0, "invalid calls changed nothing")

-- Non-stackable uids and remove by uid ----------------------------------------

local unique = make({ capacity = 3, uidPrefix = "inv" })
local uniqueAdd = unique:add("sword", 2)
h:eq(uniqueAdd.ok, true, "non-stackable add succeeds")
h:eq(uniqueAdd.added, 2, "non-stackable add reports the amount")
h:eq(unique:getSlot(1).uid, "inv1", "first non-stackable uid")
h:eq(unique:getSlot(2).uid, "inv2", "second non-stackable uid")
h:eq(unique:getSlot(1).count, 1, "non-stackable slots hold one unit")
h:eq(unique:getSlot(2).itemId, "sword", "second slot holds the sword")

local batchDenied = unique:add("sword", 2)
h:eq(batchDenied.ok, false, "non-stackable batch larger than free slots is refused")
h:eq(batchDenied.reason, "no_space", "non-stackable batch reports no_space")
h:eq(unique:add("shield", 1).ok, true, "single unit fits the last slot")
h:eq(unique:getSlot(3).uid, "inv3", "failed batch did not consume a uid")
h:eq(unique:add("sword", 1).reason, "no_space", "non-stackable full inventory refuses")
h:eq(unique:count("sword"), 2, "failed non-stackable adds changed nothing")

local removedByUid = unique:remove("sword", 1, { uid = "inv1" })
h:eq(removedByUid.ok, true, "remove by uid succeeds")
h:eq(removedByUid.removed, 1, "remove by uid reports one")
h:eq(unique:getSlot(1), nil, "removed uid slot is empty")
h:eq(unique:count("sword"), 1, "one sword remains")
h:eq(unique:remove("sword", 1, { uid = "inv1" }).reason, "not_found", "removed uid is not found")
h:eq(unique:remove("sword", 1, { uid = "inv3" }).reason, "uid_mismatch", "uid of another item mismatches")
h:eq(unique:remove("shield", 2, { uid = "inv3" }).reason, "invalid_count", "uid remove requires count 1")
h:eq(unique:remove("shield", 1, { uid = "" }).reason, "invalid_uid", "empty uid is rejected")
h:eq(unique:remove("shield", 1, { uid = 5 }).reason, "invalid_uid", "non-string uid is rejected")
h:eq(
    unique:remove("shield", 1, { uid = string.rep("u", 65) }).reason,
    "invalid_uid",
    "uid over 64 characters is rejected"
)
local stackableUidRemove = make({ capacity = 2 })
stackableUidRemove:add("potion", 1)
h:eq(
    stackableUidRemove:remove("potion", 1, { uid = "anything" }).reason,
    "invalid_uid",
    "stackable items cannot be removed by uid"
)
h:eq(unique:remove("sword").removed, 1, "count remove takes the highest matching slot")
h:eq(unique:getSlot(2), nil, "highest sword slot cleared")
h:eq(unique:add("sword", 1).ok, true, "minting continues after removes")
h:eq(unique:getSlot(1).uid, "inv4", "uid sequence continues past removes")

local prefixDash = Inventory.new(
    { sword = { stackable = false }, shield = { stackable = false } },
    { capacity = 2, uidPrefix = "bag-" }
)
prefixDash:add("sword", 1)
prefixDash:add("shield", 1)
h:eq(prefixDash:getSlot(1).uid, "bag-1", "hyphenated prefix is kept")
h:eq(prefixDash:getSlot(2).uid, "bag-2", "hyphenated prefix increments")
local defaultPrefix = Inventory.new({ sword = { stackable = false } }, { capacity = 1 })
defaultPrefix:add("sword", 1)
h:eq(defaultPrefix:getSlot(1).uid, "i1", "default uid prefix is i")

-- moveTo: stackable transfers -------------------------------------------------

local from = make({ capacity = 2 })
local into = make({ capacity = 2 })
from:add("potion", 5)
into:add("potion", 1)
local moved = from:moveTo(into, "potion", 2)
h:eq(moved.ok, true, "stackable move succeeds")
h:eq(moved.moved, 2, "stackable move reports the amount")
h:eq(from:count("potion"), 3, "source loses the moved units")
h:eq(into:count("potion"), 3, "target gains the moved units")
h:eq(into:getSlot(1).count, 3, "target stacks fill first")
h:eq(into:getSlot(2), nil, "target did not need a new slot")

local tooMuch = from:moveTo(into, "potion", 4)
h:eq(tooMuch.ok, false, "move that does not fit the target is refused")
h:eq(tooMuch.reason, "no_space", "move no_space reason")
h:eq(tooMuch.moved, 0, "refused move reports zero moved")
h:eq(from:count("potion"), 3, "refused move leaves the source untouched")
h:eq(into:count("potion"), 3, "refused move leaves the target untouched")

local rest = from:moveTo(into, "potion", 3)
h:eq(rest.ok, true, "move of all remaining units succeeds")
h:eq(rest.moved, 3, "full move reports three")
h:eq(from:count("potion"), 0, "source is empty after the full move")
h:eq(into:getSlot(2).count, 3, "target opened the second slot")

local openTarget = make({ capacity = 2 })
local none = from:moveTo(openTarget, "potion", 1)
h:eq(none.ok, false, "moving an empty item is refused")
h:eq(none.reason, "not_enough", "empty move reason")
h:eq(none.have, 0, "empty move reports have zero")

local tight = Inventory.new({ potion = { stackable = true, maxStack = 2 } }, { capacity = 2 })
local loose = make({ capacity = 2 })
loose:add("potion", 5)
h:eq(loose:moveTo(tight, "potion", 5).reason, "no_space", "move respects the target maxStack")
local tightMove = loose:moveTo(tight, "potion", 4)
h:eq(tightMove.ok, true, "move within the target maxStack succeeds")
h:eq(tight:getSlot(1).count, 2, "target maxStack caps the first slot")
h:eq(tight:getSlot(2).count, 2, "target maxStack caps the second slot")
h:eq(loose:count("potion"), 1, "source keeps the unmoved remainder")

local mismatchTarget = Inventory.new({ potion = { stackable = false } }, { capacity = 2 })
mismatchTarget:add("potion", 1)
h:eq(
    loose:moveTo(mismatchTarget, "potion", 1).reason,
    "definition_mismatch",
    "stackable flag mismatch is refused"
)
local swordOnly = Inventory.new({ sword = { stackable = false } }, { capacity = 2 })
h:eq(loose:moveTo(swordOnly, "potion", 1).reason, "target_unsupported", "target missing the item definition")
h:eq(loose:moveTo(into, "gem", 1).reason, "unknown_item", "unknown item move")
h:eq(loose:moveTo(into, 5, 1).reason, "unknown_item", "non-string item move")
h:eq(loose:moveTo(into, "potion", 0).reason, "invalid_count", "zero count move")
h:eq(loose:moveTo(into, "potion", 1.5).reason, "invalid_count", "fractional count move")
h:eq(loose:moveTo(into, "potion", "1").reason, "invalid_count", "string count move")
h:eq(loose:moveTo(into, "potion", 1, "nope").reason, "invalid_options", "move options must be a table")
h:eq(loose:moveTo(into, "potion", 1, { uid = "" }).reason, "invalid_uid", "move rejects an empty uid")
h:eq(loose:moveTo(into, "potion", 1, { uid = 5 }).reason, "invalid_uid", "move rejects a non-string uid")
h:eq(loose:moveTo(into, "potion", 1, { uid = "x" }).reason, "invalid_uid", "stackable move cannot use a uid")
h:raises(function()
    loose:moveTo(loose, "potion", 1)
end, "another Inventory", "move to self raises")
h:raises(function()
    loose:moveTo({}, "potion", 1)
end, "another Inventory", "move to a non-inventory raises")
h:raises(function()
    loose:moveTo(nil, "potion", 1)
end, "another Inventory", "move to nil raises")

-- moveTo: non-stackable uids, conflicts, and adoption ------------------------

local m1 = make({ capacity = 3, uidPrefix = "inv" })
local m2 = make({ capacity = 3, uidPrefix = "inv" })
local m3 = make({ capacity = 3, uidPrefix = "inv" })
m1:add("sword", 2)
h:eq(m1:getSlot(1).uid, "inv1", "move uid setup: inv1 in slot 1")
h:eq(m1:getSlot(2).uid, "inv2", "move uid setup: inv2 in slot 2")

local singleMove = m1:moveTo(m2, "sword", 1, { uid = "inv1" })
h:eq(singleMove.ok, true, "single uid move succeeds")
h:eq(singleMove.moved, 1, "single uid move reports one")
h:eq(m1:getSlot(1), nil, "source uid slot is emptied")
h:eq(m2:getSlot(1).uid, "inv1", "target keeps the moved uid")
h:eq(m2:getSlot(1).itemId, "sword", "target keeps the moved item")
h:eq(m2:getSlot(2), nil, "target stored only the moved unit")
h:eq(m2:add("shield", 1).ok, true, "target still has room")
h:eq(m2:getSlot(2).uid, "inv2", "target adopts the imported uid suffix before minting")

h:eq(m1:moveTo(m2, "sword", 1, { uid = "inv2" }).reason, "uid_conflict", "target already holds inv2")
h:eq(m1:count("sword"), 1, "conflicting move leaves the source untouched")
h:eq(m1:getSlot(2).uid, "inv2", "conflicting move keeps the source uid")
h:eq(m2:count("shield"), 1, "conflicting move leaves the target untouched")
h:eq(m1:moveTo(m2, "sword", 1, { uid = "inv99" }).reason, "not_found", "unknown uid move")
h:eq(m1:moveTo(m2, "shield", 1, { uid = "inv2" }).reason, "uid_mismatch", "uid of another item")
h:eq(m1:moveTo(m2, "sword", 2, { uid = "inv2" }).reason, "invalid_count", "uid move must move one unit")

local m2Capacity = make({ capacity = 1, uidPrefix = "inv" })
m2Capacity:add("potion", 1)
h:eq(m1:moveTo(m2Capacity, "sword", 1, { uid = "inv2" }).reason, "no_space", "uid move into a full target")
h:eq(m1:count("sword"), 1, "no_space uid move leaves the source untouched")
h:eq(m1:moveTo(swordOnly, "shield", 1, { uid = "inv2" }).reason, "target_unsupported", "uid move to target without the item")

local crossPrefix = make({ capacity = 2, uidPrefix = "other" })
local crossMove = m1:moveTo(crossPrefix, "sword", 1, { uid = "inv2" })
h:eq(crossMove.ok, true, "cross-prefix uid move succeeds")
h:eq(crossPrefix:getSlot(1).uid, "inv2", "cross-prefix target keeps the foreign uid")
h:eq(crossPrefix:add("shield", 1).ok, true, "cross-prefix target still has room")
h:eq(crossPrefix:getSlot(2).uid, "other1", "foreign uid suffix does not advance the target prefix")
h:eq(m1:count("sword"), 0, "source is empty after the cross-prefix move")

local countSrc = make({ capacity = 3, uidPrefix = "inv" })
local countDst = make({ capacity = 3, uidPrefix = "inv" })
countSrc:add("sword", 2)
countDst:add("sword", 1)
local countMove = countSrc:moveTo(countDst, "sword", 1)
h:eq(countMove.ok, true, "count move picks the highest matching slot")
h:eq(countDst:getSlot(1).uid, "inv1", "target keeps its original uid")
h:eq(countDst:getSlot(2).uid, "inv2", "target receives inv2 from the highest source slot")
h:eq(countSrc:getSlot(1).uid, "inv1", "source keeps the lower-slot unit")
h:eq(countSrc:getSlot(2), nil, "highest source slot is emptied")

local countConflict = countSrc:moveTo(countDst, "sword", 1)
h:eq(countConflict.ok, false, "count move with a uid collision is refused")
h:eq(countConflict.reason, "uid_conflict", "count move reports uid_conflict")
h:eq(countConflict.moved, 0, "count conflict reports zero moved")
h:eq(countSrc:getSlot(1).uid, "inv1", "count conflict leaves the source untouched")
h:eq(countDst:count("sword"), 2, "count conflict leaves the target untouched")

local adoptionSrc = make({ capacity = 3, uidPrefix = "inv" })
local adoptionDst = make({ capacity = 3, uidPrefix = "inv" })
adoptionSrc:add("sword", 2)
local adoptionMove = adoptionSrc:moveTo(adoptionDst, "sword", 2)
h:eq(adoptionMove.ok, true, "moving both units succeeds")
h:eq(adoptionMove.moved, 2, "moving both units reports two")
h:eq(adoptionDst:getSlot(1).uid, "inv2", "highest source uid lands first")
h:eq(adoptionDst:getSlot(2).uid, "inv1", "lower source uid lands second")
h:eq(adoptionSrc:getFreeSlots(), 3, "source is empty after moving both units")
h:eq(adoptionDst:add("shield", 1).ok, true, "adopting target still has room")
h:eq(adoptionDst:getSlot(3).uid, "inv3", "target nextUid advanced past the highest imported suffix")
local adoptionSnap = adoptionDst:getSnapshot()
h:eq(adoptionSnap.nextUid, 4, "snapshot records the advanced nextUid")

local tightDst = make({ capacity = 1, uidPrefix = "tight" })
local tightSrc = make({ capacity = 2, uidPrefix = "inv" })
tightSrc:add("sword", 2)
h:eq(tightSrc:moveTo(tightDst, "sword", 2).reason, "no_space", "count move checks target free slots")
h:eq(tightSrc:count("sword"), 2, "no_space count move leaves the source untouched")

-- Request idempotency --------------------------------------------------------

local cache = make({ capacity = 2, uidPrefix = "inv", maxRequests = 2 })
local c1 = cache:add("potion", 2, { requestId = "a" })
h:eq(c1.ok, true, "first request executes")
h:eq(c1.added, 2, "first request adds two")
h:eq(cache:count("potion"), 2, "first request changed the inventory")

local c1Again = cache:add("potion", 2, { requestId = "a" })
h:eq(c1Again.ok, true, "replayed request returns the cached success")
h:eq(c1Again.added, 2, "replayed request returns the cached amount")
h:eq(cache:count("potion"), 2, "replayed request does not add again")
c1Again.added = 99
h:eq(cache:add("potion", 2, { requestId = "a" }).added, 2, "cached results are returned as copies")

local conflictCount = cache:add("potion", 3, { requestId = "a" })
h:eq(conflictCount.ok, false, "same requestId with a different count conflicts")
h:eq(conflictCount.reason, "request_conflict", "count conflict reason")
h:eq(cache:add("coin", 2, { requestId = "a" }).reason, "request_conflict", "same requestId with a different item conflicts")
h:eq(cache:remove("potion", 2, { requestId = "a" }).reason, "request_conflict", "same requestId with a different operation conflicts")
h:eq(cache:count("potion"), 2, "conflicts changed nothing")

local c2 = cache:add("potion", 1, { requestId = "b" })
h:eq(c2.ok, true, "second request executes")
h:eq(cache:count("potion"), 3, "inventory reaches stack capacity")
local c3 = cache:add("coin", 1, { requestId = "c" })
h:eq(c3.ok, true, "third request executes and evicts the oldest")
h:eq(cache:getSlot(2).itemId, "coin", "third request used the second slot")

local evictedA = cache:add("potion", 2, { requestId = "a" })
h:eq(evictedA.ok, false, "evicted requestId executes live")
h:eq(evictedA.reason, "no_space", "live replay hits the current full state")
local evictedB = cache:add("potion", 1, { requestId = "b" })
h:eq(evictedB.ok, false, "second eviction follows insertion order")
h:eq(evictedB.reason, "no_space", "evicted second request re-runs against the current state")
h:eq(cache:count("potion"), 3, "evicted replays that fail change nothing")

local failedCache = make({ capacity = 2 })
local failedRemove = failedCache:remove("potion", 1, { requestId = "r" })
h:eq(failedRemove.ok, false, "failed request is returned")
h:eq(failedRemove.reason, "not_enough", "failed request reports not_enough")
failedCache:add("potion", 1)
local failedReplay = failedCache:remove("potion", 1, { requestId = "r" })
h:eq(failedReplay.ok, false, "a failed result is cached too")
h:eq(failedReplay.reason, "not_enough", "cached failure replays the original failure")
h:eq(failedCache:count("potion"), 1, "cached failure does not touch the inventory")
h:eq(failedCache:remove("potion", 1, { requestId = "r2" }).ok, true, "a fresh requestId removes for real")
h:eq(failedCache:count("potion"), 0, "fresh request empties the inventory")

local removeCache = make({ capacity = 2 })
h:eq(removeCache:add("potion", 3, { requestId = "seed" }).ok, true, "remove cache setup: add three")
local rm1 = removeCache:remove("potion", 2, { requestId = "rm" })
h:eq(rm1.ok, true, "remove with requestId executes")
h:eq(rm1.removed, 2, "remove reports two removed")
h:eq(removeCache:count("potion"), 1, "remove actually removed two")
local rm1Again = removeCache:remove("potion", 2, { requestId = "rm" })
h:eq(rm1Again.ok, true, "remove replay returns the cached success")
h:eq(removeCache:count("potion"), 1, "remove replay does not remove again")
h:eq(
    removeCache:remove("potion", 1, { requestId = "rm" }).reason,
    "request_conflict",
    "remove replay with a different count conflicts"
)
h:eq(
    removeCache:add("potion", 2, { requestId = "rm" }).reason,
    "request_conflict",
    "remove requestId reused for add conflicts"
)

local uidCache = make({ capacity = 2, uidPrefix = "inv" })
uidCache:add("sword", 2, { requestId = "s1" })
local uidRemove = uidCache:remove("sword", 1, { uid = "inv1", requestId = "s2" })
h:eq(uidRemove.ok, true, "uid remove with requestId executes")
local uidRemoveAgain = uidCache:remove("sword", 1, { uid = "inv1", requestId = "s2" })
h:eq(uidRemoveAgain.ok, true, "uid remove replay returns cached success")
h:eq(uidCache:count("sword"), 1, "uid remove replay removes nothing")
h:eq(
    uidCache:remove("sword", 1, { uid = "inv2", requestId = "s2" }).reason,
    "request_conflict",
    "uid remove replay with a different uid conflicts"
)
h:eq(uidCache:remove("sword", 1, { uid = "inv1", requestId = "s3" }).reason, "not_found", "fresh uid remove runs live")

local moveSrc = make({ capacity = 2, uidPrefix = "inv" })
local moveDst = make({ capacity = 2, uidPrefix = "inv" })
local moveDst2 = make({ capacity = 2, uidPrefix = "inv" })
moveSrc:add("sword", 1)
local mv1 = moveSrc:moveTo(moveDst, "sword", 1, { requestId = "mv" })
h:eq(mv1.ok, true, "move with requestId executes")
h:eq(mv1.moved, 1, "move with requestId reports one moved")
local mv1Again = moveSrc:moveTo(moveDst, "sword", 1, { requestId = "mv" })
h:eq(mv1Again.ok, true, "move replay returns cached success")
h:eq(mv1Again.moved, 1, "move replay returns the cached moved count")
h:eq(moveDst:count("sword"), 1, "move replay does not move another unit")
h:eq(
    moveSrc:moveTo(moveDst, "sword", 1, { requestId = "mv", uid = "inv1" }).reason,
    "request_conflict",
    "move replay with a different uid conflicts"
)
h:eq(
    moveSrc:moveTo(moveDst2, "sword", 1, { requestId = "mv" }).reason,
    "request_conflict",
    "move replay to a different target conflicts"
)
h:eq(moveDst:add("sword", 1, { requestId = "mv" }).ok, true, "request cache is per inventory")
h:eq(moveDst:getSlot(2).uid, "inv2", "target inventory minted its own next uid")

local restoreCache = make({ capacity = 2 })
restoreCache:add("potion", 1, { requestId = "x" })
local clearedSnap = restoreCache:getSnapshot()
h:eq(restoreCache:restore(clearedSnap), true, "restore for cache setup succeeds")
local afterRestore = restoreCache:add("potion", 1, { requestId = "x" })
h:eq(afterRestore.ok, true, "requestId executes live after restore")
h:eq(restoreCache:count("potion"), 2, "restore cleared the request cache")

local ok128 = make({ capacity = 2 })
h:eq(ok128:add("potion", 1, { requestId = string.rep("r", 128) }).ok, true, "128-character requestId is accepted")

-- Snapshot and restore -------------------------------------------------------

local controller = make({ capacity = 4, uidPrefix = "inv" })
controller:add("potion", 2)
controller:add("sword", 1)
controller:add("coin", 5)
local snap = controller:getSnapshot()
h:eq(snap.version, 1, "snapshot version")
h:eq(snap.capacity, 4, "snapshot capacity")
h:eq(snap.nextUid, 2, "snapshot nextUid after one mint")
h:eq(#snap.entries, 3, "snapshot lists only occupied slots")
h:eq(snap.entries[1].slot, 1, "snapshot entry 1 slot")
h:eq(snap.entries[1].itemId, "potion", "snapshot entry 1 item")
h:eq(snap.entries[1].count, 2, "snapshot entry 1 count")
h:eq(snap.entries[1].uid, nil, "snapshot entry 1 has no uid")
h:eq(snap.entries[2].slot, 2, "snapshot entry 2 slot")
h:eq(snap.entries[2].itemId, "sword", "snapshot entry 2 item")
h:eq(snap.entries[2].count, 1, "snapshot entry 2 count")
h:eq(snap.entries[2].uid, "inv1", "snapshot entry 2 uid")
h:eq(snap.entries[3].slot, 3, "snapshot entry 3 slot")
h:eq(snap.entries[3].itemId, "coin", "snapshot entry 3 item")
h:eq(snap.entries[3].count, 5, "snapshot entry 3 count")

snap.entries[2].uid = "hacked"
snap.entries[2].count = 9
snap.nextUid = 99
h:eq(controller:getSlot(2).uid, "inv1", "snapshot is a deep copy of uids")
h:eq(controller:getSlot(2).count, 1, "snapshot is a deep copy of counts")
h:eq(controller:add("shield", 1).ok, true, "controller still works after snapshot mutation")
h:eq(controller:getSlot(4).uid, "inv2", "mutating snapshot nextUid does not change the controller")
snap = controller:getSnapshot()
h:eq(#snap.entries, 4, "fresh snapshot lists four occupied slots")
h:eq(controller:add("shield", 1).reason, "no_space", "controller is full")

local target = make({ capacity = 4, uidPrefix = "inv" })
local changedEvents = 0
local watching = make({
    capacity = 4,
    uidPrefix = "inv",
    onChanged = function()
        changedEvents += 1
    end,
})
h:eq(watching:restore(snap), true, "valid snapshot restores into a matching inventory")
h:eq(changedEvents, 0, "restore does not fire onChanged")
h:eq(watching:getSlot(1).itemId, "potion", "restore restores slot 1 item")
h:eq(watching:getSlot(1).count, 2, "restore restores slot 1 count")
h:eq(watching:getSlot(2).uid, "inv1", "restore restores slot 2 uid")
h:eq(watching:getSlot(3).count, 5, "restore restores slot 3 count")
h:eq(watching:getSlot(4).uid, "inv2", "restore restores slot 4 uid")
h:eq(watching:getFreeSlots(), 0, "restore restores a full inventory")
h:eq(watching:count("sword"), 1, "restore restores counts")
h:eq(watching:add("sword", 1).reason, "no_space", "restored inventory enforces capacity")

target:add("potion", 3)
h:eq(target:count("potion"), 3, "restore setup: target holds three potions")
h:eq(target:restore(snap), true, "restore replaces existing state")
h:eq(target:count("potion"), 2, "restore replaced the previous potion count")
local emptySnap = { version = 1, capacity = 4, nextUid = 1, entries = {} }
h:eq(target:restore(emptySnap), true, "empty snapshot restores")
h:eq(target:getFreeSlots(), 4, "empty snapshot frees every slot")
h:eq(target:add("sword", 1).ok, true, "minting works after an empty restore")
h:eq(target:getSlot(1).uid, "inv1", "empty restore resets nextUid")

h:eq(
    target:restore({
        version = 1,
        capacity = 4,
        nextUid = 1,
        entries = { { slot = 3, itemId = "sword", count = 1, uid = "inv7" } },
    }),
    true,
    "restore adopts a higher uid suffix"
)
h:eq(target:getSlot(3).uid, "inv7", "adopted snapshot uid is placed")
h:eq(target:add("shield", 1).ok, true, "adding after adoption succeeds")
h:eq(target:getSlot(1).uid, "inv8", "mint continues past the restored uid suffix")

h:eq(
    target:restore({
        version = 1,
        capacity = 4,
        nextUid = 1,
        entries = { { slot = 2, itemId = "sword", count = 1, uid = "foreign-9" } },
    }),
    true,
    "restore accepts a uid with another prefix"
)
h:eq(target:add("shield", 1).ok, true, "adding after a foreign uid restore succeeds")
h:eq(target:getSlot(1).uid, "inv1", "foreign uid suffix does not advance this inventory")

local hyphenAdopt = Inventory.new(
    { sword = { stackable = false }, shield = { stackable = false } },
    { capacity = 2, uidPrefix = "bag-" }
)
h:eq(
    hyphenAdopt:restore({
        version = 1,
        capacity = 2,
        nextUid = 1,
        entries = { { slot = 1, itemId = "sword", count = 1, uid = "bag-4" } },
    }),
    true,
    "hyphenated prefix restore succeeds"
)
h:eq(hyphenAdopt:add("shield", 1).ok, true, "hyphenated prefix mint succeeds")
h:eq(hyphenAdopt:getSlot(2).uid, "bag-5", "hyphenated prefix adopts the restored suffix")

local boundary = make({ capacity = 4, uidPrefix = "inv" })
h:eq(
    boundary:restore({
        version = 1,
        capacity = 4,
        nextUid = 1000000000000000,
        entries = {},
    }),
    true,
    "nextUid at the maximum is restorable"
)
h:eq(boundary:add("shield", 1).ok, true, "last legal uid can be minted")
h:eq(boundary:getSlot(1).uid, "inv1000000000000000", "last legal uid string")
h:raises(function()
    boundary:add("shield", 1)
end, "uid space exhausted", "minting past the last uid raises")
h:eq(boundary:add("potion", 1).ok, true, "stackable items still add after uid exhaustion")
local boundarySnap = boundary:getSnapshot()
h:eq(boundarySnap.nextUid, 1000000000000001, "snapshot allows nextUid of max plus one")
local boundaryCopy = make({ capacity = 4, uidPrefix = "inv" })
h:eq(boundaryCopy:restore(boundarySnap), true, "max-plus-one nextUid snapshot restores")
h:raises(function()
    boundaryCopy:add("shield", 1)
end, "uid space exhausted", "restored max-plus-one nextUid refuses to mint")

local batchBoundary = make({ capacity = 4, uidPrefix = "inv" })
h:eq(
    batchBoundary:restore({
        version = 1,
        capacity = 4,
        nextUid = 1000000000000000,
        entries = {},
    }),
    true,
    "batch boundary setup restores"
)
h:raises(function()
    batchBoundary:add("shield", 2)
end, "uid space exhausted", "batch that would cross the uid limit raises")
h:eq(batchBoundary:count("shield"), 0, "failed batch mints nothing")
h:eq(batchBoundary:getFreeSlots(), 4, "failed batch leaves every slot free")

-- Corrupt snapshots never half-load.
local corruptBase = controller:getSnapshot()
local victim = make({ capacity = 4, uidPrefix = "inv" })
victim:add("potion", 1)

h:eq(victim:restore(nil), false, "nil snapshot is rejected")
local nilOk, nilIssues = victim:restore("nope")
h:eq(nilOk, false, "non-table snapshot is rejected")
h:eq(nilIssues[1], "snapshot must be a table", "non-table snapshot issue")

local badVersion = cloneSnapshot(corruptBase)
badVersion.version = 2
expectRejected(victim, badVersion, "unsupported snapshot version", "version 2")

local badCapacity = cloneSnapshot(corruptBase)
badCapacity.capacity = 5
expectRejected(victim, badCapacity, "capacity does not match", "capacity 5")

for _, badNext in ipairs({ 0, -1, 1.5, "2" }) do
    local badUid = cloneSnapshot(corruptBase)
    badUid.nextUid = badNext
    expectRejected(victim, badUid, "nextUid must be a positive integer", "nextUid " .. tostring(badNext))
end
local hugeNext = cloneSnapshot(corruptBase)
hugeNext.nextUid = 1000000000000002
expectRejected(victim, hugeNext, "nextUid must be a positive integer", "nextUid above max plus one")

local noEntries = cloneSnapshot(corruptBase)
noEntries.entries = "nope"
expectRejected(victim, noEntries, "entries must be a table", "entries not a table")

local namedKey = cloneSnapshot(corruptBase)
namedKey.entries.extra = true
expectRejected(victim, namedKey, "entries must be a dense array", "entries with a non-numeric key")

local holey = cloneSnapshot(corruptBase)
holey.entries = { holey.entries[1], nil, holey.entries[2] }
local holeOk, holeIssues = victim:restore(holey)
h:eq(holeOk, false, "entries with a hole are rejected")
h:check(type(holeIssues) == "table" and #holeIssues >= 1, "holey entries return issues")

local tooManyEntries = cloneSnapshot(corruptBase)
tooManyEntries.entries = {}
for index = 1, 5 do
    tooManyEntries.entries[index] = { slot = index, itemId = "potion", count = 1 }
end
expectRejected(victim, tooManyEntries, "entries exceed capacity", "entries beyond capacity")

local nonTableEntry = cloneSnapshot(corruptBase)
nonTableEntry.entries = { "nope" }
expectRejected(victim, nonTableEntry, "entry 1: must be a table", "entry not a table")

local badSlots = { 0, 5, 1.5, "1" }
for _, badSlot in ipairs(badSlots) do
    local badEntry = cloneSnapshot(corruptBase)
    badEntry.entries[1].slot = badSlot
    expectRejected(victim, badEntry, "slot must be an integer in 1..capacity", "slot " .. tostring(badSlot))
end

local duplicateSlot = cloneSnapshot(corruptBase)
duplicateSlot.entries[2].slot = 1
expectRejected(victim, duplicateSlot, "duplicate slot 1", "duplicate slot")

local numericItem = cloneSnapshot(corruptBase)
numericItem.entries[1].itemId = 5
expectRejected(victim, numericItem, "itemId must be a string", "numeric itemId")

local unknownItem = cloneSnapshot(corruptBase)
unknownItem.entries[1].itemId = "gem"
expectRejected(victim, unknownItem, "unknown item id gem", "unknown item id")

local zeroCount = cloneSnapshot(corruptBase)
zeroCount.entries[1].count = 0
expectRejected(victim, zeroCount, "count must be an integer in 1..maxStack", "zero count")

local overStack = cloneSnapshot(corruptBase)
overStack.entries[1].count = 4
expectRejected(victim, overStack, "count must be an integer in 1..maxStack", "count above maxStack")

local fractionalCount = cloneSnapshot(corruptBase)
fractionalCount.entries[1].count = 1.5
expectRejected(victim, fractionalCount, "count must be an integer in 1..maxStack", "fractional count")

local uniqueCount = cloneSnapshot(corruptBase)
uniqueCount.entries[2].count = 2
expectRejected(victim, uniqueCount, "count must be an integer in 1..maxStack", "non-stackable count 2")

local stackUid = cloneSnapshot(corruptBase)
stackUid.entries[1].uid = "inv9"
expectRejected(victim, stackUid, "stackable items cannot carry a uid", "stackable entry with uid")

local missingUid = cloneSnapshot(corruptBase)
missingUid.entries[2].uid = nil
expectRejected(victim, missingUid, "non-stackable item needs a uid", "non-stackable entry without uid")

local emptyUid = cloneSnapshot(corruptBase)
emptyUid.entries[2].uid = ""
expectRejected(victim, emptyUid, "non-stackable item needs a uid", "non-stackable entry with empty uid")

local longUid = cloneSnapshot(corruptBase)
longUid.entries[2].uid = string.rep("u", 65)
expectRejected(victim, longUid, "non-stackable item needs a uid", "non-stackable entry with overlong uid")

local duplicateUid = cloneSnapshot(corruptBase)
duplicateUid.entries[4].uid = "inv1"
expectRejected(victim, duplicateUid, "duplicate uid inv1", "duplicate uid")

local unsafeUid = cloneSnapshot(corruptBase)
unsafeUid.entries[2].uid = "inv1000000000000001"
expectRejected(victim, unsafeUid, "uid suffix out of safe range", "uid suffix above the safe range")

local combo = cloneSnapshot(corruptBase)
combo.version = 9
combo.capacity = 99
local comboOk, comboIssues = victim:restore(combo)
h:eq(comboOk, false, "combined snapshot problems are rejected")
h:eq(#comboIssues, 2, "combined snapshot reports every top-level problem")

h:eq(victim:getSlot(1).itemId, "potion", "rejected restores leave old contents in place")
h:eq(victim:getSlot(1).count, 1, "rejected restores leave old counts in place")
h:eq(victim:getFreeSlots(), 3, "rejected restores leave slot occupancy in place")
h:eq(victim:add("shield", 1).ok, true, "inventory still adds after rejected restores")
h:eq(victim:getSlot(2).uid, "inv1", "rejected restores leave nextUid in place")

-- onChanged notifications ----------------------------------------------------

local events = {}
local function recorder(label)
    return function(kind, itemId, count)
        events[#events + 1] = label .. ":" .. kind .. ":" .. itemId .. ":" .. count
    end
end

local noisy = make({ capacity = 2, uidPrefix = "inv", onChanged = recorder("a") })
local quiet = make({ capacity = 2, uidPrefix = "inv", onChanged = recorder("b") })
noisy:add("potion", 2)
noisy:add("sword", 1)
noisy:remove("potion", 1)
h:eq(events[1], "a:add:potion:2", "add fires onChanged")
h:eq(events[2], "a:add:sword:1", "second add fires onChanged")
h:eq(events[3], "a:remove:potion:1", "remove fires onChanged")
events = {}
noisy:moveTo(quiet, "sword", 1)
h:eq(#events, 2, "a move fires one event per side")
h:eq(events[1], "a:move_out:sword:1", "source move event comes first")
h:eq(events[2], "b:move_in:sword:1", "target move event comes second")
events = {}
noisy:add("potion", 6)
noisy:remove("potion", 5)
noisy:moveTo(quiet, "potion", 5)
h:eq(#events, 0, "failed or zero-effect operations fire no events")
noisy:restore(quiet:getSnapshot())
h:eq(#events, 0, "restore fires no events")
noisy:add("potion", 1, { requestId = "once" })
h:eq(#events, 1, "first request fires one event")
noisy:add("potion", 1, { requestId = "once" })
h:eq(#events, 1, "cached request replay fires no event")

local warningsBefore = #warnings
local exploding = make({
    capacity = 2,
    onChanged = function()
        error("callback boom")
    end,
})
local explodingAdd = exploding:add("potion", 1)
h:eq(explodingAdd.ok, true, "a throwing onChanged does not fail the operation")
h:eq(exploding:count("potion"), 1, "state still changed when onChanged throws")
h:check(#warnings > warningsBefore, "a throwing onChanged reports through warn")
local sawCallbackWarning = false
for index = warningsBefore + 1, #warnings do
    if string.find(warnings[index], "Inventory onChanged failed", 1, true) ~= nil then
        sawCallbackWarning = true
        break
    end
end
h:check(sawCallbackWarning, "warn text mentions the failed Inventory callback")

-- destroy --------------------------------------------------------------------

local other = make({ capacity = 2 })
local doomed = make({ capacity = 2 })
doomed:add("potion", 1)
doomed:add("sword", 1)
doomed:destroy()
h:eq(pcall(function()
    doomed:destroy()
end), true, "destroy is idempotent")
h:raises(function()
    doomed:add("potion", 1)
end, "has been destroyed", "add after destroy")
h:raises(function()
    doomed:remove("potion", 1)
end, "has been destroyed", "remove after destroy")
h:raises(function()
    doomed:moveTo(other, "potion", 1)
end, "has been destroyed", "moveTo after destroy")
h:raises(function()
    doomed:canAdd("potion", 1)
end, "has been destroyed", "canAdd after destroy")
h:raises(function()
    doomed:count("potion")
end, "has been destroyed", "count after destroy")
h:raises(function()
    doomed:getFreeSlots()
end, "has been destroyed", "getFreeSlots after destroy")
h:raises(function()
    doomed:getSlot(1)
end, "has been destroyed", "getSlot after destroy")
h:raises(function()
    doomed:getSnapshot()
end, "has been destroyed", "getSnapshot after destroy")
h:raises(function()
    doomed:restore({ version = 1, capacity = 2, nextUid = 1, entries = {} })
end, "has been destroyed", "restore after destroy")

local survivor = make({ capacity = 2 })
survivor:add("potion", 1)
local deadTarget = make({ capacity = 2 })
deadTarget:destroy()
h:raises(function()
    survivor:moveTo(deadTarget, "potion", 1)
end, "moveTo target has been destroyed", "move into a destroyed inventory")

h:finish()
