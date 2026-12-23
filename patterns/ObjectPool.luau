--!nocheck
-- ObjectPool.luau
-- Generic fixed-size pool with explicit reset.
--
-- local pool = ObjectPool.new(function()
--     local part = Instance.new("Part")
--     part.Anchored = true
--     part.CanCollide = false
--     return part
-- end, function(part)
--     part.Transparency = 0
--     part.CFrame = CFrame.new(0, -1000, 0)
-- end, 24)
--
-- local part = pool:acquire()
-- pool:release(part)
--
-- Rules:
--   * Acquire returns nil when the pool is full; decide whether to expand.
--   * Release is safe to call twice; the second call returns false.
--   * Reset must remove all state the next user could inherit.

local ObjectPool = {}
ObjectPool.__index = ObjectPool

function ObjectPool.new(factory, reset, maxSize)
    assert(type(factory) == "function", "ObjectPool.new needs a factory")
    assert(type(reset) == "function", "ObjectPool.new needs a reset function")
    assert(
        type(maxSize) == "number" and maxSize == maxSize and maxSize >= 1 and maxSize < math.huge,
        "maxSize must be a finite number >= 1"
    )

    local self = setmetatable({}, ObjectPool)
    self.factory = factory
    self.reset = reset
    self.maxSize = math.floor(maxSize)
    self.free = {}
    self.active = {}
    self.activeCount = 0
    return self
end

function ObjectPool:acquire()
    if self.activeCount >= self.maxSize then
        return nil
    end

    local object = table.remove(self.free)
    if object == nil then
        object = self.factory()
        assert(object ~= nil, "ObjectPool factory returned nil")
    end
    self.active[object] = true
    self.activeCount += 1
    return object
end

function ObjectPool:release(object)
    if object == nil or not self.active[object] then
        return false
    end
    -- Run reset while the object is still owned. A throwing reset leaves the
    -- caller's ownership intact instead of silently losing the object from
    -- both the active set and the free list.
    self.reset(object)
    self.active[object] = nil
    self.activeCount = math.max(0, self.activeCount - 1)
    table.insert(self.free, object)
    return true
end

function ObjectPool:getActiveCount()
    return self.activeCount
end

function ObjectPool:getFreeCount()
    return #self.free
end

function ObjectPool:clear(destroy)
    if destroy then
        for object in pairs(self.active) do
            if typeof(object) == "Instance" then
                object:Destroy()
            end
        end
        for _, object in ipairs(self.free) do
            if typeof(object) == "Instance" then
                object:Destroy()
            end
        end
    end
    self.active = {}
    self.free = {}
    self.activeCount = 0
end

return ObjectPool
