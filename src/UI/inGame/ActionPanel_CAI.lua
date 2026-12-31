include("CAIModSupport")
include("CAIGameState")
include("CAIControl")
include("caiUtils")
include("Civ6Common")

if CAIModSupport.IsCivRoyaleScenarioActive() then
    include("ActionPanel_CivRoyaleScenario")
elseif CAIModSupport.IsWarMachineScenarioActive() then
    include("ActionPanel_WarMachineScenario")
elseif CAIModSupport.IsBlackDeathScenarioActive() then
    include("ActionPanel_BlackDeathScenario")
elseif IsExpansion2Active() then
    include("ActionPanel_Expansion2")
elseif IsExpansion1Active() then
    include("ActionPanel_Expansion1")
else
    include("ActionPanel")
end
PopupDialog.KeepWidgetThroughButtonActions()

local mgr = CAI:GetUIManager()

local ACTION_PANEL_LIST_ID = "CAIActionPanelTurnBlockerList"
local END_TURN_ACTION = Input.GetActionId("EndTurn")
local CAI_END_TURN_ACTION = Input.GetActionId("ReplaceEndTurn_CAI")
local CAI_SPEAK_TURN_BLOCKERS_ACTION = Input.GetActionId("ActionPanelSpeakTurnBlockers")
local CAI_OPEN_TURN_BLOCKERS_ACTION = Input.GetActionId("ActionPanelOpenTurnBlockers")
local CAI_SPEAK_ERA_AGE_ACTION = Input.GetActionId("ActionPanelSpeakEraAge")
local CAI_SPEAK_ERA_SCORE_DETAILS_ACTION = Input.GetActionId("ActionPanelSpeakEraScoreDetails")
local m_caiTutorialActionPanelAllowed = false
local m_caiLastObservedActionTooltip = nil
local lastWaitingTurn = nil
local pendingWaitingTurn = nil
local remoteTurns = {}
local IsTutorialActionPanelAllowed = nil


local function CanSpeakCurrentAction()
    if ContextPtr:IsHidden() then return false end
    if IsTutorialActionPanelAllowed ~= nil and not IsTutorialActionPanelAllowed() then return false end

    local playerID = Game.GetLocalPlayer()
    if playerID == nil or playerID < 0 then return false end

    return true
end

local function IsBetweenTurns()
    local player = Players[Game.GetLocalPlayer()]
    return player ~= nil and not player:IsTurnActive()
end

local function ShouldAutoSpeakCurrentAction(betweenTurns)
    if betweenTurns then
        return CAISettings.GetBool("SpeakBetweenTurnsMessage")
    end
    if NotificationManager.GetFirstEndTurnBlocking(Game.GetLocalPlayer())
        == EndTurnBlockingTypes.ENDTURN_BLOCKING_UNIT_NEEDS_ORDERS then
        return true
    end
    return CAISettings.GetBool("SpeakTurnBlockers")
end

local function SpeakCurrentActionTooltip(force, onDemand)
    if not CanSpeakCurrentAction() then return end

    local tooltip = CAIControl.Tooltip(Controls.EndTurnButton)
    if tooltip == "" then return end
    local betweenTurns = IsBetweenTurns()
    if betweenTurns and GameConfiguration.IsNetworkMultiplayer() then
        -- The waiting tooltip changes with the roster, even after we end our turn.
        if not onDemand and pendingWaitingTurn ~= Game.GetCurrentGameTurn() then return end
        pendingWaitingTurn = nil
    elseif not force and tooltip == m_caiLastObservedActionTooltip then
        return
    end

    m_caiLastObservedActionTooltip = tooltip
    if onDemand or ShouldAutoSpeakCurrentAction(betweenTurns) then
        Speak(tooltip)
    end
end

local function OnLocalTurnEnded()
    if not GameConfiguration.IsNetworkMultiplayer() then return end
    local turn = Game.GetCurrentGameTurn()
    if lastWaitingTurn == turn then return end
    lastWaitingTurn = turn
    pendingWaitingTurn = turn
    ContextPtr:RequestRefresh()
end

local function OnRemoteTurnChanged(playerID, ended)
    if not GameConfiguration.IsNetworkMultiplayer() or playerID == Game.GetLocalPlayer() then return end
    local player = Players[playerID]
    local config = PlayerConfigurations[playerID]
    if not player or not config or not player:IsHuman() or not player:IsMajor() then return end

    -- Track transitions even when speech is off.
    local turn = Game.GetCurrentGameTurn()
    local previous = remoteTurns[playerID]
    if previous and previous.turn == turn and previous.ended == ended then return end
    remoteTurns[playerID] = { turn = turn, ended = ended }
    if not CanSpeakCurrentAction() or not CAISettings.GetBool("AnnounceMultiplayerTurns") then return end
    local tag = ended and "LOC_CAI_PLAYER_ENDED_TURN" or "LOC_CAI_PLAYER_RESUMED_TURN"
    Speak(Locale.Lookup(tag, Locale.Lookup(config:GetPlayerName())), false)
end

IsTutorialActionPanelAllowed = function()
    if type(IsTutorialRunning) == "function" and IsTutorialRunning() then
        return m_caiTutorialActionPanelAllowed
    end
    return true
end

local function IsActionPanelInputEnabled()
    return IsTutorialActionPanelAllowed()
        and CAIControl.IsHidden(Controls.TutorialSlowTurnEnableAnim)
end

local function IsEndTurnActionEnabled()
    return not ContextPtr:IsHidden()
        and IsActionPanelInputEnabled()
        and not CAIControl.IsDisabled(Controls.EndTurnButton)
        and not CAIControl.IsDisabled(Controls.EndTurnButtonLabel)
end

local function CloseTurnBlockerList()
    if mgr then
        mgr:RemoveFromStack(ACTION_PANEL_LIST_ID)
    end
end

local function CountBlockerType(blockerType)
    local playerID = CAIGameState.GetLocalPlayerID()
    if playerID == nil then return 0 end

    local count = 0
    local blockers = NotificationManager.GetAllEndTurnBlocking(playerID)
    if blockers == nil then return count end

    for _, currentType in ipairs(blockers) do
        if currentType == blockerType then
            count = count + 1
        end
    end
    return count
end

local function MakeActionButton(list, data)
    local btn = mgr:CreateWidget(mgr:GenerateWidgetId("CAIActionPanelButton"), "Button", {
        Label = data.Label,
        Tooltip = data.Tooltip,
        Value = data.Value,
        HiddenPredicate = data.HiddenPredicate,
        DisabledPredicate = data.DisabledPredicate,
    })
    btn:SetFocusSound("Main_Menu_Mouse_Over")
    btn:On("activate", function(w)
        if w:IsHidden() then return end
        if w:IsDisabled() then return end
        CloseTurnBlockerList()
        data.OnActivate()
    end)
    list:AddChild(btn)
    return btn
end

local function AddPrimaryAction(list, activeBlocker)
    MakeActionButton(list, {
        Label = function()
            local text = CAIControl.Text(Controls.EndTurnText)
            if text ~= "" then return text end

            local info = activeBlocker and g_kMessageInfo and g_kMessageInfo[activeBlocker] or nil
            if info and info.Message then return info.Message end

            return Locale.Lookup("LOC_ACTION_PANEL_END_TURN")
        end,
        Tooltip = function()
            return CAIControl.Tooltip(Controls.EndTurnButton)
        end,
        Value = function()
            if activeBlocker == nil then return "" end

            local count = CountBlockerType(activeBlocker)
            if count >= 2 then
                return Locale.Lookup("LOC_CAI_ACTION_PANEL_BLOCKER_COUNT", count)
            end
            return ""
        end,
        HiddenPredicate = function()
            return ContextPtr:IsHidden()
                or not IsActionPanelInputEnabled()
        end,
        DisabledPredicate = function()
            return CAIControl.IsDisabled(Controls.EndTurnButton)
                or CAIControl.IsDisabled(Controls.EndTurnButtonLabel)
        end,
        OnActivate = function()
            DoEndTurn()
        end,
    })
end

local function AddBlockerAction(list, blockerType, backingControl)
    local capturedType = blockerType
    local capturedControl = backingControl

    MakeActionButton(list, {
        Label = function()
            local info = g_kMessageInfo and g_kMessageInfo[capturedType] or nil
            if info and info.Message then return info.Message end
            return tostring(capturedType)
        end,
        Tooltip = function()
            local tooltip = CAIControl.Tooltip(capturedControl)
            if tooltip ~= "" then return tooltip end

            local info = g_kMessageInfo and g_kMessageInfo[capturedType] or nil
            if info and info.ToolTip then return info.ToolTip end
            return ""
        end,
        Value = function()
            local count = CountBlockerType(capturedType)
            if count >= 2 then
                return Locale.Lookup("LOC_CAI_ACTION_PANEL_BLOCKER_COUNT", count)
            end
            return ""
        end,
        HiddenPredicate = function()
            return ContextPtr:IsHidden()
                or not IsActionPanelInputEnabled()
        end,
        DisabledPredicate = function()
            return capturedControl ~= nil and CAIControl.IsDisabled(capturedControl)
        end,
        OnActivate = function()
            DoEndTurn(capturedType)
        end,
    })
end

local function BuildTurnBlockerList()
    if not mgr then return nil end

    local playerID = CAIGameState.GetLocalPlayerID()
    if playerID == nil then return nil end

    local list = mgr:CreateWidget(ACTION_PANEL_LIST_ID, "List", {
        Label = function() return Locale.Lookup("LOC_CAI_ACTION_PANEL_TURN_BLOCKERS") end,
    })
    list:AddInputBinding({
        Key = Keys.VK_ESCAPE,
        Description = "LOC_CAI_KB_CLOSE",
        Action = function()
            CloseTurnBlockerList()
            return true
        end,
    })

    local activeBlocker = NotificationManager.GetFirstEndTurnBlocking(playerID)
    local blockers = NotificationManager.GetAllEndTurnBlocking(playerID) or {}
    local visibleTypes = {}
    local secondaryControlIndex = 2

    AddPrimaryAction(list, activeBlocker)
    if activeBlocker ~= nil then
        visibleTypes[activeBlocker] = true
    end

    for _, blockerType in ipairs(blockers) do
        if blockerType ~= activeBlocker and not visibleTypes[blockerType] then
            local backingControl = nil
            if secondaryControlIndex <= 4 then
                backingControl = Controls["TurnBlockerButton" .. tostring(secondaryControlIndex)]
                secondaryControlIndex = secondaryControlIndex + 1
            end

            AddBlockerAction(list, blockerType, backingControl)
            visibleTypes[blockerType] = true
        end
    end

    if list.Children == nil or #list.Children == 0 then
        list:AddChild(mgr:CreateWidget(mgr:GenerateWidgetId("CAIActionPanelStaticText"), "StaticText", {
            Label = function() return Locale.Lookup("LOC_CAI_ACTION_PANEL_NO_TURN_BLOCKERS") end,
        }))
    end

    return list
end

local function OpenTurnBlockerList()
    if ContextPtr:IsHidden() then return end
    if not IsActionPanelInputEnabled() then return end
    CloseTurnBlockerList()

    local list = BuildTurnBlockerList()
    if list ~= nil and #list:GetVisibleChildren() > 0 then
        mgr:Push(list, { priority = PopupPriority.Low })
    else
        Speak(Locale.Lookup("LOC_CAI_ACTION_PANEL_NO_TURN_BLOCKERS"))
    end
end

-- ===========================================================================
-- Era age speech
-- ===========================================================================
local function GetEraName()
    if IsExpansion1Active() or IsExpansion2Active() then
        local currentEra = Game.GetEras():GetCurrentEra()
        local kEraData = GameInfo.Eras[currentEra]
        if kEraData then return Locale.Lookup(kEraData.Name) end
    else
        local playerID = CAIGameState.GetLocalPlayerID()
        if playerID == nil then return nil end
        local player = Players[playerID]
        if player == nil then return nil end
        local eraIndex = player:GetEra() + 1
        for row in GameInfo.Eras() do
            if row.ChronologyIndex == eraIndex then
                return Locale.Lookup(row.Name)
            end
        end
    end
    return nil
end

local function SpeakEraAge()
    local playerID = CAIGameState.GetLocalPlayerID()
    if playerID == nil then return end

    local parts = {}

    local eraName = GetEraName()
    if eraName then
        table.insert(parts, eraName)
    end

    if not (IsExpansion1Active() or IsExpansion2Active()) then
        Speak(table.concat(parts, "[NEWLINE]"))
        return
    end

    local gameEras = Game.GetEras()
    if gameEras == nil then return end

    local isFinalEra = gameEras:GetCurrentEra() == gameEras:GetFinalEra()

    if not isFinalEra then
        local countdown = gameEras:GetNextEraCountdown() + 1
        if countdown > 0 then
            table.insert(parts, Locale.Lookup("LOC_GLORY_HUD_ERA_ENDS_IN", countdown))
        end
    end

    local score = gameEras:GetPlayerCurrentScore(playerID)
    table.insert(parts, Locale.Lookup("LOC_ERA_SCORE_HEADER") .. " " .. score)

    if gameEras:HasHeroicGoldenAge(playerID) then
        table.insert(parts, Locale.Lookup("LOC_ERA_PROGRESS_HEROIC_AGE"))
    elseif gameEras:HasGoldenAge(playerID) then
        table.insert(parts, Locale.Lookup("LOC_ERA_PROGRESS_GOLDEN_AGE"))
    elseif gameEras:HasDarkAge(playerID) then
        table.insert(parts, Locale.Lookup("LOC_ERA_PROGRESS_DARK_AGE"))
    else
        table.insert(parts, Locale.Lookup("LOC_ERA_PROGRESS_NORMAL_AGE"))
    end

    if not isFinalEra then
        local darkAgeThreshold = gameEras:GetPlayerDarkAgeThreshold(playerID)
        local goldenAgeThreshold = gameEras:GetPlayerGoldenAgeThreshold(playerID)
        table.insert(parts, Locale.Lookup("LOC_CAI_ACTION_PANEL_ERA_THRESHOLDS",
            darkAgeThreshold, goldenAgeThreshold))
    end

    local activeCommemorations = gameEras:GetPlayerActiveCommemorations(playerID)
    if activeCommemorations and #activeCommemorations > 0 then
        table.insert(parts, Locale.Lookup("LOC_CAI_ACTION_PANEL_DEDICATIONS"))
        for _, activeCommemoration in ipairs(activeCommemorations) do
            local commemorationInfo = GameInfo.CommemorationTypes[activeCommemoration]
            if commemorationInfo ~= nil then
                local dedicationName = commemorationInfo.CategoryDescription and
                    Locale.Lookup(commemorationInfo.CategoryDescription) or ""
                local bonusText = nil
                if gameEras:HasGoldenAge(playerID) then
                    bonusText = Locale.Lookup(commemorationInfo.GoldenAgeBonusDescription)
                    if gameEras:IsPlayerAlwaysAllowedCommemorationQuest(playerID) then
                        bonusText = bonusText .. ", " .. Locale.Lookup(commemorationInfo.NormalAgeBonusDescription)
                    end
                elseif gameEras:HasDarkAge(playerID) then
                    bonusText = Locale.Lookup(commemorationInfo.DarkAgeBonusDescription)
                else
                    bonusText = Locale.Lookup(commemorationInfo.NormalAgeBonusDescription)
                end
                if bonusText then
                    local afterNewline = string.match(bonusText, "%[NEWLINE%](.+)")
                    if afterNewline then
                        bonusText = afterNewline
                    end
                    table.insert(parts, dedicationName .. ": " .. bonusText)
                end
            end
        end
    end

    Speak(table.concat(parts, "[NEWLINE]"))
end

-- Kept global so optional mod integrations can extend the same readout.
function GetEraScoreDetailsLines()
    local playerID = CAIGameState.GetLocalPlayerID()
    if playerID == nil then return {} end

    local gameEras = Game.GetEras()
    if gameEras == nil then return {} end

    local parts = {
        Locale.Lookup("LOC_ERA_SCORE_HEADER") .. " " .. gameEras:GetPlayerCurrentScore(playerID),
    }

    local previousTotal = 0
    for _, source in ipairs(gameEras:GetPlayerPreviousEraScoreBreakdown(playerID)) do
        for _, value in pairs(source) do previousTotal = previousTotal + value end
    end
    if previousTotal > 0 then
        table.insert(parts, Locale.Lookup("LOC_ERAS_PREVIOUS_ERA_TOTAL_SCORE") .. ", " .. previousTotal)
    end

    for _, source in ipairs(gameEras:GetPlayerCurrentEraScoreBreakdown(playerID)) do
        for sourceText, value in pairs(source) do
            if value > 0 then table.insert(parts, sourceText .. ", " .. value) end
        end
    end

    return parts
end

if CAIModSupport.IsRealEraTrackerActive() then
    include("ActionPanel_RealEraTracker_CAI")
end

local function SpeakEraScoreDetails()
    local parts = GetEraScoreDetailsLines()
    if #parts > 0 then Speak(table.concat(parts, "[NEWLINE]")) end
end

-- ===========================================================================
-- Input
-- ===========================================================================
OnInputActionStarted = WrapFunc(OnInputActionTriggered, function(orig, actionId)
    if not IsCAIActive() then
        orig(actionId)
        return
    end
    if ContextPtr:IsHidden() then return end

    if actionId == CAI_SPEAK_TURN_BLOCKERS_ACTION then
        SpeakCurrentActionTooltip(true, true)
        return
    end

    if actionId == CAI_OPEN_TURN_BLOCKERS_ACTION then
        OpenTurnBlockerList()
        return
    end

    if actionId == CAI_SPEAK_ERA_AGE_ACTION then
        if not GameCapabilities.HasCapability("CAPABILITY_ERAS") then
            Speak(Locale.Lookup("LOC_CAI_ACTION_PANEL_ERA_NOT_AVAILABLE"))
        else
            SpeakEraAge()
        end
        return
    end

    if actionId == CAI_SPEAK_ERA_SCORE_DETAILS_ACTION then
        if not GameCapabilities.HasCapability("CAPABILITY_ERAS") then
            Speak(Locale.Lookup("LOC_CAI_ACTION_PANEL_ERA_NOT_AVAILABLE"))
        else
            SpeakEraScoreDetails()
        end
        return
    end

    if actionId == CAI_END_TURN_ACTION or actionId == END_TURN_ACTION then
        if not IsEndTurnActionEnabled() then return end
        local playerID = Game.GetLocalPlayer()
        local player = Players[playerID]
        local blocker = NotificationManager.GetFirstEndTurnBlocking(playerID)
        local selectsUnit = player ~= nil
            and not (player:CanUnreadyTurn() and not UI.IsTurnTimerElapsed(playerID))
            and not UI.IsProcessingMessages()
            and (blocker == EndTurnBlockingTypes.ENDTURN_BLOCKING_UNIT_NEEDS_ORDERS
                or blocker == EndTurnBlockingTypes.ENDTURN_BLOCKING_UNITS
                or blocker == EndTurnBlockingTypes.ENDTURN_BLOCKING_STACKED_UNITS
                or (blocker == EndTurnBlockingTypes.NO_ENDTURN_BLOCKING and CheckUnitsHaveMovesState()))
        local selected = UI.GetHeadSelectedUnit()
        local previousOwner = selected and selected:GetOwner()
        local previousID = selected and selected:GetID()
        orig(END_TURN_ACTION)
        if selectsUnit then
            selected = UI.GetHeadSelectedUnit()
            if selected == nil then
                Speak(Locale.Lookup("LOC_CAI_NO_READY_UNITS"))
            elseif selected:GetOwner() == previousOwner and selected:GetID() == previousID then
                Speak(Locale.Lookup("LOC_CAI_NO_MORE_UNITS", Locale.Lookup(selected:GetName())))
            end
        end
        return
    end
end)

OnRefresh = WrapFunc(OnRefresh, function(orig, ...)
    orig(...)
    SpeakCurrentActionTooltip(false, false)
end)

function OnCAIActionPanelInputHandler(inputStruct)
    if mgr then
        local handled = mgr:HandleInput(inputStruct)
        if handled then return true end
    end
    return false
end

LuaEvents.CAI_TutorialActionPanelAllowed.Add(function(isAllowed)
    m_caiTutorialActionPanelAllowed = isAllowed == true
end)

LateInitialize = WrapFunc(LateInitialize, function(orig, ...)
    orig(...)
    Events.InputActionTriggered.Remove(OnInputActionTriggered)
end)

ContextPtr:SetRefreshHandler(OnRefresh)
ContextPtr:SetInputHandler(OnCAIActionPanelInputHandler, true)
Events.InputActionStarted.Add(OnInputActionStarted)
Events.LocalPlayerTurnEnd.Add(OnLocalTurnEnded)
Events.RemotePlayerTurnEnd.Add(function(playerID) OnRemoteTurnChanged(playerID, true) end)
Events.PlayerTurnActivated.Add(function(playerID, firstTimeThisTurn)
    if firstTimeThisTurn == false then OnRemoteTurnChanged(playerID, false) end
end)
