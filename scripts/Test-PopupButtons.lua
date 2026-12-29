-- Run from the repository root with Lua. Vanilla registers its own OnClose while
-- the include runs. A click must reach the wrapper that removes the mod's dialog.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local source = file:read("a"):gsub("\r\n", "\n"); file:close()
    return source
end

local function check(name, button, remove)
    local source = read("src/UI/inGame/" .. name .. "_CAI.lua")
    local first = assert(source:find("OnClose = WrapFunc(", 1, true), name)
    local wrapper = source:sub(first, select(2, assert(source:find("\nend)", first, true))))
    local register = assert(source:match("\nControls%." .. button .. ":RegisterCallback%(Mouse%.eLClick, OnClose%)", first),
        name .. " registers its wrapper on " .. button)

    local clicked
    local calls = {}
    local env = {
        OnClose = function() table.insert(calls, "vanilla") end,
        WrapFunc = function(orig, wrap) return function(...) return wrap(orig, ...) end end,
        [remove] = function() table.insert(calls, "dialog") end,
        Mouse = { eLClick = 1 },
        Controls = { [button] = { RegisterCallback = function(_, _, callback) clicked = callback end } },
    }
    env.Controls[button]:RegisterCallback(1, env.OnClose)
    assert(load(wrapper .. register, "@" .. name, "t", env))()
    clicked()
    table.sort(calls)
    assert(table.concat(calls, " ") == "dialog vanilla", name .. " closes the window and its dialog")
end

check("WorldCongressIntro", "AcceptButton", "RemoveDialog")
check("EventPopup", "Continue", "RemoveEventDialog")
check("ExpansionIntro", "Close", "RemoveDialog")
print("Popup button checks passed: 6")
