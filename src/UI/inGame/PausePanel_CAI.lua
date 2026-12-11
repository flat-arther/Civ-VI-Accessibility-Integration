include("caiUtils")
include("CAIWidgetHelpers_InputHelp")
include("PausePanel")

local pauseAction = Input.GetActionId("CAIOnlinePause")
local wasPaused = false
local mgr = CAI:GetUIManager()
local dialog
local status
local requestButton
local mirroredBindings = {}
local installedBindings = {}
local rawPauseOwner

local function GetLocalPauseRequest()
    local player = PlayerConfigurations[Network.GetLocalPlayerID()]
    return player ~= nil and player:GetWantsPause()
end

-- Match WorldInput's OnlinePause eligibility and player-info broadcast.
local function RequestPause()
    rawPauseOwner = nil
    if CAI.Active == false then return end
    if not GameConfiguration.IsNetworkMultiplayer() or Network.IsMatchMaking()
        or GameConfiguration.IsHotseat() or WorldBuilder.IsActive() then return end
    local player = PlayerConfigurations[Network.GetLocalPlayerID()]
    if player == nil then
        LogWarn("PausePanel: no local player configuration for pause request")
        return
    end
    local wantsPause = not player:GetWantsPause()
    player:SetWantsPause(wantsPause)
    local tag = wantsPause and "LOC_CAI_PAUSE_REQUEST_ON" or "LOC_CAI_PAUSE_REQUEST_OFF"
    Speak(Locale.Lookup(tag))
    Network.BroadcastPlayerInfo()
end

local function OnPauseAction(actionId)
    if actionId ~= pauseAction then return end
    -- The modal uses Shell, outside the action's WorldOrPopup context. Its raw
    -- gesture bindings own the press while it is active.
    if dialog and mgr:GetTop() == dialog then return end
    RequestPause()
end

local function AnnouncePauseState()
    local paused = GameConfiguration.IsPaused()
    if paused == wasPaused then return end
    wasPaused = paused
    local text
    if paused then
        local playerID = GameConfiguration.GetPausePlayer()
        if playerID == PlayerTypes.OBSERVER or playerID == PlayerTypes.NONE then
            text = Controls.PauseTitle:GetText()
        else
            text = Controls.WaitingLabel:GetText()
        end
    else
        text = Locale.Lookup("LOC_CAI_GAME_UNPAUSED")
    end
    LuaEvents.CAIAppendToMessageBuffer(text, "notification")
end

local function RemoveDialog()
    if dialog then
        local id = dialog:GetId()
        dialog, status, requestButton = nil, nil, nil
        mirroredBindings, installedBindings, rawPauseOwner = {}, {}, nil
        mgr:RemoveFromStack(id)
    end
end

local function RefreshPauseBindings()
    -- Resolve both configured keyboard gestures; never hard-code Ctrl+Shift+P.
    -- Native WorldOrPopup excludes Shell, which the modal manager activates.
    for _, binding in ipairs(installedBindings) do
        for i = #dialog.InputMap, 1, -1 do
            if dialog.InputMap[i] == binding then table.remove(dialog.InputMap, i) end
        end
    end
    installedBindings = {}
    mirroredBindings = CAIWidgetHelpers_InputHelp.GetActionKeyBindings(pauseAction)
    for _, binding in ipairs(mirroredBindings) do
        binding.MSG = KeyEvents.KeyUp
        binding.Description = "LOC_OPTIONS_HOTKEY_ONLINE_PAUSE"
        local signature = tostring(binding.Key) .. ":" .. tostring(binding.IsControl)
            .. ":" .. tostring(binding.IsShift) .. ":" .. tostring(binding.IsAlt)
        local down = {
            Key = binding.Key, IsControl = binding.IsControl, IsShift = binding.IsShift, IsAlt = binding.IsAlt,
            MSG = KeyEvents.KeyDown,
            Action = function() rawPauseOwner = signature; return true end,
        }
        binding.Action = function()
            if rawPauseOwner == signature then
                rawPauseOwner = nil
                RequestPause()
            end
            return true
        end
        binding.BeginPress = down.Action
        dialog:AddInputBinding(down)
        dialog:AddInputBinding(binding)
        installedBindings[#installedBindings + 1] = down
        installedBindings[#installedBindings + 1] = binding
    end
end

local function SyncDialog()
    if not GameConfiguration.IsPaused() or ContextPtr:IsHidden() then
        RemoveDialog()
        return
    end
    if dialog then return end
    -- Close CAI-only transient views through their existing cleanup callbacks,
    -- including child help/settings overlays owned by a higher native root.
    mgr:CloseSuspendModals()
    dialog = mgr:CreateWidget("CAIOnlinePause_Dialog", "Dialog", {
        Label = function() return Controls.PauseTitle:GetText() end,
        TrapInput = true,
    })
    status = mgr:CreateWidget("CAIOnlinePause_Status", "StaticText", {
        Label = function() return Controls.WaitingLabel:GetText() end,
    })
    requestButton = mgr:CreateWidget("CAIOnlinePause_Request", "Button", {
        Label = function()
            local tag = GetLocalPauseRequest() and "LOC_CAI_PAUSE_CANCEL_REQUEST" or "LOC_CAI_PAUSE_REQUEST"
            return Locale.Lookup(tag)
        end,
    })
    requestButton:On("activate", RequestPause)
    dialog:On("focus_leave", function() rawPauseOwner = nil end)
    dialog:AddChild(status)
    dialog:SetButtons({ requestButton }, 1)
    dialog:AddInputBinding({
        Key = Keys.VK_ESCAPE,
        MSG = KeyEvents.KeyUp,
        Description = "LOC_OPTIONS_HOTKEY_GLOBAL_PAUSEMENU",
        Action = function() OnMenu(); return true end,
    })
    RefreshPauseBindings()
    mgr:Push(dialog, { priority = PopupPriority.PausePanel, focus = status })
    mgr:DismissAbovePriority(PopupPriority.PausePanel)
end

local NativeCheckPausedState = CheckPausedState
CheckPausedState = function()
    NativeCheckPausedState()
    AnnouncePauseState()
    SyncDialog()
end

-- Native Initialize already registered the original function during include.
if not GameConfiguration.IsHotseat() and not WorldBuilder.IsActive() then
    for _, event in ipairs({ Events.GameConfigChanged, Events.PlayerInfoChanged, Events.LoadScreenClose }) do
        event.Remove(NativeCheckPausedState)
        event.Add(CheckPausedState)
    end
    AnnouncePauseState()
    SyncDialog()
end
Events.InputActionTriggered.Add(OnPauseAction)
ContextPtr:SetHideHandler(SyncDialog)
ContextPtr:SetInputHandler(function(input)
    if not dialog or mgr:GetTop() ~= dialog then return false end
    if CAI.Active == false then return mgr:HandleInput(input) end
    -- Read live gestures again after returning from the keyboard settings.
    RefreshPauseBindings()
    if input:GetKey() == Keys.VK_ESCAPE then
        if input:GetMessageType() == KeyEvents.KeyUp then OnMenu() end
        return true
    end
    for _, binding in ipairs(mirroredBindings) do
        if input:GetKey() == binding.Key and input:IsControlDown() == binding.IsControl
            and input:IsShiftDown() == binding.IsShift and input:IsAltDown() == binding.IsAlt then
            if input:GetMessageType() == KeyEvents.KeyDown then binding.BeginPress()
            elseif input:GetMessageType() == KeyEvents.KeyUp then binding.Action(dialog) end
            return true
        end
    end
    if mgr:HandleInput(input) then return true end
    return true
end, true)

local NativeOnShutdown = OnShutdown
ContextPtr:SetShutdown(function()
    NativeOnShutdown()
    Events.InputActionTriggered.Remove(OnPauseAction)
    RemoveDialog()
end)
