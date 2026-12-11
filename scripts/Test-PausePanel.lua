-- Observe actual pause state separately from individual request feedback.
local h = dofile('scripts/test-support/WidgetHarness.lua')
local mgr = h.CreateManager({ PausePanel = true })
local assertions = 0
local function check(value, message)
    assertions = assertions + 1
    assert(value, message)
end
local paused, network, matchmaking, hotseat, editor = false, true, false, false, false
local requests = { false, false }
local localID, pauseID = 0, -1
local broadcasts, nativeChecks = 0, 0
local entries = {}
PlayerTypes = { NONE = -1, OBSERVER = -2 }
GameConfiguration = {
    IsNetworkMultiplayer = function() return network end,
    IsHotseat = function() return hotseat end,
    IsPaused = function() return paused end,
    GetPausePlayer = function() return pauseID end,
}
WorldBuilder = { IsActive = function() return editor end }
Network = {
    IsMatchMaking = function() return matchmaking end,
    GetLocalPlayerID = function() return localID end,
    BroadcastPlayerInfo = function() broadcasts = broadcasts + 1 end,
}
PlayerConfigurations = { [0] = {
    GetWantsPause = function() return requests[1] end,
    SetWantsPause = function(_, value) requests[1] = value end,
} }
ContextPtr = {
    SetShutdown = function(_, fn) ContextPtr.shutdown = fn end,
    SetInputHandler = function(_, fn, raw)
        ContextPtr.input, ContextPtr.raw, ContextPtr.inputCleared = fn, raw, true
    end,
}
Controls = {
    PauseTitle = { GetText = function() return 'Game Paused!' end },
    WaitingLabel = { GetText = function() return 'Game Paused by ' .. pauseID end },
}
function CheckPausedState() nativeChecks = nativeChecks + 1 end
function OnShutdown()
    Events.GameConfigChanged.Remove(CheckPausedState)
    Events.PlayerInfoChanged.Remove(CheckPausedState)
    Events.LoadScreenClose.Remove(CheckPausedState)
end
for _, event in ipairs({ Events.GameConfigChanged, Events.PlayerInfoChanged, Events.LoadScreenClose }) do
    event.Add(CheckPausedState)
end
LuaEvents.CAIAppendToMessageBuffer.Add(function(text, category, location, shouldSpeak)
    entries[#entries + 1] = { text = text, category = category, location = location, shouldSpeak = shouldSpeak }
end)
local world = mgr:CreateWidget('world', 'StaticText', { Label = 'World' })
mgr:Push(world)
local speechCount = #h.Speech
h.Run('src/UI/inGame/PausePanel_CAI.lua')
check(#entries == 0, 'initial unpaused state is silent')
check(ContextPtr.inputCleared and ContextPtr.input == nil and ContextPtr.raw, 'pause context input handler explicitly cleared')
Events.InputActionTriggered('unrelated')
check(#entries == 0 and broadcasts == 0, 'unrelated action ignored')
Events.InputActionTriggered('CAIOnlinePause')
check(requests[1] and broadcasts == 1, 'action requests pause and broadcasts')
check(#entries == 0 and h.Speech[#h.Speech] == 'LOC_CAI_PAUSE_REQUEST_ON', 'direct request speech without buffer entry or premature state announcement')
paused, pauseID = true, 0
Events.GameConfigChanged()
check(#entries == 1 and entries[1].text == 'Game Paused by 0', 'actual pause appends native text')
check(mgr:GetTop() == world and #mgr.Stack == 1, 'pause creates no widgets or focus change')
Events.PlayerInfoChanged()
Events.LoadScreenClose()
check(#entries == 1 and nativeChecks == 3, 'unchanged state is silent and callbacks not duplicated')
requests[2] = true
Events.PlayerInfoChanged()
check(#entries == 1, 'second remote request does not repeat pause announcement')
Events.InputActionTriggered('CAIOnlinePause')
check(not requests[1] and requests[2], 'local cancellation leaves remote request intact')
check(#entries == 1 and h.Speech[#h.Speech] == 'LOC_CAI_PAUSE_REQUEST_OFF', 'direct cancellation speech while still paused without history entry')
pauseID = 1
Events.PlayerInfoChanged()
check(#entries == 1, 'owner handoff does not announce unpause or repeated pause')
Events.InputActionTriggered('CAIOnlinePause')
check(requests[1] and h.Speech[#h.Speech] == 'LOC_CAI_PAUSE_REQUEST_ON', 'can request pause while already paused')
Events.InputActionTriggered('CAIOnlinePause')
check(not requests[1] and h.Speech[#h.Speech] == 'LOC_CAI_PAUSE_REQUEST_OFF', 'can withdraw additional request')
requests[2], paused, pauseID = false, false, -1
Events.GameConfigChanged()
check(#entries == 2 and entries[2].text == 'LOC_CAI_GAME_UNPAUSED', 'actual unpause appends localized message')
Events.LoadScreenClose()
check(#entries == 2, 'unchanged unpaused state stays silent')
check(#h.Speech == speechCount + 4, 'only four local request toggles speak directly')
for _, entry in ipairs(entries) do
    check(entry.category == 'notification' and entry.shouldSpeak ~= false and entry.location == nil, 'standard buffered notification speech without fictitious map location')
end
for _, mode in ipairs({ 'single', 'matchmaking', 'hotseat', 'editor', 'suspended', 'no-player' }) do
    network, matchmaking, hotseat, editor, CAI.Active = true, false, false, false, true
    if mode == 'single' then network = false
    elseif mode == 'matchmaking' then matchmaking = true
    elseif mode == 'hotseat' then hotseat = true
    elseif mode == 'editor' then editor = true
    elseif mode == 'suspended' then CAI.Active = false
    else localID = -1 end
    local sent, count = broadcasts, #entries
    Events.InputActionTriggered('CAIOnlinePause')
    check(broadcasts == sent and #entries == count, 'no request or feedback for ' .. mode)
end
network, matchmaking, hotseat, editor, CAI.Active, localID = true, false, false, false, true, 0
paused, pauseID = true, PlayerTypes.OBSERVER
Events.GameConfigChanged()
check(entries[#entries].text == 'Game Paused!', 'unknown named pauser uses native title')
local count = #entries
ContextPtr.shutdown()
local checks = nativeChecks
paused = false
Events.GameConfigChanged()
Events.PlayerInfoChanged()
Events.LoadScreenClose()
check(nativeChecks == checks and #entries == count, 'shutdown removes state listeners without false unpause')
local sent = broadcasts
Events.InputActionTriggered('CAIOnlinePause')
check(broadcasts == sent, 'shutdown removes action listener')
print('Pause announcement checks passed: ' .. assertions)
