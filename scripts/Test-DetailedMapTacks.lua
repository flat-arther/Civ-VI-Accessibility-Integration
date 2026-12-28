-- Loads the Detailed Map Tacks override as DMT's own yield calculator does: in a
-- context without caiUtils, where no CAI global exists.
local checks = 0
local function check(value, message) checks = checks + 1; assert(value, message) end
local f = assert(io.open("src/UI/inGame/dmt_mappinsubjectmanager.lua", "rb"))
local source = f:read("a"); f:close()
-- The game's Lua accepts type annotations; plain Lua does not.
source = source:gsub("([%a_][%w_]*):(%a+)(%s*[,)=])", function(name, kind, rest)
    local known = kind == "string" or kind == "number" or kind == "table" or kind == "boolean"
    return known and name .. rest or nil
end)

local function load_in(exposed, active)
    local env = setmetatable({
        ExposedMembers = exposed,
        CAIModSupport = { IsDetailedMapTacksActive = function() return active end },
        include = function() end,
    }, { __index = function(_, key)
        assert(key ~= "CAI", "the file relies on a CAI global")
        return _ENV[key]
    end })
    assert(load(source, "@dmt_mappinsubjectmanager.lua", "t", env))()
    return env
end

local shared = { existing = true }
local cai = { Info = shared }
local env = load_in({ CAI = cai }, true)
check(cai.Info == shared and shared.existing, "shared info keeps its identity and content")
check(type(shared.GetMapPinSubject) == "function", "lookup is published")
env.LoadMapPinSubjectTable = function(player, key)
    return { ["3_4"] = { YieldToolTip = player .. " " .. key } }
end
local ok, subject = pcall(shared.GetMapPinSubject, 2, 3, 4)
check(ok and subject and subject.YieldToolTip:find("^2 "), "lookup reads the subject of its owner: " .. tostring(subject))

local empty = {}
load_in({ CAI = empty }, true)
check(type(empty.Info.GetMapPinSubject) == "function", "info is created when nobody has yet")
check(load_in({}, true).GetMapPinSubject ~= nil, "DMT still loads without the native table")
local off = {}
load_in({ CAI = off }, false)
check(off.Info == nil, "nothing is published without Detailed Map Tacks")
print("Detailed Map Tacks checks passed: " .. checks)
