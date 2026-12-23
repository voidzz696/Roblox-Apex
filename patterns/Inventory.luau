--!nocheck
-- Inventory.luau
-- Server-authoritative inventory model with validated item definitions,
-- stacking, unique instance IDs, atomic add/remove/move, bounded request
-- idempotency, and strict snapshot/restore.
--
-- local inventory = Inventory.new({
--     sword = { stackable = false },
--     potion = { stackable = true, maxStack = 20 },
--     coin = { stackable = true, maxStack = 1000000 },
-- }, { capacity = 24, uidPrefix = "inv" })
--
-- local result = inventory:add("potion", 3, { requestId = "reward:42" })
-- -- { ok = true, added = 3 }
-- local removed = inventory:remove("potion", 1, { requestId = "use:7" })
-- -- { ok = true, removed = 1 }
--
-- Rules:
--   * Server only. The client sends intent; the server calls this model and
--     persists the snapshot. This module does not talk to services or remotes.
--   * Definitions are fixed at construction; unknown item IDs are rejected with
--     { ok = false, reason = "unknown_item" } rather than raising.
--   * Stackable items merge into existing partial stacks first (deterministic
--     first-fit), then into empty slots. Non-stackable items occupy one slot
--     each and receive a unique uid string.
--   * add/remove/move are all-or-nothing: they precheck capacity/ownership and
--     mutate atomically. A failed call changes nothing.
--   * moveTo preserves non-stackable uids, rejects an incoming uid the target
--     already holds (uid_conflict), and advances the target's nextUid past any
--     imported uid suffix so later mints cannot repeat a moved uid.
--   * Optional requestId makes add/remove/move idempotent for retries and
--     reward claims. Reusing a requestId for a different operation or different
--     arguments returns request_conflict; repeating the exact same call returns
--     the cached result. The request cache is bounded (oldest request IDs are
--     evicted first).
--   * capacity, counts, string lengths, and request cache sizes are bounded.
--   * Equipment slots are a separate system that references item IDs/uids; this
--     module only owns slot contents.
--   * No Instance.new, services, or waits.

local Inventory = {}
Inventory.__index = Inventory

local SNAPSHOT_VERSION = 1
local MAX_DEFINITIONS = 4096
local MAX_ITEM_ID_LENGTH = 64
local MAX_CAPACITY = 1000
local MAX_STACK = 1000000
local MAX_COUNT = 1000000
local MAX_REQUEST_ID_LENGTH = 128
local MAX_REQUEST_CACHE = 10000
local MAX_UID_LENGTH = 64
local MAX_PREFIX_LENGTH = 32
-- Largest numeric suffix allowed in a restored/minted uid. Staying well below
-- 2^53 keeps every increment exact so _mintUid can never repeat a uid. A
-- nextUid of MAX_UID_NUMBER + 1 is legal in a snapshot taken right after the
-- final mint; _mintUid refuses to mint past the boundary.
local MAX_UID_NUMBER = 1000000000000000

local function isFiniteNumber(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isPositiveInteger(value)
    return isFiniteNumber(value) and value >= 1 and math.floor(value) == value
end

local function copyResult(result)
    local copy = {}
    for key, value in pairs(result) do
        copy[key] = value
    end
    return copy
end

local function validateDefinitions(definitions)
    assert(type(definitions) == "table", "Inventory definitions must be a table keyed by item id")
    local defs = {}
    local count = 0
    for itemId, def in pairs(definitions) do
        count += 1
        assert(count <= MAX_DEFINITIONS, "Inventory definitions exceed " .. MAX_DEFINITIONS)
        assert(
            type(itemId) == "string" and itemId ~= "" and #itemId <= MAX_ITEM_ID_LENGTH,
            "Inventory item id must be a non-empty string <= " .. MAX_ITEM_ID_LENGTH .. " chars"
        )
        assert(type(def) == "table", "Inventory definition for " .. itemId .. " must be a table")

        local stackable = def.stackable
        if stackable == nil then
            stackable = true
        end
        assert(type(stackable) == "boolean", "Inventory stackable for " .. itemId .. " must be a boolean")

        local maxStack = def.maxStack
        if stackable then
            if maxStack == nil then
                maxStack = 99
            end
            assert(
                isPositiveInteger(maxStack) and maxStack <= MAX_STACK,
                "Inventory maxStack for " .. itemId .. " must be a positive integer <= " .. MAX_STACK
            )
        else
            assert(
                maxStack == nil or maxStack == 1,
                "Inventory non-stackable item " .. itemId .. " cannot set maxStack above 1"
            )
            maxStack = 1
        end

        defs[itemId] = {
            id = itemId,
            stackable = stackable,
            maxStack = maxStack,
        }
    end
    assert(count >= 1, "Inventory definitions must contain at least one item")
    return defs
end

local function readRequestId(opts)
    if opts == nil then
        return nil, nil
    end
    if type(opts) ~= "table" then
        return nil, "invalid_options"
    end
    local requestId = opts.requestId
    if requestId == nil then
        return nil, nil
    end
    if type(requestId) ~= "string" or requestId == "" or #requestId > MAX_REQUEST_ID_LENGTH then
        return nil, "invalid_request_id"
    end
    return requestId, nil
end

function Inventory.new(definitions, options)
    local defs = validateDefinitions(definitions)
    local opts = options or {}
    assert(type(opts) == "table", "Inventory options must be a table")

    local capacity = opts.capacity
    assert(
        isPositiveInteger(capacity) and capacity <= MAX_CAPACITY,
        "Inventory capacity must be a positive integer <= " .. MAX_CAPACITY
    )

    local prefix = opts.uidPrefix
    if prefix == nil then
        prefix = "i"
    end
    assert(
        type(prefix) == "string" and #prefix >= 1 and #prefix <= MAX_PREFIX_LENGTH and prefix:match("^[%w_%-]+$") ~= nil,
        "Inventory uidPrefix must be 1-" .. MAX_PREFIX_LENGTH .. " alphanumeric, underscore, or hyphen chars"
    )

    local maxRequests = opts.maxRequests
    if maxRequests == nil then
        maxRequests = 256
    end
    assert(
        isPositiveInteger(maxRequests) and maxRequests <= MAX_REQUEST_CACHE,
        "Inventory maxRequests must be a positive integer <= " .. MAX_REQUEST_CACHE
    )

    local onChanged = opts.onChanged
    if onChanged ~= nil then
        assert(type(onChanged) == "function", "Inventory onChanged must be a function")
    end

    local self = setmetatable({}, Inventory)
    self.defs = defs
    self.capacity = capacity
    self.uidPrefix = prefix
    self.maxRequests = maxRequests
    self.onChanged = onChanged
    self.slots = {}
    self.nextUid = 1
    self.requestCache = {}
    self.requestOrder = {}
    self.destroyed = false
    return self
end

function Inventory:_notify(kind, itemId, count)
    if self.onChanged == nil then
        return
    end
    local ok, err = pcall(self.onChanged, kind, itemId, count)
    if not ok then
        warn("Inventory onChanged failed: " .. tostring(err))
    end
end

function Inventory:_cachedRequest(op, requestId, itemId, count, uid, extra)
    if requestId == nil then
        return nil
    end
    local entry = self.requestCache[requestId]
    if entry == nil then
        return nil
    end
    if
        entry.op ~= op
        or entry.itemId ~= itemId
        or entry.count ~= count
        or entry.uid ~= uid
        or entry.extra ~= extra
    then
        return { ok = false, reason = "request_conflict" }
    end
    return copyResult(entry.result)
end

function Inventory:_rememberRequest(op, requestId, itemId, count, uid, result, extra)
    if requestId == nil or self.requestCache[requestId] ~= nil then
        return
    end
    while #self.requestOrder >= self.maxRequests do
        local oldest = table.remove(self.requestOrder, 1)
        if oldest ~= nil then
            self.requestCache[oldest] = nil
        end
    end
    self.requestCache[requestId] = {
        op = op,
        itemId = itemId,
        count = count,
        uid = uid,
        extra = extra,
        result = copyResult(result),
    }
    self.requestOrder[#self.requestOrder + 1] = requestId
end

function Inventory:_finish(op, requestId, itemId, count, uid, result, extra)
    self:_rememberRequest(op, requestId, itemId, count, uid, result, extra)
    return result
end

function Inventory:_mintUid()
    assert(self.nextUid <= MAX_UID_NUMBER, "Inventory uid space exhausted")
    local uid = self.uidPrefix .. tostring(self.nextUid)
    self.nextUid += 1
    return uid
end

-- Keep future mints in this inventory clear of an imported uid that uses the
-- same prefix. Mirrors the uid suffix parsing in restore().
function Inventory:_adoptUid(uid)
    local escapedPrefix = self.uidPrefix:gsub("([^%w])", "%%%1")
    local digits = uid:match("^" .. escapedPrefix .. "(%d+)$")
    if digits == nil then
        return
    end
    local suffix = tonumber(digits)
    if suffix ~= nil and suffix <= MAX_UID_NUMBER and suffix >= self.nextUid then
        self.nextUid = suffix + 1
    end
end

function Inventory:_freeSlotCount()
    local free = 0
    for index = 1, self.capacity do
        if self.slots[index] == nil then
            free += 1
        end
    end
    return free
end

-- Total units of `def` that could still be added. Stops counting once `enough`
-- is reached so capacity checks stay cheap.
function Inventory:_roomFor(def, enough)
    local room = 0
    local slots = self.slots
    local capacity = self.capacity
    if def.stackable then
        for index = 1, capacity do
            local slot = slots[index]
            if slot == nil then
                room += def.maxStack
            elseif slot.itemId == def.id then
                room += def.maxStack - slot.count
            end
            if room >= enough then
                return room
            end
        end
    else
        for index = 1, capacity do
            if slots[index] == nil then
                room += 1
                if room >= enough then
                    return room
                end
            end
        end
    end
    return room
end

function Inventory:_insertStackable(itemId, def, amount)
    local remaining = amount
    local slots = self.slots
    for index = 1, self.capacity do
        if remaining <= 0 then
            break
        end
        local slot = slots[index]
        if slot ~= nil and slot.itemId == itemId and slot.count < def.maxStack then
            local put = def.maxStack - slot.count
            if put > remaining then
                put = remaining
            end
            slot.count += put
            remaining -= put
        end
    end
    if remaining > 0 then
        for index = 1, self.capacity do
            if remaining <= 0 then
                break
            end
            if slots[index] == nil then
                local put = def.maxStack
                if put > remaining then
                    put = remaining
                end
                slots[index] = { itemId = itemId, count = put }
                remaining -= put
            end
        end
    end
end

function Inventory:_insertUnique(itemId, uid)
    for index = 1, self.capacity do
        if self.slots[index] == nil then
            self.slots[index] = { itemId = itemId, count = 1, uid = uid }
            return true
        end
    end
    return false
end

function Inventory:_findUid(uid)
    for index = 1, self.capacity do
        local slot = self.slots[index]
        if slot ~= nil and slot.uid == uid then
            return index, slot
        end
    end
    return nil, nil
end

-- True when `count` more units of itemId fit. False for unknown item IDs or
-- invalid counts (use add() for detailed reasons).
function Inventory:canAdd(itemId, count)
    assert(not self.destroyed, "Inventory has been destroyed")
    if type(itemId) ~= "string" then
        return false
    end
    local def = self.defs[itemId]
    if def == nil then
        return false
    end
    if count == nil then
        count = 1
    end
    if not isPositiveInteger(count) or count > MAX_COUNT then
        return false
    end
    return self:_roomFor(def, count) >= count
end

-- Total units of itemId across all slots. Unknown IDs return 0.
function Inventory:count(itemId)
    assert(not self.destroyed, "Inventory has been destroyed")
    if type(itemId) ~= "string" then
        return 0
    end
    local total = 0
    local slots = self.slots
    for index = 1, self.capacity do
        local slot = slots[index]
        if slot ~= nil and slot.itemId == itemId then
            total += slot.count
        end
    end
    return total
end

function Inventory:getFreeSlots()
    assert(not self.destroyed, "Inventory has been destroyed")
    return self:_freeSlotCount()
end

-- Copy of one slot (1-based), or nil when empty/invalid index.
function Inventory:getSlot(index)
    assert(not self.destroyed, "Inventory has been destroyed")
    if not isPositiveInteger(index) or index > self.capacity then
        return nil
    end
    local slot = self.slots[index]
    if slot == nil then
        return nil
    end
    return { slot = index, itemId = slot.itemId, count = slot.count, uid = slot.uid }
end

-- Add `count` (default 1) units of itemId atomically.
-- Returns { ok = true, added = count } or { ok = false, reason, added = 0 }.
function Inventory:add(itemId, count, opts)
    assert(not self.destroyed, "Inventory has been destroyed")

    local requestId, optsError = readRequestId(opts)
    if optsError ~= nil then
        return { ok = false, reason = optsError, added = 0 }
    end
    if count == nil then
        count = 1
    end
    if requestId ~= nil then
        local cached = self:_cachedRequest("add", requestId, itemId, count, nil)
        if cached ~= nil then
            return cached
        end
    end

    if type(itemId) ~= "string" then
        return self:_finish("add", requestId, itemId, count, nil, { ok = false, reason = "unknown_item", added = 0 })
    end
    local def = self.defs[itemId]
    if def == nil then
        return self:_finish("add", requestId, itemId, count, nil, { ok = false, reason = "unknown_item", added = 0 })
    end
    if not isPositiveInteger(count) or count > MAX_COUNT then
        return self:_finish("add", requestId, itemId, count, nil, { ok = false, reason = "invalid_count", added = 0 })
    end
    if self:_roomFor(def, count) < count then
        return self:_finish("add", requestId, itemId, count, nil, { ok = false, reason = "no_space", added = 0 })
    end
    if not def.stackable then
        -- Check the whole batch before inserting so a near-exhausted uid space
        -- raises without leaving some of the requested items already in place.
        assert(self.nextUid + count - 1 <= MAX_UID_NUMBER, "Inventory uid space exhausted")
    end

    if def.stackable then
        self:_insertStackable(itemId, def, count)
    else
        for _ = 1, count do
            self:_insertUnique(itemId, self:_mintUid())
        end
    end

    local result = self:_finish("add", requestId, itemId, count, nil, { ok = true, added = count })
    self:_notify("add", itemId, count)
    return result
end

-- Remove `count` (default 1) units of itemId atomically. Pass opts.uid to
-- remove one non-stackable item by its unique instance ID.
-- Returns { ok = true, removed = count } or { ok = false, reason, removed = 0 }
-- (not_enough also returns have = current total).
function Inventory:remove(itemId, count, opts)
    assert(not self.destroyed, "Inventory has been destroyed")

    local requestId, optsError = readRequestId(opts)
    if optsError ~= nil then
        return { ok = false, reason = optsError, removed = 0 }
    end
    local uid = nil
    if opts ~= nil then
        uid = opts.uid
        if uid ~= nil and (type(uid) ~= "string" or uid == "" or #uid > MAX_UID_LENGTH) then
            return { ok = false, reason = "invalid_uid", removed = 0 }
        end
    end
    if count == nil then
        count = 1
    end
    if requestId ~= nil then
        local cached = self:_cachedRequest("remove", requestId, itemId, count, uid)
        if cached ~= nil then
            return cached
        end
    end

    if type(itemId) ~= "string" then
        return self:_finish("remove", requestId, itemId, count, uid, { ok = false, reason = "unknown_item", removed = 0 })
    end
    local def = self.defs[itemId]
    if def == nil then
        return self:_finish("remove", requestId, itemId, count, uid, { ok = false, reason = "unknown_item", removed = 0 })
    end
    if not isPositiveInteger(count) or count > MAX_COUNT then
        return self:_finish("remove", requestId, itemId, count, uid, { ok = false, reason = "invalid_count", removed = 0 })
    end

    if uid ~= nil then
        if def.stackable then
            return self:_finish("remove", requestId, itemId, count, uid, { ok = false, reason = "invalid_uid", removed = 0 })
        end
        if count ~= 1 then
            return self:_finish("remove", requestId, itemId, count, uid, { ok = false, reason = "invalid_count", removed = 0 })
        end
        local index, slot = self:_findUid(uid)
        if index == nil then
            return self:_finish("remove", requestId, itemId, count, uid, { ok = false, reason = "not_found", removed = 0 })
        end
        if slot.itemId ~= itemId then
            return self:_finish("remove", requestId, itemId, count, uid, { ok = false, reason = "uid_mismatch", removed = 0 })
        end
        self.slots[index] = nil
        local result = self:_finish("remove", requestId, itemId, count, uid, { ok = true, removed = 1 })
        self:_notify("remove", itemId, 1)
        return result
    end

    local have = self:count(itemId)
    if have < count then
        return self:_finish("remove", requestId, itemId, count, uid, { ok = false, reason = "not_enough", removed = 0, have = have })
    end

    local remaining = count
    local slots = self.slots
    for index = self.capacity, 1, -1 do
        if remaining <= 0 then
            break
        end
        local slot = slots[index]
        if slot ~= nil and slot.itemId == itemId then
            local take = slot.count
            if take > remaining then
                take = remaining
            end
            slot.count -= take
            remaining -= take
            if slot.count == 0 then
                slots[index] = nil
            end
        end
    end

    local result = self:_finish("remove", requestId, itemId, count, uid, { ok = true, removed = count })
    self:_notify("remove", itemId, count)
    return result
end

-- Take units out of self and report them as entries. Caller must have
-- prechecked source availability and target space.
function Inventory:_takeForMove(itemId, def, count, uid)
    local entries = {}
    local slots = self.slots
    if uid ~= nil then
        local index, slot = self:_findUid(uid)
        entries[1] = { itemId = itemId, count = 1, uid = slot.uid }
        slots[index] = nil
        return entries, 1
    end
    local remaining = count
    for index = self.capacity, 1, -1 do
        if remaining <= 0 then
            break
        end
        local slot = slots[index]
        if slot ~= nil and slot.itemId == itemId then
            local take = slot.count
            if take > remaining then
                take = remaining
            end
            entries[#entries + 1] = { itemId = itemId, count = take, uid = slot.uid }
            slot.count -= take
            remaining -= take
            if slot.count == 0 then
                slots[index] = nil
            end
        end
    end
    return entries, count
end

-- Uids a count-based non-stackable move would take, highest slot first. Read
-- only, so moveTo can reject uid conflicts before either inventory mutates.
function Inventory:_uidsForMove(itemId, count)
    local uids = {}
    local remaining = count
    local slots = self.slots
    for index = self.capacity, 1, -1 do
        if remaining <= 0 then
            break
        end
        local slot = slots[index]
        if slot ~= nil and slot.itemId == itemId then
            uids[#uids + 1] = slot.uid
            remaining -= slot.count
        end
    end
    return uids
end

-- Atomically move `count` units (or one unit by opts.uid) from self to
-- `other`. Both inventories must use compatible definitions for the item.
-- Returns { ok = true, moved = count } or { ok = false, reason, moved = 0 }.
function Inventory:moveTo(other, itemId, count, opts)
    assert(not self.destroyed, "Inventory has been destroyed")
    assert(other ~= nil and other ~= self and getmetatable(other) == Inventory, "Inventory moveTo target must be another Inventory")
    assert(not other.destroyed, "Inventory moveTo target has been destroyed")

    local requestId, optsError = readRequestId(opts)
    if optsError ~= nil then
        return { ok = false, reason = optsError, moved = 0 }
    end
    local uid = nil
    if opts ~= nil then
        uid = opts.uid
        if uid ~= nil and (type(uid) ~= "string" or uid == "" or #uid > MAX_UID_LENGTH) then
            return { ok = false, reason = "invalid_uid", moved = 0 }
        end
    end
    if count == nil then
        count = 1
    end
    if requestId ~= nil then
        local cached = self:_cachedRequest("move", requestId, itemId, count, uid, other)
        if cached ~= nil then
            return cached
        end
    end
    local function finish(result)
        return self:_finish("move", requestId, itemId, count, uid, result, other)
    end

    if type(itemId) ~= "string" then
        return finish({ ok = false, reason = "unknown_item", moved = 0 })
    end
    local def = self.defs[itemId]
    if def == nil then
        return finish({ ok = false, reason = "unknown_item", moved = 0 })
    end
    local otherDef = other.defs[itemId]
    if otherDef == nil then
        return finish({ ok = false, reason = "target_unsupported", moved = 0 })
    end
    if otherDef.stackable ~= def.stackable then
        return finish({ ok = false, reason = "definition_mismatch", moved = 0 })
    end
    if not isPositiveInteger(count) or count > MAX_COUNT then
        return finish({ ok = false, reason = "invalid_count", moved = 0 })
    end

    if uid ~= nil then
        if def.stackable then
            return finish({ ok = false, reason = "invalid_uid", moved = 0 })
        end
        if count ~= 1 then
            return finish({ ok = false, reason = "invalid_count", moved = 0 })
        end
        local index, slot = self:_findUid(uid)
        if index == nil then
            return finish({ ok = false, reason = "not_found", moved = 0 })
        end
        if slot.itemId ~= itemId then
            return finish({ ok = false, reason = "uid_mismatch", moved = 0 })
        end
        if other:_findUid(uid) ~= nil then
            return finish({ ok = false, reason = "uid_conflict", moved = 0 })
        end
        if other:_freeSlotCount() < 1 then
            return finish({ ok = false, reason = "no_space", moved = 0 })
        end
    else
        if def.stackable then
            if other:_roomFor(otherDef, count) < count then
                return finish({ ok = false, reason = "no_space", moved = 0 })
            end
        else
            if other:_freeSlotCount() < count then
                return finish({ ok = false, reason = "no_space", moved = 0 })
            end
        end
        local have = self:count(itemId)
        if have < count then
            return finish({ ok = false, reason = "not_enough", moved = 0, have = have })
        end
        if not def.stackable then
            for _, movedUid in ipairs(self:_uidsForMove(itemId, count)) do
                if other:_findUid(movedUid) ~= nil then
                    return finish({ ok = false, reason = "uid_conflict", moved = 0 })
                end
            end
        end
    end

    local entries = self:_takeForMove(itemId, def, count, uid)
    if otherDef.stackable then
        for index = 1, #entries do
            other:_insertStackable(itemId, otherDef, entries[index].count)
        end
    else
        for index = 1, #entries do
            other:_insertUnique(itemId, entries[index].uid)
            other:_adoptUid(entries[index].uid)
        end
    end

    local result = finish({ ok = true, moved = count })
    self:_notify("move_out", itemId, count)
    other:_notify("move_in", itemId, count)
    return result
end

-- Deep copy of the inventory state. `entries` lists only occupied slots.
function Inventory:getSnapshot()
    assert(not self.destroyed, "Inventory has been destroyed")
    local entries = {}
    for index = 1, self.capacity do
        local slot = self.slots[index]
        if slot ~= nil then
            entries[#entries + 1] = {
                slot = index,
                itemId = slot.itemId,
                count = slot.count,
                uid = slot.uid,
            }
        end
    end
    return {
        version = SNAPSHOT_VERSION,
        capacity = self.capacity,
        nextUid = self.nextUid,
        entries = entries,
    }
end

-- Strict restore. Validates the whole snapshot first and swaps state only if
-- every entry is valid, so a corrupt snapshot never half-loads. Returns true,
-- or false plus a list of issues. Does not fire onChanged.
function Inventory:restore(snapshot)
    assert(not self.destroyed, "Inventory has been destroyed")
    if type(snapshot) ~= "table" then
        return false, { "snapshot must be a table" }
    end
    local issues = {}
    if snapshot.version ~= SNAPSHOT_VERSION then
        issues[#issues + 1] = "unsupported snapshot version"
    end
    if snapshot.capacity ~= self.capacity then
        issues[#issues + 1] = "snapshot capacity does not match inventory capacity"
    end
    if not isPositiveInteger(snapshot.nextUid) or snapshot.nextUid > MAX_UID_NUMBER + 1 then
        issues[#issues + 1] = "nextUid must be a positive integer <= " .. (MAX_UID_NUMBER + 1)
    end
    local entries = snapshot.entries
    if type(entries) ~= "table" then
        issues[#issues + 1] = "entries must be a table"
        return false, issues
    end
    local entryCount = 0
    for key in pairs(entries) do
        if type(key) ~= "number" or key ~= math.floor(key) or key < 1 then
            issues[#issues + 1] = "entries must be a dense array"
            return false, issues
        end
        entryCount += 1
    end
    if #entries ~= entryCount then
        issues[#issues + 1] = "entries must be a dense array"
        return false, issues
    end
    if #entries > self.capacity then
        issues[#issues + 1] = "entries exceed capacity"
        return false, issues
    end

    local tempSlots = {}
    local seenUids = {}
    local seenSlots = {}
    local escapedPrefix = self.uidPrefix:gsub("([^%w])", "%%%1")
    local uidPattern = "^" .. escapedPrefix .. "(%d+)$"
    local maxUidSuffix = 0

    for index = 1, #entries do
        local entry = entries[index]
        local label = "entry " .. index
        if type(entry) ~= "table" then
            issues[#issues + 1] = label .. ": must be a table"
        else
            local slotIndex = entry.slot
            local validSlot = isPositiveInteger(slotIndex) and slotIndex <= self.capacity
            if not validSlot then
                issues[#issues + 1] = label .. ": slot must be an integer in 1..capacity"
            elseif seenSlots[slotIndex] then
                issues[#issues + 1] = label .. ": duplicate slot " .. slotIndex
                validSlot = false
            else
                seenSlots[slotIndex] = true
            end

            local itemId = entry.itemId
            local def = nil
            if type(itemId) ~= "string" then
                issues[#issues + 1] = label .. ": itemId must be a string"
            else
                def = self.defs[itemId]
                if def == nil then
                    issues[#issues + 1] = label .. ": unknown item id " .. itemId
                end
            end

            local count = entry.count
            local uid = entry.uid
            if def ~= nil then
                if not isPositiveInteger(count) or count > def.maxStack then
                    issues[#issues + 1] = label .. ": count must be an integer in 1..maxStack"
                elseif not def.stackable and count ~= 1 then
                    issues[#issues + 1] = label .. ": non-stackable count must be 1"
                end

                if def.stackable then
                    if uid ~= nil then
                        issues[#issues + 1] = label .. ": stackable items cannot carry a uid"
                    end
                else
                    if type(uid) ~= "string" or uid == "" or #uid > MAX_UID_LENGTH then
                        issues[#issues + 1] = label .. ": non-stackable item needs a uid <= " .. MAX_UID_LENGTH .. " chars"
                    elseif seenUids[uid] then
                        issues[#issues + 1] = label .. ": duplicate uid " .. uid
                    else
                        seenUids[uid] = true
                        local digits = uid:match(uidPattern)
                        if digits ~= nil then
                            local suffix = tonumber(digits)
                            if suffix == nil or suffix > MAX_UID_NUMBER then
                                issues[#issues + 1] = label .. ": uid suffix out of safe range"
                            elseif suffix > maxUidSuffix then
                                maxUidSuffix = suffix
                            end
                        end
                    end
                end
            end

            if validSlot and def ~= nil and isPositiveInteger(count) and count <= def.maxStack then
                if not def.stackable and count ~= 1 then
                    -- already recorded above; do not build a slot
                else
                    tempSlots[slotIndex] = {
                        itemId = itemId,
                        count = count,
                        uid = (not def.stackable) and uid or nil,
                    }
                end
            end
        end
    end

    if #issues > 0 then
        return false, issues
    end

    self.slots = tempSlots
    self.nextUid = math.max(snapshot.nextUid, maxUidSuffix + 1)
    self.requestCache = {}
    self.requestOrder = {}
    return true
end

function Inventory:destroy()
    self.destroyed = true
    self.slots = {}
    self.requestCache = {}
    self.requestOrder = {}
    self.onChanged = nil
end

return Inventory
