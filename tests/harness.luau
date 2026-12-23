--!nocheck
-- tests/harness.luau
-- Minimal assertion helper for the deterministic runtime specs in tests/.
-- Each spec is a standalone Luau CLI script:
--
--   local Harness = require("./harness")
--   local h = Harness.new("LootRoller")
--   h:eq(1 + 1, 2, "addition")
--   h:finish()   -- prints: PASS  LootRoller (1 checks)
--
-- A failed assertion raises at the spec's line, so the Luau CLI exits non-zero
-- before finish() can print. scripts/test_patterns.mjs treats a missing PASS
-- line, a zero check count, or a non-zero exit code as a failed spec.

local Harness = {}
Harness.__index = Harness

-- Count one check and raise three frames up (the spec's call site) on failure.
local function expect(self, ok, message)
    self.checks += 1
    if not ok then
        error(message, 3)
    end
end

function Harness.new(name)
    assert(type(name) == "string" and name ~= "", "Harness.new needs a spec name")
    return setmetatable({ name = name, checks = 0 }, Harness)
end

-- Pass when `condition` is truthy (anything except false and nil).
function Harness:check(condition, message)
    expect(self, not not condition, message or "expected a truthy value")
end

-- Pass when `actual == expected`.
function Harness:eq(actual, expected, message)
    local detail = message and (message .. ": ") or ""
    expect(self, actual == expected, detail .. "expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

-- Pass when `actual ~= unexpected`.
function Harness:neq(actual, unexpected, message)
    local detail = message and (message .. ": ") or ""
    expect(self, actual ~= unexpected, detail .. "did not expect " .. tostring(unexpected))
end

-- Pass when two finite numbers are within `epsilon` of each other.
function Harness:near(actual, expected, epsilon, message)
    epsilon = epsilon or 1e-9
    local ok = type(actual) == "number"
        and type(expected) == "number"
        and actual == actual
        and expected == expected
        and math.abs(actual - expected) <= epsilon
    local detail = message and (message .. ": ") or ""
    expect(
        self,
        ok,
        detail .. "expected " .. tostring(expected) .. " +/- " .. tostring(epsilon) .. ", got " .. tostring(actual)
    )
end

-- Run fn under pcall and require it to raise. When `pattern` is given it must
-- appear as a plain substring of the error text. Returns the error text.
function Harness:raises(fn, pattern, message)
    local ok, err = pcall(fn)
    err = tostring(err)
    local detail = message and (message .. ": ") or ""
    if ok then
        expect(self, false, detail .. "expected the call to raise, but it returned")
        return err
    end
    if pattern ~= nil then
        expect(
            self,
            string.find(err, pattern, 1, true) ~= nil,
            detail .. "error should mention " .. tostring(pattern) .. ", got: " .. err
        )
    else
        expect(self, true, detail .. "call raised")
    end
    return err
end

-- Print the line scripts/test_patterns.mjs parses. Call once per spec.
function Harness:finish()
    assert(self.checks > 0, "spec " .. self.name .. " recorded no checks")
    print(string.format("PASS  %s (%d checks)", self.name, self.checks))
end

return Harness
