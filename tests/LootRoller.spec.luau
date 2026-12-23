--!nocheck
-- tests/LootRoller.spec.luau
-- Runtime contract checks for patterns/LootRoller.luau: startup validation,
-- weighted boundaries, bounded integer quantities, RNG fail-closed behavior,
-- pity/guarantee transitions, published odds, rollMany, and destroy().

local Harness = require("./harness")
local LootRoller = require("../patterns/LootRoller")

local h = Harness.new("LootRoller")

local function baseEntries()
    return {
        { id = "coins", rarity = "common", weight = 70, min = 5, max = 15 },
        { id = "iron_sword", rarity = "rare", weight = 25, min = 1, max = 1 },
        { id = "ember_relic", rarity = "legendary", weight = 5, min = 1, max = 1 },
    }
end

-- RNG stub that returns scripted values in order and counts how many were read.
local function scripted(values)
    local index = 0
    local rng = function()
        index += 1
        return values[index]
    end
    return rng, function()
        return index
    end
end

local function constant(value)
    return function()
        return value
    end
end

-- Startup validation ---------------------------------------------------------

h:eq(LootRoller.validate(baseEntries()), true, "valid table")
h:eq(
    LootRoller.validate(baseEntries(), {
        rng = constant(0),
        pity = { threshold = 5, rarity = "legendary" },
    }),
    true,
    "valid table with rng and rarity pity"
)
h:eq(
    LootRoller.validate(baseEntries(), { pity = { threshold = 2, entryId = "iron_sword" } }),
    true,
    "valid entryId pity"
)
h:eq(LootRoller.validate(baseEntries(), { counter = 2 }), true, "counter is accepted without pity")
h:eq(LootRoller.validate({}), false, "empty table")
h:eq(LootRoller.validate({ { "not a table entry" } }), false, "entry must be a table")
h:eq(LootRoller.validate({ { weight = 1 } }), false, "entry needs an id")
h:eq(LootRoller.validate({ { id = "", weight = 1 } }), false, "empty id")
h:eq(
    LootRoller.validate({ { id = "a", weight = 1 }, { id = "a", weight = 1 } }),
    false,
    "duplicate ids"
)
h:eq(LootRoller.validate({ { id = "a", weight = 0 } }), false, "zero weight")
h:eq(LootRoller.validate({ { id = "a", weight = -5 } }), false, "negative weight")
h:eq(LootRoller.validate({ { id = "a", weight = 0 / 0 } }), false, "NaN weight")
h:eq(LootRoller.validate({ { id = "a", weight = math.huge } }), false, "infinite weight")
h:eq(LootRoller.validate({ { id = "a", weight = 1, rarity = "" } }), false, "empty rarity")
h:eq(LootRoller.validate({ { id = "a", weight = 1, min = 0 } }), false, "min must be positive")
h:eq(LootRoller.validate({ { id = "a", weight = 1, min = 1.5 } }), false, "min must be an integer")
h:eq(LootRoller.validate({ { id = "a", weight = 1, min = 3, max = 2 } }), false, "max below min")
h:eq(LootRoller.validate({ { id = "a", weight = 1, max = 1000001 } }), false, "max above 1e6")
h:eq(LootRoller.validate({ { id = "a", weight = 1, min = 1, max = 1 } }), true, "exact quantity is valid")

local tooMany = {}
for index = 1, 257 do
    tooMany[index] = { id = "e" .. index, weight = 1 }
end
h:eq(LootRoller.validate(tooMany), false, "more than 256 entries")

h:eq(LootRoller.validate(baseEntries(), "nope"), false, "options must be a table")
h:eq(LootRoller.validate(baseEntries(), { rng = 5 }), false, "rng must be a function")
h:eq(
    LootRoller.validate(baseEntries(), { pity = { threshold = 0, rarity = "legendary" } }),
    false,
    "pity threshold must be a positive integer"
)
h:eq(
    LootRoller.validate(baseEntries(), { pity = { threshold = 1.5, rarity = "legendary" } }),
    false,
    "pity threshold must be whole"
)
h:eq(LootRoller.validate(baseEntries(), { pity = { threshold = 2 } }), false, "pity needs a target")
h:eq(
    LootRoller.validate(baseEntries(), { pity = { threshold = 2, entryId = "coins", rarity = "legendary" } }),
    false,
    "pity takes one target, not both"
)
h:eq(
    LootRoller.validate(baseEntries(), { pity = { threshold = 2, entryId = "missing" } }),
    false,
    "pity entryId must exist"
)
h:eq(
    LootRoller.validate(baseEntries(), { pity = { threshold = 2, rarity = "mythic" } }),
    false,
    "pity rarity needs entries"
)
h:eq(
    LootRoller.validate(baseEntries(), { pity = { threshold = 3, rarity = "legendary" }, counter = -1 }),
    false,
    "counter cannot be negative"
)
h:eq(
    LootRoller.validate(baseEntries(), { pity = { threshold = 3, rarity = "legendary" }, counter = 1.5 }),
    false,
    "counter must be whole"
)
h:eq(
    LootRoller.validate(baseEntries(), { pity = { threshold = 3, rarity = "legendary" }, counter = 3 }),
    false,
    "counter must stay below the threshold"
)

h:raises(function()
    LootRoller.new({})
end, "at least one entry", "new rejects an empty table")
h:raises(function()
    LootRoller.new(baseEntries(), { rng = 5 })
end, "rng must be a function", "new rejects a non-function rng")
h:raises(function()
    LootRoller.new(baseEntries(), { pity = { threshold = 2, rarity = "mythic" } })
end, "has no entries", "new rejects an empty pity bucket")
h:raises(function()
    LootRoller.new(baseEntries(), { pity = { threshold = 2, rarity = "legendary" }, counter = 2 })
end, "must be < pity.threshold", "new rejects a counter at the threshold")

-- Weighted pick boundaries ---------------------------------------------------

local boundaryEntries = {
    { id = "alpha", weight = 0.5 },
    { id = "beta", weight = 0.25 },
    { id = "gamma", weight = 0.25 },
}
local boundaryRng, boundaryCalls = scripted({ 0.25, 0.5, 0.75, 0.999999 })
local boundary = LootRoller.new(boundaryEntries, { rng = boundaryRng })
h:eq(boundary:roll().id, "alpha", "0.25 lands in alpha")
h:eq(boundary:roll().id, "beta", "0.5 is the first beta boundary")
h:eq(boundary:roll().id, "gamma", "0.75 is the first gamma boundary")
h:eq(boundary:roll().id, "gamma", "top of the interval clamps to the last entry")
h:eq(boundaryCalls(), 4, "fixed-quantity entries read one RNG value per roll")
h:eq(boundary:getOdds()[1].probability, 0.5, "alpha odds")
h:eq(boundary:getOdds()[2].probability, 0.25, "beta odds")
h:eq(boundary:getOdds()[3].probability, 0.25, "gamma odds")

local lowRng, lowCalls = scripted({ 0, 0 })
local low = LootRoller.new(baseEntries(), { rng = lowRng })
local lowRoll = low:roll()
h:eq(lowRoll.id, "coins", "weight 70 starts at target 0")
h:eq(lowRoll.rarity, "common", "rarity comes from the entry")
h:eq(lowRoll.quantity, 5, "quantity 0 maps to min")
h:eq(lowRoll.pity, false, "no pity configured")
h:eq(lowCalls(), 2, "variable quantity reads a second RNG value")

local highRng = scripted({ 0.699999999, 0.999999999 })
local high = LootRoller.new(baseEntries(), { rng = highRng })
local highRoll = high:roll()
h:eq(highRoll.id, "coins", "just below the 70 boundary is still coins")
h:eq(highRoll.quantity, 15, "top of the quantity roll maps to max")

local midRng = scripted({ 0.42, 0.42 })
local mid = LootRoller.new(baseEntries(), { rng = midRng })
local midRoll = mid:roll()
h:eq(midRoll.id, "coins", "0.42 picks the heaviest entry")
h:eq(midRoll.quantity, 9, "0.42 inside 5..15 floors to 9")

local swordRng, swordCalls = scripted({ 0.8 })
local sword = LootRoller.new(baseEntries(), { rng = swordRng })
local swordRoll = sword:roll()
h:eq(swordRoll.id, "iron_sword", "0.8 lands in the second bucket")
h:eq(swordRoll.rarity, "rare", "second bucket rarity")
h:eq(swordRoll.quantity, 1, "fixed quantity ignores extra randomness")
h:eq(swordCalls(), 1, "fixed quantity reads one RNG value")

local relicRng, relicCalls = scripted({ 0.96 })
local relic = LootRoller.new(baseEntries(), { rng = relicRng })
local relicRoll = relic:roll()
h:eq(relicRoll.id, "ember_relic", "0.96 lands in the last bucket")
h:eq(relicRoll.rarity, "legendary", "last bucket rarity")
h:eq(relicCalls(), 1, "last bucket fixed quantity reads one value")

local freshRng = scripted({ 0.8, 0.8 })
local fresh = LootRoller.new(baseEntries(), { rng = freshRng })
local firstResult = fresh:roll()
firstResult.id = "mutated"
firstResult.quantity = 999
local secondResult = fresh:roll()
h:eq(secondResult.id, "iron_sword", "mutating a returned drop cannot alter the roller")
h:eq(secondResult.quantity, 1, "mutating a returned quantity cannot alter the roller")

local customEntries = baseEntries()
local customRng = scripted({ 0.8, 0.8 })
local custom = LootRoller.new(customEntries, { rng = customRng })
customEntries[1].weight = 0.0001
h:eq(custom:roll().id, "iron_sword", "new copies weights at construction")
h:eq(custom:getOdds()[1].weight, 70, "published odds keep the copied weight")

-- RNG fail-closed behavior ---------------------------------------------------

local badOutputs = {
    { "one", 1 },
    { "above one", 1.000001 },
    { "negative", -0.000001 },
    { "NaN", 0 / 0 },
    { "positive infinity", math.huge },
    { "negative infinity", -math.huge },
    { "number-like string", "0.5" },
    { "boolean", true },
    { "table", {} },
    { "nil", nil },
}
for _, case in ipairs(badOutputs) do
    local bad = LootRoller.new(baseEntries(), {
        rng = function()
            return case[2]
        end,
    })
    h:raises(function()
        bad:roll()
    end, "finite number in [0, 1)", "rng output rejected: " .. case[1])
end

local zeroEdge = LootRoller.new(boundaryEntries, { rng = constant(0) })
h:eq(zeroEdge:roll().id, "alpha", "0 is a valid rng output")
local topEdge = LootRoller.new(boundaryEntries, { rng = constant(0.999999) })
h:eq(topEdge:roll().id, "gamma", "values below 1 are valid rng outputs")

local counterRng = scripted({ 2, 0.8 })
local counterRoller = LootRoller.new(baseEntries(), {
    rng = counterRng,
    pity = { threshold = 3, rarity = "legendary" },
})
local okBadRoll = pcall(function()
    counterRoller:roll()
end)
h:eq(okBadRoll, false, "invalid pick RNG makes roll raise")
h:eq(counterRoller:getPity().counter, 0, "a rejected pick leaves the pity counter untouched")
h:eq(counterRoller:roll().id, "iron_sword", "the roller still works after a rejected pick")

-- Pity and guarantee ---------------------------------------------------------

local noPity = LootRoller.new(baseEntries(), { rng = constant(0.8) })
h:eq(noPity:getPity(), nil, "no pity configuration reports nil")
noPity:resetPity()
h:eq(noPity:getPity(), nil, "resetPity is harmless without pity")
h:raises(function()
    noPity:setPity(1)
end, "no pity configuration", "setPity requires a pity configuration")

local naturalRng = scripted({ 0.8, 0.8, 0.8 })
local natural = LootRoller.new(baseEntries(), {
    rng = naturalRng,
    pity = { threshold = 2, rarity = "rare" },
})
local naturalA = natural:roll()
h:eq(naturalA.id, "iron_sword", "natural hit picks the rare entry")
h:eq(naturalA.pity, false, "natural hit is not forced")
h:eq(natural:getPity().counter, 0, "a natural rarity match resets the counter")
local naturalB = natural:roll()
h:eq(naturalB.pity, false, "a natural hit on every roll never forces")
h:eq(natural:getPity().counter, 0, "counter stays at zero across natural hits")
local naturalC = natural:roll()
h:eq(naturalC.id, "iron_sword", "still rolling normally")
local naturalPity = natural:getPity()
h:eq(naturalPity.threshold, 2, "getPity reports the threshold")
h:eq(naturalPity.remaining, 2, "getPity reports the rolls left before forcing")

local forcedRng = scripted({ 0.8, 0.8, 0.8 })
local forced = LootRoller.new(baseEntries(), {
    rng = forcedRng,
    pity = { threshold = 2, rarity = "legendary" },
})
local forcedA = forced:roll()
h:eq(forcedA.id, "iron_sword", "non-matching rare does not reset a legendary pity")
h:eq(forcedA.pity, false, "first roll is not forced")
local afterA = forced:getPity()
h:eq(afterA.counter, 1, "miss increments the counter")
h:eq(afterA.remaining, 1, "one more miss triggers the guarantee")
local forcedB = forced:roll()
h:eq(forcedB.id, "ember_relic", "second roll is forced into the legendary pool")
h:eq(forcedB.pity, true, "forced roll reports pity")
h:eq(forcedB.quantity, 1, "forced roll keeps entry quantity rules")
h:eq(forced:getPity().counter, 0, "forced roll resets the counter")
local forcedC = forced:roll()
h:eq(forcedC.id, "iron_sword", "the roll after a guarantee is a normal roll again")
h:eq(forcedC.pity, false, "roll after a guarantee is not forced")
h:eq(forced:getPity().counter, 1, "counter restarts after the guarantee")

local thresholdOne = LootRoller.new(baseEntries(), {
    rng = scripted({ 0, 0.8 }),
    pity = { threshold = 1, rarity = "legendary" },
})
local firstForced = thresholdOne:roll()
h:eq(firstForced.id, "ember_relic", "threshold 1 forces the very first roll")
h:eq(firstForced.pity, true, "threshold 1 marks the first roll as forced")
h:eq(thresholdOne:getPity().counter, 0, "threshold 1 resets after forcing")

local entryRng, entryCalls = scripted({ 0.1, 0.1, 0.1 })
local entryPity = LootRoller.new(baseEntries(), {
    rng = entryRng,
    pity = { threshold = 2, entryId = "iron_sword" },
})
local entryA = entryPity:roll()
h:eq(entryA.id, "coins", "entryId pity does not match other entries")
h:eq(entryA.quantity, 6, "coin quantity still rolls normally")
h:eq(entryA.pity, false, "first roll is natural")
h:eq(entryPity:getPity().counter, 1, "entryId miss increments the counter")
local entryB = entryPity:roll()
h:eq(entryB.id, "iron_sword", "entryId pity forces that exact entry")
h:eq(entryB.rarity, "rare", "forced entry keeps its rarity")
h:eq(entryB.pity, true, "entryId guarantee reports pity")
h:eq(entryPity:getPity().counter, 0, "entryId guarantee resets the counter")
h:eq(entryCalls(), 3, "the forced roll reads one weighted pick value from its pool")

local startRng = scripted({ 0.8 })
local preloaded = LootRoller.new(baseEntries(), {
    rng = startRng,
    pity = { threshold = 3, rarity = "legendary" },
    counter = 2,
})
local preloadedPity = preloaded:getPity()
h:eq(preloadedPity.counter, 2, "options.counter seeds the pity counter")
h:eq(preloadedPity.remaining, 1, "seeded counter shortens the guarantee wait")
local preloadedRoll = preloaded:roll()
h:eq(preloadedRoll.id, "ember_relic", "seeded counter forces on the next roll")
h:eq(preloadedRoll.pity, true, "seeded guarantee reports pity")

local setRng = scripted({ 0.8, 0.8 })
local setter = LootRoller.new(baseEntries(), {
    rng = setRng,
    pity = { threshold = 4, rarity = "legendary" },
})
setter:setPity(3)
h:eq(setter:getPity().remaining, 1, "setPity moves the counter")
h:raises(function()
    setter:setPity(4)
end, "must be an integer in [0, threshold)", "setPity rejects the threshold itself")
h:raises(function()
    setter:setPity(-1)
end, "must be an integer in [0, threshold)", "setPity rejects negatives")
h:raises(function()
    setter:setPity(1.5)
end, "must be an integer in [0, threshold)", "setPity rejects fractions")
h:raises(function()
    setter:setPity("2")
end, "must be an integer in [0, threshold)", "setPity rejects strings")
h:eq(setter:getPity().counter, 3, "failed setPity leaves the counter alone")
local setterRoll = setter:roll()
h:eq(setterRoll.pity, true, "counter set to threshold - 1 forces the next roll")
h:eq(setterRoll.id, "ember_relic", "forced roll comes from the legendary pool")

local resetRng = scripted({ 0.8, 0.8 })
local resetter = LootRoller.new(baseEntries(), {
    rng = resetRng,
    pity = { threshold = 3, rarity = "legendary" },
})
resetter:setPity(2)
resetter:resetPity()
h:eq(resetter:getPity().counter, 0, "resetPity clears the counter")
local afterReset = resetter:roll()
h:eq(afterReset.pity, false, "reset counter does not force the next roll")
h:eq(afterReset.id, "iron_sword", "roll after reset is a normal pick")
h:eq(resetter:getPity().counter, 1, "counter increments normally after a reset")

-- Published odds -------------------------------------------------------------

local oddsRoller = LootRoller.new(baseEntries())
local odds = oddsRoller:getOdds()
h:eq(#odds, 3, "one odds row per entry")
h:eq(odds[1].id, "coins", "odds keep table order: first")
h:eq(odds[2].id, "iron_sword", "odds keep table order: second")
h:eq(odds[3].id, "ember_relic", "odds keep table order: third")
h:eq(odds[1].rarity, "common", "odds rarity")
h:eq(odds[1].weight, 70, "odds weight")
h:near(odds[1].probability, 0.70, 1e-12, "coins probability")
h:eq(odds[1].min, 5, "odds min")
h:eq(odds[1].max, 15, "odds max")
h:near(odds[2].probability, 0.25, 1e-12, "iron_sword probability")
h:eq(odds[2].min, 1, "fixed entry min")
h:eq(odds[2].max, 1, "fixed entry max")
h:near(odds[3].probability, 0.05, 1e-12, "ember_relic probability")
h:eq(odds[3].rarity, "legendary", "odds rarity for the last row")

local defaultOdds = LootRoller.new({ { id = "gem", weight = 3 } }):getOdds()
h:eq(defaultOdds[1].rarity, nil, "rarity is optional")
h:eq(defaultOdds[1].min, 1, "default min is 1")
h:eq(defaultOdds[1].max, 1, "default max follows min")
h:eq(defaultOdds[1].probability, 1, "single entry has probability 1")

odds[1].id = "tampered"
odds[1].probability = 0
odds[1].min = 100
local oddsAgain = oddsRoller:getOdds()
h:eq(oddsAgain[1].id, "coins", "odds rows are copies")
h:near(oddsAgain[1].probability, 0.70, 1e-12, "tampered probability does not leak")
h:eq(oddsAgain[1].min, 5, "tampered min does not leak")
local gemRoller = LootRoller.new({ { id = "gem", weight = 3 } }, { rng = constant(0) })
local gemRoll = gemRoller:roll()
h:eq(gemRoll.id, "gem", "single-entry roll works")
h:eq(gemRoll.rarity, nil, "roll reports missing rarity as nil")
h:eq(gemRoll.quantity, 1, "default fixed quantity is 1")

-- rollMany -------------------------------------------------------------------

local manyRoller = LootRoller.new(baseEntries(), { rng = constant(0.8) })
local many = manyRoller:rollMany(3)
h:eq(type(many), "table", "rollMany returns a table")
h:eq(#many, 3, "rollMany returns the requested count")
for index = 1, 3 do
    h:eq(many[index].id, "iron_sword", "rollMany result " .. index .. " matches the RNG")
    h:eq(many[index].pity, false, "rollMany result " .. index .. " is not forced")
end
h:neq(many[1], many[2], "each rollMany result is its own table")

local hundred = LootRoller.new({ { id = "token", weight = 1 } }, { rng = constant(0.5) }):rollMany(100)
h:eq(type(hundred), "table", "rollMany accepts the maximum of 100")
h:eq(#hundred, 100, "maximum rollMany returns 100 results")

local invalidCounts = { 0, 101, -1, 1.5, "2", true }
for _, badCount in ipairs(invalidCounts) do
    local list, reason = manyRoller:rollMany(badCount)
    h:eq(list, nil, "rollMany rejects count " .. tostring(badCount))
    h:eq(reason, "invalid_count", "rollMany reason for count " .. tostring(badCount))
end
local nilList, nilReason = manyRoller:rollMany(nil)
h:eq(nilList, nil, "rollMany rejects nil")
h:eq(nilReason, "invalid_count", "rollMany reason for nil")

local lazyRng, lazyCalls = scripted({})
local lazy = LootRoller.new(baseEntries(), { rng = lazyRng })
local lazyList = lazy:rollMany(0)
h:eq(lazyList, nil, "invalid rollMany returns nothing")
h:eq(lazyCalls(), 0, "invalid rollMany reads no RNG values")

-- destroy --------------------------------------------------------------------

local doomed = LootRoller.new(baseEntries(), {
    rng = constant(0.8),
    pity = { threshold = 3, rarity = "legendary" },
})
doomed:destroy()
h:eq(pcall(function()
    doomed:destroy()
end), true, "destroy is idempotent")
h:raises(function()
    doomed:roll()
end, "has been destroyed", "roll after destroy")
h:raises(function()
    doomed:rollMany(1)
end, "has been destroyed", "rollMany after destroy")
h:raises(function()
    doomed:getOdds()
end, "has been destroyed", "getOdds after destroy")
h:raises(function()
    doomed:getPity()
end, "has been destroyed", "getPity after destroy")
h:raises(function()
    doomed:setPity(0)
end, "has been destroyed", "setPity after destroy")
h:raises(function()
    doomed:resetPity()
end, "has been destroyed", "resetPity after destroy")

h:finish()
