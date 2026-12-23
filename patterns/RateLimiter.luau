--!nocheck
-- RateLimiter.luau
-- Server-side per-key token bucket for remotes, rewards, and expensive actions.
--
-- local limiter = RateLimiter.new({
--     capacity = 8,
--     refillPerSecond = 4,
--     maxKeys = 2048,
-- })
--
-- local allowed, retryAfter, remaining = limiter:consume(player.UserId)
-- if not allowed then
--     -- reject with reason "rate_limited"; retryAfter is seconds (number)
-- end
--
-- Rules:
--   * One limiter per action family (or per cost class). Key by a trusted
--     server-side identity such as player.UserId, never by client-supplied data.
--   * consume() is atomic: a denied call does not consume tokens.
--   * A key starts full. Tokens refill continuously and cap at capacity.
--   * Bounded memory: when maxKeys is reached, inserting a new key evicts the
--     least-recently-seen key so forged keys cannot grow memory without bound.
--   * Clock rollback never grants tokens; non-finite or throwing clock output
--     fails closed (denies without mutating a bucket).
--   * key must be a non-empty string <= 128 chars; cost must be a positive
--     integer <= capacity. These are programmer errors and raise, so validate
--     remote payloads before choosing the key and cost.
--   * No Instance.new, services, or per-call table allocations.

local RateLimiter = {}
RateLimiter.__index = RateLimiter

local MAX_CAPACITY = 1000000
local MAX_REFILL_PER_SECOND = 1000000
local MAX_KEYS = 100000
local MAX_KEY_LENGTH = 128

local function isFiniteNumber(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isPositiveInteger(value)
    return isFiniteNumber(value) and value >= 1 and math.floor(value) == value
end

local function validateKey(key)
    assert(
        type(key) == "string" and key ~= "" and #key <= MAX_KEY_LENGTH,
        "RateLimiter key must be a non-empty string <= " .. MAX_KEY_LENGTH .. " chars"
    )
end

function RateLimiter.new(options)
    assert(type(options) == "table", "RateLimiter.new needs an options table")

    local capacity = options.capacity
    assert(
        isPositiveInteger(capacity) and capacity <= MAX_CAPACITY,
        "RateLimiter capacity must be a positive integer <= " .. MAX_CAPACITY
    )

    local refillPerSecond = options.refillPerSecond
    assert(
        isFiniteNumber(refillPerSecond) and refillPerSecond > 0 and refillPerSecond <= MAX_REFILL_PER_SECOND,
        "RateLimiter refillPerSecond must be finite, > 0, and <= " .. MAX_REFILL_PER_SECOND
    )

    local maxKeys = options.maxKeys
    if maxKeys == nil then
        maxKeys = 4096
    end
    assert(
        isPositiveInteger(maxKeys) and maxKeys <= MAX_KEYS,
        "RateLimiter maxKeys must be a positive integer <= " .. MAX_KEYS
    )

    local clock = options.clock
    if clock == nil then
        clock = function()
            return os.clock()
        end
    end
    assert(type(clock) == "function", "RateLimiter clock must be a function")

    local self = setmetatable({}, RateLimiter)
    self.capacity = capacity
    self.refillPerSecond = refillPerSecond
    self.maxKeys = maxKeys
    self.clock = clock
    self.buckets = {}
    self.keyCount = 0
    self.destroyed = false
    return self
end

-- Read the injected clock. Any error or non-finite value returns nil so the
-- caller can fail closed.
function RateLimiter:_now()
    local ok, value = pcall(self.clock)
    if not ok or not isFiniteNumber(value) then
        return nil
    end
    return value
end

function RateLimiter:_evictOne()
    local oldestKey = nil
    local oldestSeen = math.huge
    for key, bucket in pairs(self.buckets) do
        if bucket.lastSeen < oldestSeen then
            oldestSeen = bucket.lastSeen
            oldestKey = key
        end
    end
    if oldestKey ~= nil then
        self.buckets[oldestKey] = nil
        self.keyCount -= 1
        return true
    end
    return false
end

function RateLimiter:_bucketFor(key, now)
    local bucket = self.buckets[key]
    if bucket == nil then
        if self.keyCount >= self.maxKeys then
            self:_evictOne()
        end
        bucket = {
            tokens = self.capacity,
            lastRefill = now,
            lastSeen = now,
        }
        self.buckets[key] = bucket
        self.keyCount += 1
        return bucket
    end

    local elapsed = now - bucket.lastRefill
    if elapsed > 0 then
        local tokens = bucket.tokens + elapsed * self.refillPerSecond
        if tokens > self.capacity then
            tokens = self.capacity
        end
        bucket.tokens = tokens
        bucket.lastRefill = now
    elseif elapsed < 0 then
        -- Clock moved backwards: grant nothing and move the refill origin
        -- forward to the new reading so later elapsed time cannot double-count.
        bucket.lastRefill = now
    end

    if now > bucket.lastSeen then
        bucket.lastSeen = now
    end
    return bucket
end

-- Consume `cost` tokens (default 1) for `key`.
-- Returns allowed (boolean), retryAfter (seconds; 0 when allowed), remaining (whole tokens).
function RateLimiter:consume(key, cost)
    assert(not self.destroyed, "RateLimiter has been destroyed")
    validateKey(key)
    if cost == nil then
        cost = 1
    end
    assert(
        isPositiveInteger(cost) and cost <= self.capacity,
        "RateLimiter cost must be a positive integer <= capacity"
    )

    local now = self:_now()
    if now == nil then
        -- Fail closed: no tokens granted and no bucket mutation.
        return false, 1, 0
    end

    local bucket = self:_bucketFor(key, now)
    if bucket.tokens >= cost then
        bucket.tokens -= cost
        return true, 0, math.floor(bucket.tokens)
    end

    local deficit = cost - bucket.tokens
    local retryAfter = deficit / self.refillPerSecond
    return false, retryAfter, math.floor(bucket.tokens)
end

-- Non-mutating check. Returns allowed, retryAfter (seconds), remaining (whole tokens).
function RateLimiter:peek(key, cost)
    assert(not self.destroyed, "RateLimiter has been destroyed")
    validateKey(key)
    if cost == nil then
        cost = 1
    end
    assert(
        isPositiveInteger(cost) and cost <= self.capacity,
        "RateLimiter cost must be a positive integer <= capacity"
    )

    local now = self:_now()
    if now == nil then
        return false, 1, 0
    end

    local bucket = self.buckets[key]
    if bucket == nil then
        return true, 0, self.capacity
    end

    local tokens = bucket.tokens
    local elapsed = now - bucket.lastRefill
    if elapsed > 0 then
        tokens = tokens + elapsed * self.refillPerSecond
        if tokens > self.capacity then
            tokens = self.capacity
        end
    end

    if tokens >= cost then
        return true, 0, math.floor(tokens)
    end
    return false, (cost - tokens) / self.refillPerSecond, math.floor(tokens)
end

-- Refill an existing key to full capacity now. Returns false for an unknown
-- key or an invalid clock reading (without creating a bucket).
function RateLimiter:reset(key)
    assert(not self.destroyed, "RateLimiter has been destroyed")
    validateKey(key)

    local now = self:_now()
    if now == nil then
        return false
    end

    local bucket = self.buckets[key]
    if bucket == nil then
        return false
    end

    bucket.tokens = self.capacity
    bucket.lastRefill = now
    if now > bucket.lastSeen then
        bucket.lastSeen = now
    end
    return true
end

function RateLimiter:getKeyCount()
    assert(not self.destroyed, "RateLimiter has been destroyed")
    return self.keyCount
end

function RateLimiter:clear()
    assert(not self.destroyed, "RateLimiter has been destroyed")
    self.buckets = {}
    self.keyCount = 0
end

function RateLimiter:destroy()
    self.destroyed = true
    self.buckets = {}
    self.keyCount = 0
    self.clock = function()
        error("RateLimiter has been destroyed")
    end
end

return RateLimiter
