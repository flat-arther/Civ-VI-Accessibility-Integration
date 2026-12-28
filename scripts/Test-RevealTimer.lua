-- Run from the repository root with Lua. Exercises the debounce timer of
-- RevealAnnouncements_CAI.lua while the other players take their turns.
local file = assert(io.open("src/UI/inGame/RevealAnnouncements_CAI.lua", "rb"))
local source = file:read("a"):gsub("\r\n", "\n"); file:close()
local function part(from, to)
    local first = assert(source:find(from, 1, true), from)
    return source:sub(first, assert(source:find(to, first, true), to) + #to - 1)
end
local chunk = [[
local REVEAL_FLUSH_ACTIVE_TURN, REVEAL_FLUSH_BETWEEN_TURNS, ANNOUNCE_DELAY_SECONDS = "active", "between", 0.1
local RevealAnnouncements_CAI, m_isInitialized = {}, true
]] .. part("local function FlushAnnouncementsForPlayer", "\nend\n")
    .. part("function RevealAnnouncements_CAI.UpdateVisibility", "\nend\n") .. "return RevealAnnouncements_CAI"

local state = { lastEventTime = 0, queue = 1 }
local now, logged, collected, ours = 5, 0, 0, false
local env = setmetatable({
    GetState = function() return state end, GetActivePlayerID = function() return 0 end,
    GetMonotonicTime = function() return now end, IsLocalPlayerTurnActive = function() return ours end,
    ShouldSpeakRevealFlush = function() return false end,
    CollectRevealPayload = function() collected = collected + 1 end,
    ResetBufferedPlots = function(one) one.queue = 0 end,
    LogMessage = function() logged = logged + 1 end, LogWarn = error,
}, { __index = _G })
local reveal = assert(load(chunk, "@RevealAnnouncements timer", "t", env))()

for _ = 1, 100 do now = now + 1; reveal.UpdateVisibility() end
assert(logged == 2, "a deferred batch is looked at once, not in every frame: " .. logged)
assert(state.queue == 1 and collected == 0, "and is kept for the start of our turn")
state.lastEventTime = now
now = now + 1
reveal.UpdateVisibility()
assert(logged == 4, "the next event starts the timer anew")
ours, state.lastEventTime = true, now
now = now + 1
reveal.UpdateVisibility()
assert(collected == 1 and state.queue == 0, "in our own turn the batch is used up")
print("Reveal timer checks passed: 4")
