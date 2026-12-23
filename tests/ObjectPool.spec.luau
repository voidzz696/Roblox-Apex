--!nocheck
-- tests/ObjectPool.spec.luau
-- Runtime contract checks for patterns/ObjectPool.luau: constructor validation,
-- lazy bounded factory, LIFO reuse, idempotent release, reset-before-release
-- failure safety, clear, and optional Instance destruction.

local Harness = require("./harness")
local ObjectPool = require("../patterns/ObjectPool")

local h = Harness.new("ObjectPool")
local noop = function() end

-- Constructor validation -----------------------------------------------------

h:raises(function()
    ObjectPool.new(nil, noop, 4)
end, "ObjectPool.new needs a factory", "nil factory")
h:raises(function()
    ObjectPool.new("factory", noop, 4)
end, "ObjectPool.new needs a factory", "non-function factory")
h:raises(function()
    ObjectPool.new(noop, nil, 4)
end, "ObjectPool.new needs a reset function", "nil reset")
h:raises(function()
    ObjectPool.new(noop, {}, 4)
end, "ObjectPool.new needs a reset function", "non-function reset")
for _, bad in ipairs({ 0, -1, -0.5, 0 / 0, math.huge, -math.huge, "4", true }) do
    h:raises(function()
        ObjectPool.new(noop, noop, bad)
    end, "maxSize must be a finite number >= 1", "invalid maxSize " .. tostring(bad))
end
h:raises(function()
    ObjectPool.new(noop, noop)
end, "maxSize must be a finite number >= 1", "missing maxSize")

-- Lazy factory, capacity cap, and LIFO reuse ---------------------------------

local made = {}
local resets = {}
local calls = 0
local pool = ObjectPool.new(function()
    calls += 1
    local object = { id = calls }
    made[#made + 1] = object
    return object
end, function(object)
    resets[#resets + 1] = object
end, 3)

h:eq(pool.maxSize, 3, "maxSize is stored")
h:eq(pool:getActiveCount(), 0, "starts with no active objects")
h:eq(pool:getFreeCount(), 0, "starts with no free objects")
h:eq(calls, 0, "factory is lazy before the first acquire")

local a = pool:acquire()
h:eq(calls, 1, "first acquire calls the factory once")
h:eq(pool:getActiveCount(), 1, "first acquire is active")
h:eq(pool:getFreeCount(), 0, "first acquire leaves no free objects")
h:eq(a.id, 1, "factory result is returned")

local b = pool:acquire()
local c = pool:acquire()
h:eq(calls, 3, "three acquires create three objects")
h:eq(pool:getActiveCount(), 3, "pool is full at maxSize")
h:eq(pool:getFreeCount(), 0, "full pool has no free objects")
h:neq(a, b, "factory results are distinct")
h:neq(b, c, "later factory results are distinct")
h:eq(a.id, 1, "first object keeps its identity")
h:eq(b.id, 2, "second object keeps its identity")
h:eq(c.id, 3, "third object keeps its identity")
h:eq(made[1], a, "factory recorded the first object")
h:eq(made[3], c, "factory recorded the third object")

local overflow = pool:acquire()
h:eq(overflow, nil, "acquire returns nil at capacity")
h:eq(calls, 3, "a full pool never calls the factory")
h:eq(pool:getActiveCount(), 3, "a denied acquire does not change active count")
h:eq(pool:getFreeCount(), 0, "a denied acquire does not change free count")

h:eq(pool:release(a), true, "release of an active object succeeds")
h:eq(pool:getActiveCount(), 2, "release lowers active count")
h:eq(pool:getFreeCount(), 1, "release adds to the free list")
h:eq(#resets, 1, "release runs reset once")
h:eq(resets[1], a, "reset receives the released object")

h:eq(pool:release(a), false, "a second release of the same object fails")
h:eq(pool:getActiveCount(), 2, "duplicate release does not change active count")
h:eq(pool:getFreeCount(), 1, "duplicate release does not change free count")
h:eq(#resets, 1, "duplicate release does not run reset again")
h:eq(pool:release(nil), false, "releasing nil fails safely")
h:eq(pool:release({}), false, "releasing an unknown object fails safely")
h:eq(pool:getActiveCount(), 2, "failed releases do not change active count")
h:eq(pool:getFreeCount(), 1, "failed releases do not change free count")

local otherPool = ObjectPool.new(function()
    return { foreign = true }
end, noop, 1)
local foreign = otherPool:acquire()
h:eq(pool:release(foreign), false, "an object owned by another pool is rejected")
h:eq(otherPool:getActiveCount(), 1, "the foreign pool keeps its object")
h:eq(pool:getFreeCount(), 1, "foreign release does not touch this pool")

local reused = pool:acquire()
h:eq(reused, a, "acquire reuses the most recently released object")
h:eq(calls, 3, "reuse does not call the factory")
h:eq(pool:getActiveCount(), 3, "reacquire fills the pool again")
h:eq(pool:getFreeCount(), 0, "reacquire empties the free list")

h:eq(pool:release(c), true, "release third object")
h:eq(pool:release(b), true, "release second object")
h:eq(pool:release(a), true, "release first object")
h:eq(pool:getActiveCount(), 0, "all objects released")
h:eq(pool:getFreeCount(), 3, "all objects are free")
h:eq(pool:acquire(), a, "LIFO returns the last released object first")
h:eq(pool:acquire(), b, "LIFO returns the second released object second")
h:eq(pool:acquire(), c, "LIFO returns the first released object last")
h:eq(pool:acquire(), nil, "pool is full again after three LIFO acquires")
h:eq(calls, 3, "LIFO reuse never grows the pool")

-- Fractional maxSize is floored ---------------------------------------------

local fractionalCalls = 0
local fractional = ObjectPool.new(function()
    fractionalCalls += 1
    return {}
end, noop, 2.9)
h:eq(fractional.maxSize, 2, "fractional maxSize floors down")
h:check(fractional:acquire() ~= nil, "fractional pool first acquire")
h:check(fractional:acquire() ~= nil, "fractional pool second acquire")
h:eq(fractional:acquire(), nil, "fractional pool caps at the floor")
h:eq(fractional:getActiveCount(), 2, "fractional pool active count capped")
h:eq(fractionalCalls, 2, "fractional pool factory called only twice")

local single = ObjectPool.new(function()
    return { only = true }
end, noop, 1)
h:check(single:acquire() ~= nil, "maxSize 1 first acquire")
h:eq(single:acquire(), nil, "maxSize 1 second acquire is nil")
h:eq(single:getActiveCount(), 1, "maxSize 1 active count")
single:clear(false)
h:eq(single:getActiveCount(), 0, "clear resets maxSize 1 pool")
h:check(single:acquire() ~= nil, "maxSize 1 pool works after clear")

-- Factory failures do not corrupt ownership ---------------------------------

local nilPool = ObjectPool.new(function()
    return nil
end, noop, 2)
h:raises(function()
    nilPool:acquire()
end, "ObjectPool factory returned nil", "nil factory result raises")
h:eq(nilPool:getActiveCount(), 0, "nil factory result is not active")
h:eq(nilPool:getFreeCount(), 0, "nil factory result is not free")

local failFirst = true
local retryPool = ObjectPool.new(function()
    if failFirst then
        failFirst = false
        error("factory boom")
    end
    return { ok = true }
end, noop, 1)
h:raises(function()
    retryPool:acquire()
end, "factory boom", "throwing factory propagates")
h:eq(retryPool:getActiveCount(), 0, "throwing factory leaves no active slot")
h:eq(retryPool:getFreeCount(), 0, "throwing factory leaves no free slot")
local recovered = retryPool:acquire()
h:check(recovered ~= nil and recovered.ok == true, "acquire retries after a factory failure")
h:eq(retryPool:getActiveCount(), 1, "retry occupies the only slot")
h:eq(retryPool:acquire(), nil, "retry pool is full at maxSize 1")

-- Reset failures keep ownership with the caller ------------------------------

local throwReset = true
local failingPool = ObjectPool.new(function()
    return {}
end, function()
    if throwReset then
        error("reset stopped")
    end
end, 2)
local held = failingPool:acquire()
h:eq(failingPool:getActiveCount(), 1, "held object is active before release")
h:raises(function()
    failingPool:release(held)
end, "reset stopped", "throwing reset propagates")
h:eq(failingPool:getActiveCount(), 1, "a throwing reset leaves the object active")
h:eq(failingPool:getFreeCount(), 0, "a throwing reset does not free the object")
throwReset = false
h:eq(failingPool:release(held), true, "release succeeds after reset is fixed")
h:eq(failingPool:getActiveCount(), 0, "fixed release clears active count")
h:eq(failingPool:getFreeCount(), 1, "fixed release adds one free object")
h:eq(failingPool:release(held), false, "released object cannot be released twice")

local observingPool
local resetActive, resetFree, resetSame
local observed = observingPool
observingPool = ObjectPool.new(function()
    return { marker = true }
end, function(object)
    resetActive = observingPool:getActiveCount()
    resetFree = observingPool:getFreeCount()
    resetSame = object == observed
end, 2)
observed = observingPool:acquire()
h:eq(observingPool:release(observed), true, "observing pool releases")
h:eq(resetActive, 1, "reset runs while the object is still owned")
h:eq(resetFree, 0, "reset runs before the object enters the free list")
h:eq(resetSame, true, "reset receives the object being released")

-- clear ----------------------------------------------------------------------

local clearCalls = 0
local clearResets = 0
local clearPool = ObjectPool.new(function()
    clearCalls += 1
    return { id = clearCalls }
end, function()
    clearResets += 1
end, 3)
local c1 = clearPool:acquire()
local c2 = clearPool:acquire()
local c3 = clearPool:acquire()
clearPool:release(c1)
h:eq(clearPool:getActiveCount(), 2, "clear pool has two active objects")
h:eq(clearPool:getFreeCount(), 1, "clear pool has one free object")
h:eq(clearResets, 1, "only release ran reset before clear")

clearPool:clear(false)
h:eq(clearPool:getActiveCount(), 0, "clear(false) empties active objects")
h:eq(clearPool:getFreeCount(), 0, "clear(false) empties free objects")
h:eq(clearResets, 1, "clear(false) does not run reset")
h:eq(clearPool:release(c2), false, "old active object is unknown after clear")
h:eq(clearPool:release(c1), false, "old free object is unknown after clear")
local c4 = clearPool:acquire()
h:eq(clearCalls, 4, "acquire after clear calls the factory")
h:eq(c4.id, 4, "acquire after clear creates a new object")
h:eq(c4 == c1 or c4 == c2 or c4 == c3, false, "cleared pool does not hand back old objects")
h:eq(clearPool:getActiveCount(), 1, "new object is tracked after clear")
clearPool:clear(false)
h:eq(clearPool:getActiveCount(), 0, "repeated clear is safe")
h:eq(clearPool:getFreeCount(), 0, "repeated clear leaves no free objects")

-- clear(true) destroys objects typed as Instance and leaves other values alone

local moduleEnv = getfenv(ObjectPool.clear)
local realTypeof = moduleEnv.typeof
moduleEnv.typeof = function(value)
    if type(value) == "table" and rawget(value, "__mockType") ~= nil then
        return rawget(value, "__mockType")
    end
    return realTypeof(value)
end

local destroyed = 0
local instancePool = ObjectPool.new(function()
    return {
        __mockType = "Instance",
        Destroy = function()
            destroyed += 1
        end,
    }
end, noop, 3)
local i1 = instancePool:acquire()
local i2 = instancePool:acquire()
local i3 = instancePool:acquire()
instancePool:release(i1)
h:eq(i1 ~= i2 and i2 ~= i3 and i1 ~= i3, true, "acquire returns three distinct instance fixtures")
h:eq(instancePool:getActiveCount(), 2, "instance pool has two active objects")
h:eq(instancePool:getFreeCount(), 1, "instance pool has one free object")
instancePool:clear(true)
h:eq(instancePool:getActiveCount(), 0, "clear(true) empties active objects")
h:eq(instancePool:getFreeCount(), 0, "clear(true) empties free objects")
h:eq(destroyed, 3, "clear(true) destroys active and free Instance objects")
instancePool:clear(true)
h:eq(destroyed, 3, "a second clear(true) does not destroy again")

local plainDestroyed = 0
local plainPool = ObjectPool.new(function()
    return {
        Destroy = function()
            plainDestroyed += 1
        end,
    }
end, noop, 2)
local plain = plainPool:acquire()
plainPool:release(plain)
plainPool:clear(true)
h:eq(plainDestroyed, 0, "clear(true) does not call Destroy on non-Instance values")
h:eq(plainPool:getActiveCount(), 0, "plain pool is cleared")

moduleEnv.typeof = realTypeof

h:finish()
