-- Observe actual pause state separately from individual request feedback.
local h = dofile('scripts/test-support/WidgetHarness.lua')
local mgr = h.CreateManager({ PausePanel = true })
-- PausePanel is a separate native Lua context. Manager-context globals must
-- not make a missing screen include pass accidentally.
local managerInclude = include
CAIWidgetHelpers_InputHelp = nil
include = function(name)
    if name == 'CAIWidgetHelpers_InputHelp' then
        h.Run('src/UI/uiManager/helpers/CAIWidgetHelpers_InputHelp.lua')
    else
        managerInclude(name)
    end
end
PopupPriority.PausePanel = 5002
local gestures = { 'LOC_OPTIONS_KEY_CONTROL+LOC_OPTIONS_KEY_SHIFT+LOC_OPTIONS_KEY_P', 'LOC_OPTIONS_KEY_ALT+LOC_OPTIONS_KEY_F8' }
Input.GetGestureDisplayString = function(_, index) return gestures[index + 1] end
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
local covered = false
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
    IsHidden = function() return not paused or covered end,
    SetHideHandler = function(_, fn) ContextPtr.hide = fn end,
    SetShowHandler = function(_, fn) ContextPtr.show = fn end,
    SetInputHandler = function(_, fn, raw)
        ContextPtr.input, ContextPtr.raw, ContextPtr.inputCleared = fn, raw, true
    end,
}
Controls = {
    PauseTitle = { GetText = function() return 'Game Paused!' end },
    WaitingLabel = { GetText = function() return 'Game Paused by ' .. pauseID end },
}
function CheckPausedState() nativeChecks = nativeChecks + 1 end
local menusOpened = 0
function OnMenu() menusOpened = menusOpened + 1 end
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
local high = mgr:CreateWidget('dismissible', 'StaticText', { Label = 'High' })
local dismissed = 0
high:On('dismiss', function() dismissed = dismissed + 1; mgr:RemoveFromStack('dismissible') end)
mgr:Push(high, { priority = PopupPriority.Current })
local protected = mgr:CreateWidget('handoff', 'StaticText', { Label = 'Handoff' })
mgr:Push(protected, { priority = 5003 })
local endGame = mgr:CreateWidget('end-game', 'StaticText', { Label = 'End Game' })
mgr:Push(endGame, { priority = 5004 })
local transientClosed = 0
mgr:RegisterSuspendCloser(function() transientClosed = transientClosed + 1 end)
local speechCount = #h.Speech
h.Run('src/UI/inGame/PausePanel_CAI.lua')
check(type(CAIWidgetHelpers_InputHelp.GetActionKeyBindings) == 'function', 'screen loads its gesture helper in its own Lua context')
check(#entries == 0, 'initial unpaused state is silent')
check(type(ContextPtr.input) == 'function' and ContextPtr.raw, 'dialog installs extended input handler')
Events.InputActionStarted('unrelated')
check(#entries == 0 and broadcasts == 0, 'unrelated action ignored')
Events.InputActionTriggered('CAIOnlinePause')
check(broadcasts == 0, 'key-up action does not toggle pause outside dialog')
Events.InputActionStarted('CAIOnlinePause')
check(requests[1] and broadcasts == 1, 'action requests pause and broadcasts')
check(#entries == 0 and h.Speech[#h.Speech] == 'LOC_CAI_PAUSE_REQUEST_ON', 'direct request speech without buffer entry or premature state announcement')
paused, pauseID = true, 0
Events.GameConfigChanged()
check(#entries == 0, 'actual pause adds no buffer announcement')
local dialog = mgr:GetWidgetById('CAIOnlinePause_Dialog')
check(dialog and dialog.__priority == 5002, 'dialog uses native pause priority')
check(dismissed == 1 and not mgr:GetWidgetById('dismissible'), 'higher dismissible root cancelled')
check(transientClosed == 1, 'CAI-only owned overlays run their cleanup before pause')
check(mgr:GetTop() == endGame, 'native end-game screen preserved above pause')
mgr:RemoveFromStack('end-game')
check(mgr:GetTop() == protected, 'native handoff preserved above pause')
mgr:RemoveFromStack('handoff')
check(mgr:GetTop() == dialog, 'pause takes focus after mandatory native root closes')
local button = dialog:GetActionButtons()[1]
check(button:GetLabel() == 'LOC_CAI_PAUSE_CANCEL_REQUEST', 'request button reads current local request')
check(ContextPtr.input(h.Key(Keys.VK_ESCAPE)), 'Escape handled by pause dialog')
check(menusOpened == 1, 'Escape opens native options-menu path')
local menu = mgr:CreateWidget('menu', 'StaticText', { Label = 'Menu' })
mgr:Push(menu, { priority = 5005 })
covered = true
ContextPtr.hide()
check(mgr:GetWidgetById('CAIOnlinePause_Dialog') == dialog, 'native hide while covered retains the same pause dialog')
check(ContextPtr.input(h.Key(Keys.VK_ESCAPE)) == false, 'pause does not steal menu input')
mgr:RemoveFromStack('menu')
covered = false
ContextPtr.show()
check(mgr:GetTop() == dialog, 'closing options restores the existing pause dialog')
check(transientClosed == 1, 'uncovering does not rebuild or repeat overlay cleanup')
check(dialog.TrapInput == true, 'modal traps gameplay input across manager routes')
local originalGestures = gestures
gestures = { 'LOC_OPTIONS_KEY_SHIFT + LOC_OPTIONS_KEY_CONTROL + LOC_OPTIONS_KEY_P' }
local reordered = CAIWidgetHelpers_InputHelp.GetActionKeyBindings('CAIOnlinePause')
check(#reordered == 1 and reordered[1].Key == Keys.P and reordered[1].IsControl and reordered[1].IsShift, 'localized modifier order and spaces supported')
gestures = { '' }
check(#CAIWidgetHelpers_InputHelp.GetActionKeyBindings('CAIOnlinePause') == 0, 'unbound gesture creates no hard-coded fallback')
gestures = originalGestures
local function Press(key, options)
    options = options or {}
    options.Message = KeyEvents.KeyDown
    ContextPtr.input(h.Key(key, options))
    options.Message = KeyEvents.KeyUp
    return ContextPtr.input(h.Key(key, options))
end
local beforeRequest = broadcasts
check(ContextPtr.input(h.Key(Keys.P, { Control = true, Shift = true, Message = KeyEvents.KeyDown })) == true and broadcasts == beforeRequest + 1 and not requests[1], 'primary keydown immediately toggles pause')
check(ContextPtr.input(h.Key(Keys.P, { Control = true, Shift = true })) == true, 'primary keyup is consumed without toggling')
check(broadcasts == beforeRequest + 1 and not requests[1], 'key release does not toggle again')
ContextPtr.input(h.Key(Keys.P, { Control = true, Shift = true, Message = KeyEvents.KeyDown }))
ContextPtr.input(h.Key(Keys.P, { Control = true, Shift = true, Message = KeyEvents.KeyDown }))
check(broadcasts == beforeRequest + 3 and not requests[1], 'each delivered keydown runs directly without repeat suppression')
ContextPtr.input(h.Key(Keys.P, { Control = true, Shift = true }))
check(Press(Keys.VK_F8, { Alt = true }) == true and requests[1], 'alternate gesture toggles local request')
gestures[1] = 'LOC_OPTIONS_KEY_CONTROL+LOC_OPTIONS_KEY_Q'
check(Press(Keys.Q, { Control = true }) == true and not requests[1], 'changed binding read live and toggles')
Press(Keys.Q, { Control = true })
check(requests[1], 'second press restores request')
check(ContextPtr.input(h.Key(Keys.P, { Control = true, Shift = true })) == true, 'old binding is no longer forwarded')
check(ContextPtr.input(h.Key(Keys.X)) == true, 'unrelated gameplay input trapped')
CAI.Active = false
check(ContextPtr.input(h.Key(Keys.X)) == false, 'suspended mod leaves native input available')
CAI.Active = true
Events.PlayerInfoChanged()
Events.LoadScreenClose()
check(#entries == 0 and nativeChecks == 3, 'unchanged state is silent and callbacks not duplicated')
requests[2] = true
Events.PlayerInfoChanged()
check(#entries == 0, 'second remote request does not repeat pause announcement')
Press(Keys.Q, { Control = true })
check(not requests[1] and requests[2], 'local cancellation leaves remote request intact')
check(button:GetLabel() == 'LOC_CAI_PAUSE_REQUEST', 'button changes to request pause after cancellation')
check(#entries == 0 and h.Speech[#h.Speech] == 'LOC_CAI_PAUSE_REQUEST_OFF', 'direct cancellation speech while still paused without history entry')
pauseID = 1
Events.PlayerInfoChanged()
check(#entries == 0, 'owner handoff does not announce unpause or repeated pause')
Press(Keys.Q, { Control = true })
check(requests[1] and h.Speech[#h.Speech] == 'LOC_CAI_PAUSE_REQUEST_ON', 'can request pause while already paused')
Press(Keys.Q, { Control = true })
check(not requests[1] and h.Speech[#h.Speech] == 'LOC_CAI_PAUSE_REQUEST_OFF', 'can withdraw additional request')
requests[2], paused, pauseID = false, false, -1
Events.GameConfigChanged()
check(#entries == 0, 'actual unpause adds no buffer announcement')
Events.LoadScreenClose()
check(#entries == 0, 'unchanged unpaused state stays silent')
check(mgr:GetTop() == world, 'native unpause removes dialog and restores prior root')
for _, mode in ipairs({ 'single', 'matchmaking', 'hotseat', 'editor', 'suspended', 'no-player' }) do
    network, matchmaking, hotseat, editor, CAI.Active = true, false, false, false, true
    if mode == 'single' then network = false
    elseif mode == 'matchmaking' then matchmaking = true
    elseif mode == 'hotseat' then hotseat = true
    elseif mode == 'editor' then editor = true
    elseif mode == 'suspended' then CAI.Active = false
    else localID = -1 end
    local sent, count = broadcasts, #entries
    Events.InputActionStarted('CAIOnlinePause')
    check(broadcasts == sent and #entries == count, 'no request or feedback for ' .. mode)
end
network, matchmaking, hotseat, editor, CAI.Active, localID = true, false, false, false, true, 0
paused, pauseID = true, PlayerTypes.OBSERVER
Events.GameConfigChanged()
check(#entries == 0, 'pauser changes never add buffer entries')
local count = #entries
ContextPtr.shutdown()
local checks = nativeChecks
paused = false
Events.GameConfigChanged()
Events.PlayerInfoChanged()
Events.LoadScreenClose()
check(nativeChecks == checks and #entries == count, 'shutdown removes state listeners without false unpause')
local sent = broadcasts
Events.InputActionStarted('CAIOnlinePause')
check(broadcasts == sent, 'shutdown removes action listener')
-- Button and native event each toggle once; neither forcibly closes a still-paused dialog.
network, matchmaking, hotseat, editor, CAI.Active, localID = true, false, false, false, true, 0
paused, pauseID, covered = true, 1, true
h.Run('src/UI/inGame/PausePanel_CAI.lua')
check(mgr:GetWidgetById('CAIOnlinePause_Dialog') == nil, 'initial covered pause waits for native show')
covered = false
ContextPtr.show()
check(mgr:GetWidgetById('CAIOnlinePause_Dialog') ~= nil, 'deferred native show builds the pause dialog')
local request = mgr:GetWidgetById('CAIOnlinePause_Dialog'):GetActionButtons()[1]
local previous = broadcasts
request:Activate()
check(requests[1] and broadcasts == previous + 1, 'dialog button requests pause once')
check(mgr:GetWidgetById('CAIOnlinePause_Dialog') ~= nil, 'request keeps dialog while native pause remains')
request:Activate()
check(not requests[1] and broadcasts == previous + 2, 'dialog button cancels local request once')
ContextPtr.shutdown()
print('Pause dialog checks passed: ' .. assertions)
