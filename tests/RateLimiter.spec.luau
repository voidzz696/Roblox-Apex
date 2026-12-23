--!nocheck
-- tests/RateLimiter.spec.luau
-- Runtime contract checks for patterns/RateLimiter.luau: option validation,
-- atomic token consumption, continuous refill and capping, peek without
-- mutation, LRU eviction at maxKeys, clock rollback and clock failure,
-- reset/clear, and destroy().

local Harness = require("./harness")
local RateLimiter = require("../patterns/RateLimiter")

local h = Harness.new("RateLimiter")

-- Manual clock stub: tests set `now` directly.
local function manualClock(start)
    local state = { now = start or 0, mode = "ok" }
    local clock = function()
        if state.mode == "throw" then
            error("clock unavailable")
        elseif state.mode == "nan" then
            return 0 / 0
        elseif state.mode == "inf" then
            return math.huge
        end
        return state.now
    end
    return clock, state
end

local function makeLimiter(options)
    local clock, state = manualClock(0)
    local merged = { capacity = 3, refillPerSecond = 1, clock = clock }
    if options ~= nil then
        for key, value in pairs(options) do
            merged[key] = value
        end
    end
    return RateLimiter.new(merged), state
end

-- Option validation ----------------------------------------------------------

h:raises(function()
    RateLimiter.new(nil)
end, "needs an options table", "options table required")
h:raises(function()
    RateLimiter.new({})
end, "capacity must be a positive integer", "capacity required")
h:raises(function()
    RateLimiter.new({ capacity = 0, refillPerSecond = 1 })
end, "capacity must be a positive integer", "capacity zero")
h:raises(function()
    RateLimiter.new({ capacity = -2, refillPerSecond = 1 })
end, "capacity must be a positive integer", "capacity negative")
h:raises(function()
    RateLimiter.new({ capacity = 1.5, refillPerSecond = 1 })
end, "capacity must be a positive integer", "capacity fractional")
h:raises(function()
    RateLimiter.new({ capacity = 1000001, refillPerSecond = 1 })
end, "capacity must be a positive integer", "capacity above the cap")
h:raises(function()
    RateLimiter.new({ capacity = 1 })
end, "refillPerSecond must be finite", "refill required")
h:raises(function()
    RateLimiter.new({ capacity = 1, refillPerSecond = 0 })
end, "refillPerSecond must be finite", "refill zero")
h:raises(function()
    RateLimiter.new({ capacity = 1, refillPerSecond = -1 })
end, "refillPerSecond must be finite", "refill negative")
h:raises(function()
    RateLimiter.new({ capacity = 1, refillPerSecond = math.huge })
end, "refillPerSecond must be finite", "refill infinite")
h:raises(function()
    RateLimiter.new({ capacity = 1, refillPerSecond = 0 / 0 })
end, "refillPerSecond must be finite", "refill NaN")
h:raises(function()
    RateLimiter.new({ capacity = 1, refillPerSecond = 1000001 })
end, "refillPerSecond must be finite", "refill above the cap")
h:raises(function()
    RateLimiter.new({ capacity = 1, refillPerSecond = 1, maxKeys = 0 })
end, "maxKeys must be a positive integer", "maxKeys zero")
h:raises(function()
    RateLimiter.new({ capacity = 1, refillPerSecond = 1, maxKeys = 1.5 })
end, "maxKeys must be a positive integer", "maxKeys fractional")
h:raises(function()
    RateLimiter.new({ capacity = 1, refillPerSecond = 1, maxKeys = 100001 })
end, "maxKeys must be a positive integer", "maxKeys above the cap")
h:raises(function()
    RateLimiter.new({ capacity = 1, refillPerSecond = 1, clock = 5 })
end, "clock must be a function", "clock must be callable")

local edgeLimiter = RateLimiter.new({
    capacity = 1000000,
    refillPerSecond = 1000000,
    maxKeys = 100000,
    clock = function()
        return 0
    end,
})
h:eq(edgeLimiter:getKeyCount(), 0, "maximum option values are accepted")
h:eq(edgeLimiter.maxKeys, 100000, "maxKeys is stored")
h:eq(RateLimiter.new({ capacity = 1, refillPerSecond = 1 }).maxKeys, 4096, "maxKeys defaults to 4096")

-- Key and cost validation ----------------------------------------------------

local limiter = RateLimiter.new({ capacity = 3, refillPerSecond = 1, clock = manualClock(0) })
h:raises(function()
    limiter:consume("")
end, "key must be a non-empty string", "empty key")
h:raises(function()
    limiter:consume(42)
end, "key must be a non-empty string", "numeric key")
h:raises(function()
    limiter:consume(string.rep("k", 129))
end, "key must be a non-empty string", "overlong key")
h:raises(function()
    limiter:consume("k", 0)
end, "cost must be a positive integer", "zero cost")
h:raises(function()
    limiter:consume("k", -1)
end, "cost must be a positive integer", "negative cost")
h:raises(function()
    limiter:consume("k", 1.5)
end, "cost must be a positive integer", "fractional cost")
h:raises(function()
    limiter:consume("k", 4)
end, "cost must be a positive integer", "cost above capacity")
h:raises(function()
    limiter:consume("k", "1")
end, "cost must be a positive integer", "string cost")
h:raises(function()
    limiter:peek("", 1)
end, "key must be a non-empty string", "peek validates empty key")
h:raises(function()
    limiter:peek("k", 0)
end, "cost must be a positive integer", "peek validates cost")
h:raises(function()
    limiter:reset("")
end, "key must be a non-empty string", "reset validates key")
h:eq(limiter:getKeyCount(), 0, "failed validation creates no buckets")
h:eq(limiter:consume(string.rep("k", 128)), true, "a 128-character key is accepted")
h:eq(limiter:getKeyCount(), 1, "a 128-character key creates a bucket")
limiter:clear()

-- Consumption, denial, and refill ---------------------------------------------

local bucket, state = makeLimiter({ capacity = 3, refillPerSecond = 1 })
local allowed, retryAfter, remaining = bucket:consume("player-1")
h:eq(allowed, true, "a new key starts full")
h:eq(retryAfter, 0, "allowed calls need no retry delay")
h:eq(remaining, 2, "allowed call reports the floored remainder")
allowed, retryAfter, remaining = bucket:consume("player-1", 2)
h:eq(allowed, true, "a cost equal to remaining tokens is allowed")
h:eq(retryAfter, 0, "second allowed call has no delay")
h:eq(remaining, 0, "bucket is now empty")
allowed, retryAfter, remaining = bucket:consume("player-1")
h:eq(allowed, false, "empty bucket denies")
h:near(retryAfter, 1, 1e-9, "default cost needs one second at one token per second")
h:eq(remaining, 0, "denied call reports zero remaining")
allowed, retryAfter, remaining = bucket:consume("player-1", 2)
h:eq(allowed, false, "empty bucket denies a larger cost")
h:near(retryAfter, 2, 1e-9, "deficit scales the retry delay")
h:eq(remaining, 0, "denied larger cost reports zero remaining")

state.now = 0.75
allowed, retryAfter, remaining = bucket:consume("player-1")
h:eq(allowed, false, "fractional tokens below cost deny")
h:near(retryAfter, 0.25, 1e-9, "retry delay counts only the missing fraction")
h:eq(remaining, 0, "floor of fractional tokens is zero")
h:eq(bucket:getKeyCount(), 1, "failed consumes keep the bucket")

state.now = 1
allowed, retryAfter, remaining = bucket:consume("player-1")
h:eq(allowed, true, "one full second refills one token")
h:eq(retryAfter, 0, "refilled consume has no delay")
h:eq(remaining, 0, "refilled token is spent immediately")

state.now = 10
allowed, retryAfter, remaining = bucket:consume("player-1", 3)
h:eq(allowed, true, "refill caps at capacity, not wall-clock elapsed")
h:eq(remaining, 0, "full bucket spends down to zero")

local fractional, fractionalState = makeLimiter({ capacity = 3, refillPerSecond = 2.5 })
allowed, retryAfter, remaining = fractional:consume("k")
h:eq(allowed, true, "fractional limiter starts full")
h:eq(remaining, 2, "integer remainder after first consume")
fractionalState.now = 0.2
allowed, retryAfter, remaining = fractional:consume("k")
h:eq(allowed, true, "fractional refill is spendable")
h:eq(remaining, 1, "remainder floors 1.5 tokens to 1")
fractionalState.now = 0.2
allowed, retryAfter, remaining = fractional:consume("k")
h:eq(allowed, true, "half a token still covers cost 1 when 1.5 remain")
h:eq(remaining, 0, "remainder floors the leftover 0.5 tokens to 0")
allowed, retryAfter, remaining = fractional:consume("k")
h:eq(allowed, false, "half token is not enough for cost 1")
h:near(retryAfter, 0.2, 1e-9, "half token needs 0.2 seconds at 2.5 per second")
h:eq(remaining, 0, "denied call still reports floored 0.5 tokens as 0")

-- A denied consume must not spend tokens: capacity 2, refill 1.
local atomic, atomicState = makeLimiter({ capacity = 2, refillPerSecond = 1 })
allowed, _, remaining = atomic:consume("k")
h:eq(allowed, true, "atomic setup: first token allowed")
h:eq(remaining, 1, "atomic setup: one token left")
allowed, retryAfter, remaining = atomic:consume("k", 2)
h:eq(allowed, false, "cost 2 denied with one token left")
h:near(retryAfter, 1, 1e-9, "denied cost 2 needs one second")
h:eq(remaining, 1, "denied call leaves the remaining token")
allowed, _, remaining = atomic:consume("k")
h:eq(allowed, true, "the untouched token is still spendable")
h:eq(remaining, 0, "spending the untouched token empties the bucket")

-- Peek without mutation ------------------------------------------------------

local peeking = RateLimiter.new({ capacity = 2, refillPerSecond = 2, clock = manualClock(0) })
local peekAllowed, peekRetry, peekRemaining = peeking:peek("ghost", 2)
h:eq(peekAllowed, true, "peek on an unknown key reports a full bucket")
h:eq(peekRetry, 0, "peek on an unknown key has no delay")
h:eq(peekRemaining, 2, "peek on an unknown key reports capacity")
h:eq(peeking:getKeyCount(), 0, "peek never creates a bucket")

local peekClock, peekState = manualClock(0)
local peeking2 = RateLimiter.new({ capacity = 2, refillPerSecond = 2, clock = peekClock })
h:eq(peeking2:consume("k"), true, "peeking setup: first consume")
h:eq(peeking2:consume("k"), true, "peeking setup: second consume")
h:eq(peeking2:getKeyCount(), 1, "peeking setup: one bucket")

peekAllowed, peekRetry, peekRemaining = peeking2:peek("k", 1)
h:eq(peekAllowed, false, "peek sees the empty bucket")
h:near(peekRetry, 0.5, 1e-9, "peek computes the wait for one token")
h:eq(peekRemaining, 0, "peek reports zero remaining")
peekAllowed, peekRetry, peekRemaining = peeking2:peek("k", 1)
h:eq(peekAllowed, false, "repeated peek does not accrue tokens")
h:near(peekRetry, 0.5, 1e-9, "repeated peek gives the same wait")

peekState.now = 0.25
peekAllowed, peekRetry, peekRemaining = peeking2:peek("k", 1)
h:eq(peekAllowed, false, "peek sees a quarter token as insufficient")
h:near(peekRetry, 0.25, 1e-9, "peek reports one quarter second for the missing half token")
peekAllowed, peekRetry, peekRemaining = peeking2:peek("k", 2)
h:eq(peekAllowed, false, "peek with cost 2 is denied")
h:near(peekRetry, 0.75, 1e-9, "peek cost 2 waits 0.75 seconds for the missing 1.5 tokens")

peekState.now = 0.5
peekAllowed, peekRetry, peekRemaining = peeking2:peek("k", 1)
h:eq(peekAllowed, true, "peek allows once the token refills")
h:eq(peekRetry, 0, "allowed peek has no delay")
h:eq(peekRemaining, 1, "peek reports the full token before it is spent")
local consumeAllowed, _, consumeRemaining = peeking2:consume("k")
h:eq(consumeAllowed, true, "consume still sees one token at 0.5 seconds")
h:eq(consumeRemaining, 0, "consume spent the refilled token")

-- Clock rollback and clock failure -------------------------------------------

local rollback, rollbackState = makeLimiter({ capacity = 2, refillPerSecond = 1 })
rollbackState.now = 10
h:eq(rollback:consume("k", 2), true, "rollback setup: bucket drained at time 10")
rollbackState.now = 5
allowed, retryAfter, remaining = rollback:consume("k")
h:eq(allowed, false, "rolling the clock back grants no tokens")
h:near(retryAfter, 1, 1e-9, "rollback denial waits for a full token")
h:eq(remaining, 0, "rollback leaves zero tokens")
rollbackState.now = 5.5
allowed, retryAfter, remaining = rollback:consume("k")
h:eq(allowed, false, "half a second after rollback is still short")
h:near(retryAfter, 0.5, 1e-9, "half a second counts from the rolled-back origin")
rollbackState.now = 6
allowed, retryAfter, remaining = rollback:consume("k")
h:eq(allowed, true, "refill resumes from the new, earlier origin")
h:eq(remaining, 0, "token earned from the rolled-back origin is spent")

local guarded, guardedState = makeLimiter({ capacity = 2, refillPerSecond = 1, maxKeys = 2 })
guardedState.now = 0
h:eq(guarded:consume("a"), true, "guarded setup: key a allowed")
guardedState.mode = "throw"
allowed, retryAfter, remaining = guarded:consume("a")
h:eq(allowed, false, "throwing clock fails closed")
h:eq(retryAfter, 1, "throwing clock reports a retry delay")
h:eq(remaining, 0, "throwing clock reports zero remaining")
allowed, retryAfter, remaining = guarded:consume("b")
h:eq(allowed, false, "throwing clock denies a new key too")
h:eq(guarded:getKeyCount(), 1, "throwing clock creates no bucket for the new key")
h:eq(guarded:reset("a"), false, "throwing clock makes reset return false")
h:eq(guarded:peek("a"), false, "throwing clock fails closed on peek")
guardedState.mode = "nan"
allowed, retryAfter, remaining = guarded:consume("a")
h:eq(allowed, false, "NaN clock fails closed")
h:eq(retryAfter, 1, "NaN clock reports a retry delay")
h:eq(remaining, 0, "NaN clock reports zero remaining")
guardedState.mode = "inf"
allowed, retryAfter, remaining = guarded:peek("a")
h:eq(allowed, false, "infinite clock fails closed on peek")
h:eq(retryAfter, 1, "infinite clock reports a retry delay")
h:eq(remaining, 0, "infinite clock reports zero remaining")
guardedState.mode = "ok"
allowed, _, remaining = guarded:consume("a")
h:eq(allowed, true, "the bucket survives failed clock reads unchanged")
h:eq(remaining, 0, "only the one real token was spent across the failed reads")

-- reset ----------------------------------------------------------------------

local resetLimiter, resetState = makeLimiter({ capacity = 2, refillPerSecond = 1 })
resetState.now = 0
h:eq(resetLimiter:consume("k", 2), true, "reset setup: bucket drained")
h:eq(resetLimiter:consume("k"), false, "reset setup: bucket is empty")
h:eq(resetLimiter:reset("missing"), false, "reset rejects an unknown key")
h:eq(resetLimiter:getKeyCount(), 1, "failed reset does not create a bucket")
h:eq(resetLimiter:reset("k"), true, "reset refills an existing key")
h:eq(resetLimiter:peek("k", 2), true, "reset key is full again")
h:eq(resetLimiter:consume("k", 2), true, "reset key can spend its full capacity")
resetState.mode = "throw"
h:eq(resetLimiter:reset("k"), false, "reset fails closed on a bad clock")
resetState.mode = "ok"
local afterResetPeek = resetLimiter:peek("k", 2)
h:eq(afterResetPeek, false, "failed reset did not refill the key")

-- LRU eviction at maxKeys ----------------------------------------------------

local lru, lruState = makeLimiter({ capacity = 1, refillPerSecond = 0.1, maxKeys = 2 })
lruState.now = 0
h:eq(lru:consume("a"), true, "lru setup: a allowed at t=0")
lruState.now = 1
h:eq(lru:consume("b"), true, "lru setup: b allowed at t=1")
lruState.now = 2
allowed, retryAfter, remaining = lru:consume("a")
h:eq(allowed, false, "lru setup: a denied at t=2 and marked recently seen")
h:eq(lru:getKeyCount(), 2, "lru setup: two keys tracked")
lruState.now = 3
allowed, _, remaining = lru:consume("c")
h:eq(allowed, true, "a new key at maxKeys is still served")
h:eq(remaining, 0, "new key spends its full token")
h:eq(lru:getKeyCount(), 2, "eviction keeps keyCount at maxKeys")
peekAllowed, peekRetry, peekRemaining = lru:peek("b", 1)
h:eq(peekAllowed, true, "least recently seen key b was evicted")
h:eq(peekRemaining, 1, "evicted key reads as a full bucket")
peekAllowed, peekRetry, peekRemaining = lru:peek("a", 1)
h:eq(peekAllowed, false, "recently seen key a was kept")
h:near(peekRetry, 7, 1e-9, "kept key a still owes 0.7 tokens at 0.1 per second")
h:near(peekRemaining, 0, 1e-9, "kept key a has no whole token yet")
lruState.now = 4
h:eq(lru:consume("d"), true, "next new key evicts the oldest remaining key")
peekAllowed, peekRetry, peekRemaining = lru:peek("a", 1)
h:eq(peekAllowed, true, "key a is now the evicted one")
h:eq(peekRemaining, 1, "evicted a reads as full again")
peekAllowed, peekRetry, peekRemaining = lru:peek("c", 1)
h:eq(peekAllowed, false, "key c is still tracked")
h:eq(lru:getKeyCount(), 2, "keyCount still holds at maxKeys")

local singleClock, singleState = manualClock(0)
local single = RateLimiter.new({
    capacity = 2,
    refillPerSecond = 0.000001,
    maxKeys = 1,
    clock = singleClock,
})
h:eq(single:consume("a", 2), true, "maxKeys 1 setup: a drained")
singleState.now = 1
h:eq(single:consume("b", 2), true, "maxKeys 1 setup: b drained and a evicted")
h:eq(single:getKeyCount(), 1, "maxKeys 1 tracks exactly one key")
peekAllowed, peekRetry, peekRemaining = single:peek("a", 2)
h:eq(peekAllowed, true, "evicted a reads as full capacity")
h:eq(peekRemaining, 2, "evicted key keeps no partial refill")
allowed, _, remaining = single:peek("b", 2)
h:eq(allowed, false, "the surviving key b stays drained")

-- Default maxKeys of 4096 enforced by eviction.
local defaultClock, defaultState = manualClock(0)
local defaultLimiter = RateLimiter.new({ capacity = 1, refillPerSecond = 0.000000001, clock = defaultClock })
for index = 1, 4096 do
    defaultState.now = index
    defaultLimiter:consume("k" .. index)
end
h:eq(defaultLimiter:getKeyCount(), 4096, "default maxKeys fills to 4096")
defaultState.now = 4097
h:eq(defaultLimiter:consume("k4097"), true, "the 4097th distinct key is served")
h:eq(defaultLimiter:getKeyCount(), 4096, "the 4097th distinct key triggers one eviction")
peekAllowed, peekRetry, peekRemaining = defaultLimiter:peek("k1", 1)
h:eq(peekAllowed, true, "the oldest key k1 was evicted")
h:eq(peekRemaining, 1, "evicted k1 reads as full")
peekAllowed, peekRetry, peekRemaining = defaultLimiter:peek("k2", 1)
h:eq(peekAllowed, false, "the next-oldest key k2 was kept")
peekAllowed, peekRetry, peekRemaining = defaultLimiter:peek("k4097", 1)
h:eq(peekAllowed, false, "the newest key k4097 is tracked and drained")

-- clear ----------------------------------------------------------------------

local clearing = RateLimiter.new({ capacity = 2, refillPerSecond = 1, clock = manualClock(0) })
clearing:consume("a", 2)
clearing:consume("b", 2)
h:eq(clearing:getKeyCount(), 2, "clear setup: two keys")
clearing:clear()
h:eq(clearing:getKeyCount(), 0, "clear drops every key")
peekAllowed, peekRetry, peekRemaining = clearing:peek("a", 2)
h:eq(peekAllowed, true, "a is unknown after clear")
h:eq(peekRemaining, 2, "a reads as full after clear")
h:eq(clearing:consume("a", 2), true, "a can spend a full bucket after clear")

-- destroy --------------------------------------------------------------------

local doomed = RateLimiter.new({ capacity = 2, refillPerSecond = 1, clock = manualClock(0) })
doomed:destroy()
h:eq(pcall(function()
    doomed:destroy()
end), true, "destroy is idempotent")
h:raises(function()
    doomed:consume("k")
end, "has been destroyed", "consume after destroy")
h:raises(function()
    doomed:peek("k")
end, "has been destroyed", "peek after destroy")
h:raises(function()
    doomed:reset("k")
end, "has been destroyed", "reset after destroy")
h:raises(function()
    doomed:getKeyCount()
end, "has been destroyed", "getKeyCount after destroy")
h:raises(function()
    doomed:clear()
end, "has been destroyed", "clear after destroy")

h:finish()
