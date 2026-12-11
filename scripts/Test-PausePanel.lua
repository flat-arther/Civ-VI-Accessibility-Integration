-- Exercise the real widget manager against native pause lifecycle boundaries.
local h = dofile('scripts/test-support/WidgetHarness.lua')
local mgr = h.CreateManager({ PausePanel = true })
local assertions = 0
local function check(value, message)
    assertions = assertions + 1
    assert(value, message)
end
local hidden, paused, wants, network, matchmaking, hotseat, editor = true, false, false, true, false, false, false
local broadcasts, nativeChecks = 0, 0
local pauser = 'Alice'
PopupPriority.PausePanel = 5002
GameConfiguration = {
    IsNetworkMultiplayer = function() return network end,
    IsHotseat = function() return hotseat end,
}
WorldBuilder = { IsActive = function() return editor end }
Network = {
    IsMatchMaking = function() return matchmaking end,
    GetLocalPlayerID = function() return 0 end,
    BroadcastPlayerInfo = function() broadcasts = broadcasts + 1 end,
}
PlayerConfigurations = { [0] = {
    GetWantsPause = function() return wants end,
    SetWantsPause = function(_, value) wants = value end,
} }
ContextPtr = {
    IsHidden = function() return hidden end,
    SetHideHandler = function(_, fn) ContextPtr.hide = fn end,
    SetInputHandler = function(_, fn) ContextPtr.input = fn end,
    SetShutdown = function(_, fn) ContextPtr.shutdown = fn end,
}
Controls = {
    PauseTitle = { GetText = function() return 'Game Paused!' end },
    WaitingLabel = { GetText = function() return 'Game Paused by ' .. pauser end },
}
function CheckPausedState()
    nativeChecks = nativeChecks + 1
    local previous = hidden
    hidden = not paused
    if previous ~= hidden and ContextPtr.hide then ContextPtr.hide(hidden) end
end
function OnShutdown()
    Events.GameConfigChanged.Remove(CheckPausedState)
    Events.PlayerInfoChanged.Remove(CheckPausedState)
    Events.LoadScreenClose.Remove(CheckPausedState)
end
for _, event in ipairs({ Events.GameConfigChanged, Events.PlayerInfoChanged, Events.LoadScreenClose }) do
    event.Add(CheckPausedState)
end
local world = mgr:CreateWidget('world', 'StaticText', { Label = 'World' })
mgr:Push(world)
h.Run('src/UI/inGame/PausePanel_CAI.lua')
check(mgr:GetTop() == world, 'hidden panel does not take focus')
Events.InputActionTriggered('CAIOnlinePause')
check(wants and broadcasts == 1, 'action requests pause and broadcasts')
paused = true
Events.GameConfigChanged()
local dialog = mgr:GetTop()
check(dialog.Type == 'Dialog' and dialog.__priority == 5002, 'native-priority dialog opens')
check(mgr:GetFocusedWidget() == dialog:GetContent()[1], 'status initially focused')
check(dialog:GetContent()[1]:GetLabel() == 'Game Paused by Alice', 'live pause owner')
local before = #h.Speech
Events.PlayerInfoChanged()
check(nativeChecks == 2 and mgr:GetTop() == dialog, 'native callback replaced without duplicates or rebuild')
check(#h.Speech == before, 'unchanged update is silent')
pauser = 'Bob'
Events.PlayerInfoChanged()
check(#h.Speech > before, 'changed owner announced')
dialog:GetActionButtons()[1]:Activate()
check(not wants and broadcasts == 2, 'Cancel clears and broadcasts local request')
check(mgr:GetTop() == dialog, 'Cancel waits for native unpause')
dialog:GetActionButtons()[1]:Activate()
check(not wants, 'repeated Cancel never requests pause')
local menu = mgr:CreateWidget('menu', 'StaticText', { Label = 'Menu' })
mgr:Push(menu, { priority = 5005 })
Events.GameConfigChanged()
check(mgr:GetTop() == menu, 'options menu stays above pause dialog')
mgr:RemoveFromStack('menu')
check(mgr:GetTop() == dialog, 'closing menu restores pause dialog')
check(ContextPtr.input(h.Key(Keys.VK_F12)) == false, 'unhandled keys propagate')
Events.InputActionTriggered('CAIOnlinePause')
check(wants, 'action remains active while dialog is open')
Events.InputActionTriggered('CAIOnlinePause')
check(not wants, 'action toggles local request off')
paused = false
Events.LoadScreenClose()
check(mgr:GetTop() == world, 'native unpause restores underlying focus')
for _, mode in ipairs({ 'single', 'matchmaking', 'hotseat', 'editor', 'suspended', 'no-player' }) do
    network, matchmaking, hotseat, editor, CAI.Active = true, false, false, false, true
    if mode == 'single' then network = false
    elseif mode == 'matchmaking' then matchmaking = true
    elseif mode == 'hotseat' then hotseat = true
    elseif mode == 'editor' then editor = true
    elseif mode == 'suspended' then CAI.Active = false
    else PlayerConfigurations[0] = nil end
    local count = broadcasts
    Events.InputActionTriggered('CAIOnlinePause')
    check(broadcasts == count, 'no request for ' .. mode)
end
ContextPtr.shutdown()
local count = nativeChecks
Events.GameConfigChanged()
Events.PlayerInfoChanged()
Events.LoadScreenClose()
check(nativeChecks == count, 'shutdown removes all native state listeners')
Events.InputActionTriggered('CAIOnlinePause')
check(mgr:GetTop() == world, 'shutdown preserves other roots')
print('Pause panel checks passed: ' .. assertions)
