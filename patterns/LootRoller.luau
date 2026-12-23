--!nocheck
-- LootRoller.luau
-- Server-side weighted drop roller with startup validation, bounded integer
-- quantities, optional pity/guarantee, and an injectable RNG for tests.
--
-- local roller = LootRoller.new({
--     { id = "coins", rarity = "common", weight = 70, min = 5, max = 15 },
--     { id = "iron_sword", rarity = "rare", weight = 25, min = 1, max = 1 },
--     { id = "ember_relic", rarity = "legendary", weight = 5, min = 1, max = 1 },
-- }, {
--     rng = function() return 0.42 end,            -- optional; returns [0, 1)
--     pity = { threshold = 20, rarity = "legendary" }, -- optional
-- })
--
-- local drop = roller:roll()
-- -- { id = "iron_sword", rarity = "rare", quantity = 1, pity = false }
-- local odds = roller:getOdds()   -- safe to publish; matches the server table
-- roller:destroy()                -- optional: clears references for the owner
--
-- Rules:
--   * Server authority only. The client sends intent; the server rolls and
--     grants. Never send RNG state, seeds, or hidden tables to clients unless
--     doing so cannot let them predict or replay rewards.
--   * Validate tables at startup with a clear error; a live roll must not throw
--     on a bad config.
--   * Pity: every `threshold`th roll without a natural hit forces a guarantee.
--     A natural hit (entry id or rarity match) resets the counter to 0.
--   * Weights must be finite and > 0; quantities are bounded integers.
--   * No Instance.new, services, or per-roll allocations beyond the result table.

local LootRoller = {}
LootRoller.__index = LootRoller

local MAX_ENTRIES = 256
local MAX_QUANTITY = 1000000
local MAX_MANY = 100

local function isFiniteNumber(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isPositiveInteger(value)
    return isFiniteNumber(value) and value >= 1 and math.floor(value) == value
end

local function validatePity(pity, byId, byRarity)
    if pity == nil then
        return nil
    end
    assert(type(pity) == "table", "LootRoller pity must be a table")
    assert(isPositiveInteger(pity.threshold), "LootRoller pity.threshold must be a positive integer")
    local hasId = pity.entryId ~= nil
    local hasRarity = pity.rarity ~= nil
    assert(hasId or hasRarity, "LootRoller pity needs entryId or rarity")
    assert(not (hasId and hasRarity), "LootRoller pity takes entryId or rarity, not both")
    local targetId = nil
    local targetRarity = nil

    if hasId then
        assert(type(pity.entryId) == "string" and pity.entryId ~= "", "LootRoller pity.entryId must be a non-empty string")
        local entry = byId[pity.entryId]
        assert(entry ~= nil, "LootRoller pity.entryId is not in the table: " .. pity.entryId)
        targetId = entry.id
        targetRarity = entry.rarity
    elseif hasRarity then
        assert(type(pity.rarity) == "string" and pity.rarity ~= "", "LootRoller pity.rarity must be a non-empty string")
        assert(byRarity[pity.rarity] ~= nil, "LootRoller pity.rarity has no entries: " .. pity.rarity)
        targetRarity = pity.rarity
    end

    return {
        threshold = pity.threshold,
        entryId = targetId,
        rarity = targetRarity,
        pool = (targetId ~= nil) and { byId[targetId] } or byRarity[targetRarity],
        totalWeight = 0, -- filled by new()
    }
end

local function validateTable(entries)
    assert(type(entries) == "table", "LootRoller.new needs a table of entries")
    local count = #entries
    assert(count >= 1, "LootRoller table needs at least one entry")
    assert(count <= MAX_ENTRIES, "LootRoller table exceeds " .. MAX_ENTRIES .. " entries")

    local byId = {}
    local byRarity = {}
    local validated = {}
    local totalWeight = 0

    for index = 1, count do
        local entry = entries[index]
        assert(type(entry) == "table", "LootRoller entry " .. index .. " must be a table")
        assert(type(entry.id) == "string" and entry.id ~= "", "LootRoller entry " .. index .. " needs a non-empty id")
        assert(byId[entry.id] == nil, "LootRoller duplicate entry id: " .. entry.id)
        assert(isFiniteNumber(entry.weight) and entry.weight > 0, "LootRoller weight for " .. entry.id .. " must be finite and > 0")

        local minQuantity = entry.min
        if minQuantity == nil then
            minQuantity = 1
        end
        local maxQuantity = entry.max
        if maxQuantity == nil then
            maxQuantity = minQuantity
        end
        assert(isPositiveInteger(minQuantity), "LootRoller min for " .. entry.id .. " must be a positive integer")
        assert(isPositiveInteger(maxQuantity), "LootRoller max for " .. entry.id .. " must be a positive integer")
        assert(maxQuantity >= minQuantity, "LootRoller max must be >= min for " .. entry.id)
        assert(maxQuantity <= MAX_QUANTITY, "LootRoller quantity exceeds " .. MAX_QUANTITY .. " for " .. entry.id)

        local rarity = entry.rarity
        if rarity ~= nil then
            assert(type(rarity) == "string" and rarity ~= "", "LootRoller rarity for " .. entry.id .. " must be a non-empty string")
        end

        local copy = {
            id = entry.id,
            rarity = rarity,
            weight = entry.weight,
            min = minQuantity,
            max = maxQuantity,
        }
        byId[copy.id] = copy
        if rarity ~= nil then
            local bucket = byRarity[rarity]
            if bucket == nil then
                bucket = {}
                byRarity[rarity] = bucket
            end
            bucket[#bucket + 1] = copy
        end
        validated[index] = copy
        totalWeight += copy.weight
    end

    assert(isFiniteNumber(totalWeight) and totalWeight > 0, "LootRoller total weight must be finite and > 0")
    return validated, byId, byRarity, totalWeight
end

-- Startup check without constructing a roller. Returns true, or false + reason.
function LootRoller.validate(entries, options)
    local ok, err = pcall(function()
        local validated, byId, byRarity = validateTable(entries)
        local opts = options or {}
        assert(type(opts) == "table", "LootRoller options must be a table")
        if opts.rng ~= nil then
            assert(type(opts.rng) == "function", "LootRoller rng must be a function")
        end
        local pity = validatePity(opts.pity, byId, byRarity)
        if pity ~= nil then
            local poolTotal = 0
            for _, entry in pity.pool do
                poolTotal += entry.weight
            end
            assert(isFiniteNumber(poolTotal) and poolTotal > 0, "LootRoller pity pool needs positive weight")
        end
        if opts.counter ~= nil then
            assert(
                isFiniteNumber(opts.counter) and opts.counter >= 0 and math.floor(opts.counter) == opts.counter,
                "LootRoller options.counter must be a non-negative integer"
            )
            if pity ~= nil then
                assert(opts.counter < pity.threshold, "LootRoller options.counter must be < pity.threshold")
            end
        end
        assert(#validated >= 1, "LootRoller table is empty")
    end)
    if ok then
        return true
    end
    return false, tostring(err)
end

function LootRoller.new(entries, options)
    local validated, byId, byRarity, totalWeight = validateTable(entries)
    local opts = options or {}
    assert(type(opts) == "table", "LootRoller options must be a table")
    if opts.rng ~= nil then
        assert(type(opts.rng) == "function", "LootRoller rng must be a function")
    end
    local pity = validatePity(opts.pity, byId, byRarity)
    if pity ~= nil then
        local poolTotal = 0
        for _, entry in pity.pool do
            poolTotal += entry.weight
        end
        assert(isFiniteNumber(poolTotal) and poolTotal > 0, "LootRoller pity pool needs positive weight")
        pity.totalWeight = poolTotal
    end
    if opts.counter ~= nil then
        assert(
            isFiniteNumber(opts.counter) and opts.counter >= 0 and math.floor(opts.counter) == opts.counter,
            "LootRoller options.counter must be a non-negative integer"
        )
        if pity ~= nil then
            assert(opts.counter < pity.threshold, "LootRoller options.counter must be < pity.threshold")
        end
    end

    local self = setmetatable({}, LootRoller)
    self.entries = validated
    self.byId = byId
    self.byRarity = byRarity
    self.totalWeight = totalWeight
    self.rng = opts.rng or function()
        return math.random()
    end
    self.pity = pity
    self.counter = opts.counter or 0
    self.destroyed = false
    return self
end

-- Draw one number in [0, 1) from the injected RNG and fail closed on bad output.
function LootRoller:_random()
    local value = self.rng()
    assert(
        isFiniteNumber(value) and value >= 0 and value < 1,
        "LootRoller rng must return a finite number in [0, 1)"
    )
    return value
end

function LootRoller:_pick(pool, totalWeight)
    local target = self:_random() * totalWeight
    local running = 0
    local last = pool[1]
    for index = 1, #pool do
        local entry = pool[index]
        last = entry
        running += entry.weight
        if target < running then
            return entry
        end
    end
    -- Floating-point land at the very top of the interval: pick the last entry.
    return last
end

function LootRoller:_quantity(entry)
    if entry.min == entry.max then
        return entry.min
    end
    local roll = self:_random()
    local span = entry.max - entry.min + 1
    local offset = math.floor(roll * span)
    if offset < 0 then
        offset = 0
    elseif offset > span - 1 then
        offset = span - 1
    end
    return entry.min + offset
end

function LootRoller:_naturalMatch(entry)
    if self.pity == nil then
        return false
    end
    if self.pity.entryId ~= nil then
        return entry.id == self.pity.entryId
    end
    return entry.rarity == self.pity.rarity
end

function LootRoller:roll()
    assert(not self.destroyed, "LootRoller has been destroyed")
    local forced = false
    local entry

    if self.pity ~= nil and self.counter + 1 >= self.pity.threshold then
        -- Guarantee: weighted pick inside the pity pool.
        entry = self:_pick(self.pity.pool, self.pity.totalWeight)
        forced = true
        self.counter = 0
    else
        entry = self:_pick(self.entries, self.totalWeight)
        if self.pity ~= nil then
            if self:_naturalMatch(entry) then
                self.counter = 0
            else
                self.counter += 1
            end
        end
    end

    return {
        id = entry.id,
        rarity = entry.rarity,
        quantity = self:_quantity(entry),
        pity = forced,
    }
end

-- Roll a bounded number of times in one call. Invalid counts return nil + reason
-- rather than partially rolling.
function LootRoller:rollMany(count)
    assert(not self.destroyed, "LootRoller has been destroyed")
    if not isPositiveInteger(count) or count > MAX_MANY then
        return nil, "invalid_count"
    end
    local results = table.create(count)
    for index = 1, count do
        results[index] = self:roll()
    end
    return results
end

function LootRoller:getPity()
    assert(not self.destroyed, "LootRoller has been destroyed")
    if self.pity == nil then
        return nil
    end
    return {
        counter = self.counter,
        threshold = self.pity.threshold,
        remaining = self.pity.threshold - self.counter,
    }
end

function LootRoller:setPity(counter)
    assert(not self.destroyed, "LootRoller has been destroyed")
    assert(self.pity ~= nil, "LootRoller has no pity configuration")
    assert(
        isFiniteNumber(counter) and counter >= 0 and math.floor(counter) == counter and counter < self.pity.threshold,
        "LootRoller pity counter must be an integer in [0, threshold)"
    )
    self.counter = counter
end

function LootRoller:resetPity()
    assert(not self.destroyed, "LootRoller has been destroyed")
    self.counter = 0
end

-- Player-facing odds derived from the same config the server rolls against.
function LootRoller:getOdds()
    assert(not self.destroyed, "LootRoller has been destroyed")
    local odds = table.create(#self.entries)
    for index = 1, #self.entries do
        local entry = self.entries[index]
        odds[index] = {
            id = entry.id,
            rarity = entry.rarity,
            weight = entry.weight,
            probability = entry.weight / self.totalWeight,
            min = entry.min,
            max = entry.max,
        }
    end
    return odds
end

function LootRoller:destroy()
    self.destroyed = true
    self.entries = {}
    self.byId = {}
    self.byRarity = {}
    self.pity = nil
    self.totalWeight = 0
    self.counter = 0
    self.rng = function()
        error("LootRoller has been destroyed")
    end
end

return LootRoller
