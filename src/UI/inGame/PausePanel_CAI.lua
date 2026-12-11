include("caiUtils")
include("PausePanel")

local mgr = CAI:GetUIManager()
local pauseAction = Input.GetActionId("CAIOnlinePause")
local dialog
local status
local lastText

-- Match WorldInput's OnlinePause eligibility and player-info broadcast.
-- Cancel explicitly clears the local request; it must never toggle it on.
local function RequestPause(cancel)
    if not GameConfiguration.IsNetworkMultiplayer() or Network.IsMatchMaking()
        or GameConfiguration.IsHotseat() or WorldBuilder.IsActive() then return end
    local player = PlayerConfigurations[Network.GetLocalPlayerID()]
    if player == nil then
        LogWarn("PausePanel: no local player configuration for pause request")
        return
    end
    local wantsPause = not cancel and not player:GetWantsPause()
    player:SetWantsPause(wantsPause)
    Network.BroadcastPlayerInfo()
end

local function RemoveDialog()
    if dialog then
        local id = dialog:GetId()
        dialog, status, lastText = nil, nil, nil
        mgr:RemoveFromStack(id)
    end
end

local function SyncDialog()
    if ContextPtr:IsHidden() then
        RemoveDialog()
        return
    end
    local text = Controls.WaitingLabel:GetText()
    if dialog then
        if text ~= lastText and mgr:GetTop() == dialog then
            status:Announce({ "label" })
        end
        lastText = text
        return
    end
    dialog = mgr:CreateWidget("CAIOnlinePause_Dialog", "Dialog", {
        Label = function() return Controls.PauseTitle:GetText() end,
    })
    status = mgr:CreateWidget("CAIOnlinePause_Status", "StaticText", {
        Label = function() return Controls.WaitingLabel:GetText() end,
    })
    local cancel = mgr:CreateWidget("CAIOnlinePause_Cancel", "Button", {
        Label = function() return Locale.Lookup("LOC_CANCEL") end,
    })
    cancel:On("activate", function() RequestPause(true) end)
    dialog:AddChild(status)
    dialog:SetButtons({ cancel }, 1)
    lastText = text
    mgr:Push(dialog, { priority = PopupPriority.PausePanel, focus = status })
end

local NativeCheckPausedState = CheckPausedState
CheckPausedState = function()
    NativeCheckPausedState()
    SyncDialog()
end

local function OnPauseAction(actionId)
    if CAI.Active ~= false and actionId == pauseAction then RequestPause(false) end
end

-- Native Initialize already registered the original function during include.
if not GameConfiguration.IsHotseat() and not WorldBuilder.IsActive() then
    for _, event in ipairs({ Events.GameConfigChanged, Events.PlayerInfoChanged, Events.LoadScreenClose }) do
        event.Remove(NativeCheckPausedState)
        event.Add(CheckPausedState)
    end
end
Events.InputActionTriggered.Add(OnPauseAction)
ContextPtr:SetHideHandler(function() SyncDialog() end)
ContextPtr:SetInputHandler(function(input)
    if dialog and mgr:GetTop() == dialog then return mgr:HandleInput(input) end
    return false
end, true)

local NativeOnShutdown = OnShutdown
ContextPtr:SetShutdown(function()
    NativeOnShutdown()
    Events.InputActionTriggered.Remove(OnPauseAction)
    RemoveDialog()
end)
SyncDialog()
