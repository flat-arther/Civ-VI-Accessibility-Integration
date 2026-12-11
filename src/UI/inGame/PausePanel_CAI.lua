include("caiUtils")
include("PausePanel")

-- This status popup must not take keyboard input from accessible screens.
ContextPtr:SetInputHandler(nil, true)

local pauseAction = Input.GetActionId("CAIOnlinePause")
local wasPaused = false

-- Match WorldInput's OnlinePause eligibility and player-info broadcast.
local function OnPauseAction(actionId)
    if CAI.Active == false or actionId ~= pauseAction then return end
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

local NativeCheckPausedState = CheckPausedState
CheckPausedState = function()
    NativeCheckPausedState()
    AnnouncePauseState()
end

-- Native Initialize already registered the original function during include.
if not GameConfiguration.IsHotseat() and not WorldBuilder.IsActive() then
    for _, event in ipairs({ Events.GameConfigChanged, Events.PlayerInfoChanged, Events.LoadScreenClose }) do
        event.Remove(NativeCheckPausedState)
        event.Add(CheckPausedState)
    end
    AnnouncePauseState()
end
Events.InputActionTriggered.Add(OnPauseAction)

local NativeOnShutdown = OnShutdown
ContextPtr:SetShutdown(function()
    NativeOnShutdown()
    Events.InputActionTriggered.Remove(OnPauseAction)
end)
