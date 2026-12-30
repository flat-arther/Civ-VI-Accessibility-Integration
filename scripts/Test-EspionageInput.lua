-- Run from the repository root with Lua. Vanilla EspionageChooser.lua has no
-- global OnInputHandler, so keys the UI manager leaves must not reach one.
local file = assert(io.open("src/UI/inGame/EspionageChooser_CAI.lua", "rb"))
local source = file:read("a"):gsub("\r\n", "\n"); file:close()
local first = assert(source:find("OnInputHandler = WrapFunc(", 1, true))
local last = "ContextPtr:SetInputHandler(OnInputHandler, true)"
local chunk = source:sub(first, assert(source:find(last, first, true)) + #last - 1)

local function register(vanilla, handles, open)
    local handler
    local env = setmetatable({
        PANEL_ID = "panel", OnInputHandler = vanilla,
        WrapFunc = function(orig, wrapper) return function(...) return wrapper(orig, ...) end end,
        mgr = {
            GetWidgetById = function() return open and {} or nil end,
            HandleInput = function() return handles end,
        },
        ContextPtr = { SetInputHandler = function(_, one) handler = one end },
    }, { __index = _G })
    assert(load(chunk, "@EspionageChooser input", "t", env))()
    return handler
end

assert(register(nil, true, true)({}) == true, "the UI manager uses its keys")
assert(register(nil, false, true)({}) == false, "a key it leaves goes on to the game")
assert(register(nil, true, false)({}) == false, "so does every key while the panel is closed")
assert(register(function() return "vanilla" end, false, true)({}) == "vanilla", "a vanilla handler is still called")
print("Espionage input checks passed: 4")
