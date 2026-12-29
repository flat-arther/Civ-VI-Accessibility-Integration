include("CAIModSupport")
include("caiUtils")
include("inGameHelpers_CAI")
include("CAIUnitBrowser")
include("CAINuclearCombatResults")
include("interfaceInfoHelpers_CAI")
include("hexCoordUtils_CAI")
include("Civ6Common")

if CAIModSupport.IsPiratesScenarioActive() then
    include("UnitPanel_PiratesScenario")
elseif CAIModSupport.IsCivRoyaleScenarioActive() then
    include("UnitPanel_CivRoyaleScenario")
elseif CAIModSupport.IsBlackDeathScenarioActive() then
    include("UnitPanel_BlackDeathScenario")
elseif IsExpansion2Active ~= nil and IsExpansion2Active() then
    include("UnitPanel_Expansion2")
else
    include("UnitPanel")
end

local mgr = CAI:GetUIManager()
local CAICursor = CAI:GetCursor()
local m_IsGameStarted = false

local UNIT_ACTION_LIST_ID = "CAIUnitPanelActionList"
local UNIT_ABILITIES_LIST_ID = "CAIUnitAbilitiesList"
local UNIT_ABILITY_INFO_LIMIT = 10
local UNIT_BUILD_IMPROVEMENTS_SUBMENU_ID = "CAIUnitBuildImprovementsSubMenu"
local UNIT_SIMPLE_PROMOTION_LIST_ID = "CAIUnitPanelSimplePromotionList"
local UNIT_NAME_PANEL_ID = "CAIUnitPanelNamePanel"
local UNIT_NAME_EDIT_ID = "CAIUnitPanelNameEdit"
local UNIT_DESTINATION_LIST_ID = "CAIUnitPanelDestinationList"

local openUnitListAction = SafeActionId("UI_UnitPanelOpenUnitList")
local unitViewAbilitiesAction = SafeActionId("UnitViewAbilities")
local selectionActionsAction = SafeActionId("SelectionActions")
local caiDeleteUnitAction = SafeActionId("CAIDeleteUnit")
local promoteActionHash = GameInfo.UnitCommands["UNITCOMMAND_PROMOTE"] ~= nil and
    GameInfo.UnitCommands["UNITCOMMAND_PROMOTE"].Hash or
    UnitCommandTypes.PROMOTE
local upgradeActionHash = GameInfo.UnitCommands["UNITCOMMAND_UPGRADE"] ~= nil and
    GameInfo.UnitCommands["UNITCOMMAND_UPGRADE"].Hash or
    UnitCommandTypes.UPGRADE
local deleteActionHash = GameInfo.UnitCommands["UNITCOMMAND_DELETE"] ~= nil and
    GameInfo.UnitCommands["UNITCOMMAND_DELETE"].Hash or
    UnitCommandTypes.DELETE

local UnitActionList = nil
local SimplePromotionList = nil
local UnitNamePanel = nil
local UnitNameEdit = nil
local UnitDestinationList = nil

local UNIT_ACTION_INTENT_TIMEOUT = 5
local pendingUnitActionIntents = {}
local unitOperationResults = {}
local unitCommandResults = {}

local actionResultLookups = {
    feature = function(id) return GameInfo.Features[id] end,
    improvement = function(id) return GameInfo.Improvements[id] end,
    resource = function(id) return GameInfo.Resources[id] end,
    route = function(id) return GameInfo.Routes[id] end,
}

local function StaticActionResult(key)
    return { Key = key }
end

local function NamedActionResult(key, kind, id, fallbackKey)
    if id == nil or id == -1 then
        return StaticActionResult(fallbackKey)
    end
    return {
        Key = key,
        NameKind = kind,
        NameID = id,
        FallbackKey = fallbackKey,
    }
end

local function GetUnitPlot(unit)
    return Map.GetPlot(unit:GetX(), unit:GetY())
end

local function BuildImprovementResult(unit, action)
    return NamedActionResult("LOC_CAI_UNIT_ACTION_BUILT", "improvement",
        action ~= nil and action.Index or nil, "LOC_CAI_UNIT_ACTION_IMPROVEMENT_BUILT")
end

local function BuildRouteResult(unit, action, callbackVoid1, actionHash)
    local canStart, results = UnitManager.CanStartOperation(
        unit, actionHash, nil, false, OperationResultsTypes.NO_TARGETS)
    local routeResultKey = UnitOperationResults.ROUTE_TYPE
    local routeType = canStart and results ~= nil and routeResultKey ~= nil and results[routeResultKey] or nil
    return NamedActionResult("LOC_CAI_UNIT_ACTION_BUILT", "route", routeType,
        "LOC_CAI_UNIT_ACTION_ROUTE_BUILT")
end

local function BuildPlantedWoodsResult()
    local woods = GameInfo.Features["FEATURE_FOREST"]
    return NamedActionResult("LOC_CAI_UNIT_ACTION_PLANTED", "feature",
        woods ~= nil and woods.Index or nil, "LOC_CAI_UNIT_ACTION_WOODS_PLANTED")
end

local function BuildRemovedFeatureResult(unit)
    local plot = GetUnitPlot(unit)
    return NamedActionResult("LOC_CAI_UNIT_ACTION_REMOVED", "feature",
        plot ~= nil and plot:GetFeatureType() or nil, "LOC_CAI_UNIT_ACTION_FEATURE_REMOVED")
end

local function BuildHarvestedResourceResult(unit)
    local plot = GetUnitPlot(unit)
    return NamedActionResult("LOC_CAI_UNIT_ACTION_HARVESTED", "resource",
        plot ~= nil and plot:GetResourceType() or nil, "LOC_CAI_UNIT_ACTION_RESOURCE_HARVESTED")
end

local function BuildRemovedImprovementResult(unit)
    local plot = GetUnitPlot(unit)
    return NamedActionResult("LOC_CAI_UNIT_ACTION_REMOVED", "improvement",
        plot ~= nil and plot:GetImprovementType() or nil, "LOC_CAI_UNIT_ACTION_IMPROVEMENT_REMOVED")
end

local function BuildRepairedImprovementResult(unit)
    local plot = GetUnitPlot(unit)
    return NamedActionResult("LOC_CAI_UNIT_ACTION_REPAIRED", "improvement",
        plot ~= nil and plot:GetImprovementType() or nil, "LOC_CAI_UNIT_ACTION_IMPROVEMENT_REPAIRED")
end

local function BuildRepairedRouteResult(unit)
    local plot = GetUnitPlot(unit)
    return NamedActionResult("LOC_CAI_UNIT_ACTION_REPAIRED", "route",
        plot ~= nil and plot:GetRouteType() or nil, "LOC_CAI_UNIT_ACTION_ROUTE_REPAIRED")
end

local function AddOperationResult(operationType, config)
    local row = GameInfo.UnitOperations[operationType]
    if row ~= nil and row.Hash ~= nil then
        unitOperationResults[row.Hash] = config
    elseif row ~= nil then
        LogWarn("CAI UnitPanel skipped operation result without a hash: " .. operationType)
    end
end

local function AddCommandResult(commandType, config)
    local row = GameInfo.UnitCommands[commandType]
    if row ~= nil and row.Hash ~= nil then
        unitCommandResults[row.Hash] = config
    elseif row ~= nil then
        LogWarn("CAI UnitPanel skipped command result without a hash: " .. commandType)
    end
end

AddOperationResult("UNITOPERATION_BUILD_IMPROVEMENT", { Build = BuildImprovementResult })
AddOperationResult("UNITOPERATION_BUILD_ROUTE", { Build = BuildRouteResult })
AddOperationResult("UNITOPERATION_CLEAR_CONTAMINATION", { Key = "LOC_CAI_UNIT_ACTION_CONTAMINATION_CLEARED" })
AddOperationResult("UNITOPERATION_CONVERT_BARBARIANS", { Key = "LOC_CAI_UNIT_ACTION_BARBARIANS_CONVERTED" })
AddOperationResult("UNITOPERATION_DESIGNATE_PARK", { Key = "LOC_CAI_UNIT_ACTION_PARK_DESIGNATED" })
AddOperationResult("UNITOPERATION_FORTIFY", { Key = "LOC_CAI_WORLDTRACKER_UNIT_FORTIFIED" })
AddOperationResult("UNITOPERATION_HEAL", { Key = "LOC_UNITFLAG_ACTIVITY_HEALING" })
AddOperationResult("UNITOPERATION_HARVEST_RESOURCE", { Build = BuildHarvestedResourceResult })
AddOperationResult("UNITOPERATION_PLANT_FOREST", { Build = BuildPlantedWoodsResult })
AddOperationResult("UNITOPERATION_REMOVE_FEATURE", { Build = BuildRemovedFeatureResult })
AddOperationResult("UNITOPERATION_REMOVE_HERESY", { Key = "LOC_CAI_UNIT_ACTION_HERESY_REMOVED" })
AddOperationResult("UNITOPERATION_REMOVE_IMPROVEMENT", { Build = BuildRemovedImprovementResult })
AddOperationResult("UNITOPERATION_REPAIR", { Build = BuildRepairedImprovementResult })
AddOperationResult("UNITOPERATION_REPAIR_ROUTE", { Build = BuildRepairedRouteResult })
AddOperationResult("UNITOPERATION_REST_REPAIR", { Key = "LOC_CAI_UNIT_ACTION_RESTING_REPAIRING" })
AddOperationResult("UNITOPERATION_RETRAIN", { Key = "LOC_CAI_UNIT_ACTION_RETRAINED" })
AddOperationResult("UNITOPERATION_SKIP_TURN", { Key = "LOC_UNITOPERATION_SKIP_TURN_DESCRIPTION" })
AddOperationResult("UNITOPERATION_SLEEP", { Key = "LOC_CAI_WORLDTRACKER_UNIT_SLEEP" })
AddOperationResult("UNITOPERATION_SPREAD_RELIGION", { Key = "LOC_CAI_UNIT_ACTION_RELIGION_SPREAD" })
AddOperationResult("UNITOPERATION_ALERT", { Key = "LOC_UNITOPERATION_ALERT_DESCRIPTION" })
AddOperationResult("UNITOPERATION_RELIGIOUS_HEAL", { Key = "LOC_CAI_UNIT_ACTION_RELIGIOUS_UNITS_HEALED" })
AddOperationResult("UNITOPERATION_UPGRADE", { Key = "LOC_CAI_UNIT_ACTION_UPGRADED" })

AddCommandResult("UNITCOMMAND_WAKE", { Key = "LOC_UNITFLAG_ACTIVITY_AWAKE" })
AddCommandResult("UNITCOMMAND_UPGRADE", { Key = "LOC_CAI_UNIT_ACTION_UPGRADED" })
AddCommandResult("UNITCOMMAND_STOP_AUTOMATION", { Key = "LOC_CAI_UNIT_ACTION_AUTOMATION_STOPPED" })
AddCommandResult("UNITCOMMAND_GIFT", { Key = "LOC_CAI_UNIT_ACTION_GIFTED" })
AddCommandResult("UNITCOMMAND_ENTER_FORMATION", { Key = "LOC_CAI_UNIT_ACTION_FORMATION_JOINED" })
AddCommandResult("UNITCOMMAND_EXIT_FORMATION", { Key = "LOC_CAI_UNIT_ACTION_FORMATION_LEFT" })
AddCommandResult("UNITCOMMAND_ACTIVATE_GREAT_PERSON", { Key = "LOC_CAI_UNIT_ACTION_GREAT_PERSON_ACTIVATED" })
AddCommandResult("UNITCOMMAND_DISTRICT_PRODUCTION", { Key = "LOC_CAI_UNIT_ACTION_DISTRICT_PRODUCTION_ADDED" })
AddCommandResult("UNITCOMMAND_WONDER_PRODUCTION", { Key = "LOC_CAI_UNIT_ACTION_WONDER_PRODUCTION_ADDED" })
AddCommandResult("UNITCOMMAND_HARVEST_WONDER", { Key = "LOC_CAI_UNIT_ACTION_WONDER_HARVESTED" })
AddCommandResult("UNITCOMMAND_PET_THE_DOG", { Key = "LOC_CAI_UNIT_ACTION_DOG_PETTED" })

local function GetUnitActionIntentKey(kind, playerID, unitID, actionHash)
    return kind .. ":" .. tostring(playerID) .. ":" .. tostring(unitID) .. ":" .. tostring(actionHash)
end

local function ClearExpiredUnitActionIntents()
    local now = GetMonotonicTime()
    for key, intent in pairs(pendingUnitActionIntents) do
        if now - intent.StartTime > UNIT_ACTION_INTENT_TIMEOUT then
            pendingUnitActionIntents[key] = nil
        end
    end
end

local function RecordUnitActionIntent(kind, actionHash, config, action, callbackVoid1)
    local localPlayerID = Game.GetLocalPlayer()
    local unit = UI.GetHeadSelectedUnit()
    if localPlayerID == nil or localPlayerID == -1 or unit == nil or unit:GetOwner() ~= localPlayerID then
        return
    end

    local result = config.Build ~= nil and config.Build(unit, action, callbackVoid1, actionHash)
        or StaticActionResult(config.Key)
    ClearExpiredUnitActionIntents()
    local key = GetUnitActionIntentKey(kind, localPlayerID, unit:GetID(), actionHash)
    local intent = {
        Key = key,
        PlayerID = localPlayerID,
        UnitID = unit:GetID(),
        StartTime = GetMonotonicTime(),
        Result = result,
    }
    pendingUnitActionIntents[key] = intent
    return intent
end

local function ResolveUnitActionResult(result)
    if result.NameKind == nil then
        return Locale.Lookup(result.Key)
    end

    local lookup = actionResultLookups[result.NameKind]
    local row = lookup(result.NameID)
    if row == nil or row.Name == nil then
        LogWarn("CAI UnitPanel could not resolve " .. result.NameKind .. " action result id " ..
            tostring(result.NameID))
        return Locale.Lookup(result.FallbackKey)
    end
    return Locale.Lookup(result.Key, Locale.Lookup(row.Name))
end



local function ConfirmUnitActionIntent(kind, playerID, unitID, actionHash)
    if playerID ~= Game.GetLocalPlayer() then
        return
    end

    ClearExpiredUnitActionIntents()
    local key = GetUnitActionIntentKey(kind, playerID, unitID, actionHash)
    local intent = pendingUnitActionIntents[key]
    if intent == nil then
        return
    end

    pendingUnitActionIntents[key] = nil
    Speak(ResolveUnitActionResult(intent.Result))
end

local function ClearUnitActionIntents()
    pendingUnitActionIntents = {}
end

AddActionToTable = WrapFunc(AddActionToTable, function(orig, actionsTable, action, disabled, toolTipString,
                                                       actionHash, callbackFunc, callbackVoid1, callbackVoid2,
                                                       overrideIcon)
    -- Unit operations can carry a CAI HotkeyId from the data config even on a
    -- sighted install where the matching input action is not registered. In
    -- that case vanilla AddActionToTable takes its error branch and builds a
    -- UI.DataError string from action.IconId, which may be nil and crash the
    -- whole unit refresh. Drop the unresolved hotkey so vanilla skips binding it
    -- (the action stays usable through the UI; there is simply no hotkey).
    if action ~= nil and action.HotkeyId ~= nil and Input.GetActionId(action.HotkeyId) == nil then
        action.HotkeyId = nil
    end

    local kind = nil
    local config = unitOperationResults[actionHash]
    if config ~= nil then
        kind = "operation"
    else
        config = unitCommandResults[actionHash]
        if config ~= nil then
            kind = "command"
        end
    end

    if kind ~= nil then
        local originalCallback = callbackFunc
        callbackFunc = function(...)
            RecordUnitActionIntent(kind, actionHash, config, action, callbackVoid1)
            local result = originalCallback(...)
            return result
        end
    end

    return orig(actionsTable, action, disabled, toolTipString, actionHash, callbackFunc,
        callbackVoid1, callbackVoid2, overrideIcon)
end)

local function HasUnitAction(actionsTable, actionHash)
    for _, category in pairs(actionsTable) do
        if type(category) == "table" then
            for _, action in ipairs(category) do
                if type(action) == "table" and action.userTag == actionHash then
                    return true
                end
            end
        end
    end
    return false
end

GetUnitActionsTable = WrapFunc(GetUnitActionsTable, function(orig, unit)
    local actionsTable = orig(unit)
    if actionsTable == nil or unit == nil or unit:GetMovesRemaining() > 0 then
        return actionsTable
    end

    local unitInfo = GameInfo.Units[unit:GetUnitType()]
    local moveOperation = GameInfo.UnitOperations[UnitOperationTypes.MOVE_TO]
    local owner = unit:GetOwner()
    local player = Players[owner]
    if unitInfo == nil or unitInfo.IgnoreMoves or moveOperation == nil
        or owner ~= Game.GetLocalPlayer() or player == nil or not player:IsTurnActive()
        or HasUnitAction(actionsTable, UnitOperationTypes.MOVE_TO) then
        return actionsTable
    end

    -- Vanilla WorldInput permits zero-movement units to submit MOVE_TO and lets the
    -- engine retain the route for a later turn. UnitPanel hides it only because its
    -- entire operation loop is gated on having movement left. Restore this one action
    -- without exposing unrelated operations, while preserving tutorial disabledness.
    AddActionToTable(
        actionsTable,
        moveOperation,
        IsDisabledByTutorial(unitInfo.UnitType, UnitOperationTypes.MOVE_TO),
        Locale.Lookup(moveOperation.Description),
        UnitOperationTypes.MOVE_TO,
        OnUnitActionClicked_MoveTo)

    return actionsTable
end)

info = CAI:GetInfo() or {}
CAI.Info = info

UnitInfoPriority = {
    "Summary",
    "Promotions",
    "Abilities",
    "Stats",
    "SpecialInfo",
    "QueuedPath",
}

UnitInfoActionMap = {}
UnitInfoFallbacks = {
    Stats         = "LOC_CAI_UNIT_NO_STATS",
    Charges       = "LOC_CAI_UNIT_NO_CHARGES",
    Promotions    = "LOC_CAI_UNIT_NO_PROMOTIONS",
    Abilities     = "LOC_CAI_UNIT_NO_ABILITIES",
    SpecialInfo   = "LOC_CAI_UNIT_NO_SPECIAL_INFO",
    QueuedPath    = "LOC_CAI_UNIT_NO_QUEUED_PATH",
    Activity      = "LOC_CAI_UNIT_NO_ACTIVITY",
    CombatPreview = "LOC_CAI_UNIT_NO_COMBAT",
}

local UnitSummaryRequestedKeys = {
    "UnitName",
    "Activity",
    "NextWaypoint",
    "Health",
    "Moves",
    "Stats",
    "AdjacentEnemies",
    "Charges",
    "UpgradeHint",
    "Promotions",
    "BuilderRecommendation",
}

local function GetFirstUnitInfoLine(value)
    if value == nil then
        return nil
    end

    local newlinePos = string.find(value, "%[NEWLINE%]", 1)
    if newlinePos ~= nil then
        local firstLine = string.sub(value, 1, newlinePos - 1)
        if firstLine ~= nil and firstLine ~= "" then
            return firstLine
        end
    end

    return value
end

local function GetSelectedUnit()
    return UI.GetHeadSelectedUnit()
end

local function RemoveSimplePromotionList()
    if SimplePromotionList and mgr then
        mgr:RemoveFromStack(UNIT_SIMPLE_PROMOTION_LIST_ID)
    end
    SimplePromotionList = nil
end

local function RemoveUnitNamePanel()
    if UnitNamePanel and mgr then
        mgr:RemoveFromStack(UNIT_NAME_PANEL_ID)
    end
    UnitNamePanel = nil
    UnitNameEdit = nil
end

local function RemoveUnitDestinationList()
    if UnitDestinationList and mgr then
        mgr:RemoveFromStack(UNIT_DESTINATION_LIST_ID)
    end
    UnitDestinationList = nil
end

local function ReadCurrentUnitData()
    local data = GetSubjectData ~= nil and GetSubjectData() or nil
    if data == nil then
        local unit = GetSelectedUnit()
        if unit ~= nil and ReadUnitData ~= nil then
            data = ReadUnitData(unit)
        end
    end
    return data
end

local GetUnitActionEntries
local GetUnitActionLabel
local GetUnitActionTooltip
local GetControlText
local GetControlTooltip
local UnitActionHotkeyIds = nil

local function ResolveUnit(unitID, playerID)
    if unitID == nil then
        return GetSelectedUnit()
    end

    local lookupPlayerID = playerID
    if lookupPlayerID == nil or lookupPlayerID == -1 then
        lookupPlayerID = Game.GetLocalPlayer()
    end

    local player = Players[lookupPlayerID]
    if player == nil then
        return nil
    end

    return player:GetUnits():FindID(unitID)
end

local function ResolveUnitData(unitID, playerID)
    local unit = ResolveUnit(unitID, playerID)
    if unit == nil then
        return nil, nil
    end

    local selectedUnit = GetSelectedUnit()
    local data = nil

    if selectedUnit ~= nil
        and selectedUnit:GetOwner() == unit:GetOwner()
        and selectedUnit:GetID() == unit:GetID()
        and GetSubjectData ~= nil then
        data = GetSubjectData()
    end

    if data == nil and ReadUnitData ~= nil then
        data = ReadUnitData(unit)
    end

    return data, unit
end

local function GetUnitInfoName(data, unit)
    if unit ~= nil then
        return FormatUnitNameWithLevy(unit, FormatOwnedUnitDisplayName(unit), true)
    end

    if data == nil then
        return nil
    end

    local unitInfo = data.UnitType ~= nil and GameInfo.Units[data.UnitType] or nil
    if unitInfo == nil or unitInfo.Name == nil then
        return nil
    end

    return FormatOwnedName(nil, Locale.Lookup(unitInfo.Name), GetUnitDataFormationSuffix(data))
end

local function GetUnitTypeDetail(data, unit)
    if data == nil then
        return nil
    end

    local unitInfo = data.UnitType ~= nil and GameInfo.Units[data.UnitType] or nil
    if unitInfo == nil or unitInfo.Name == nil then
        return nil
    end

    local unitTypeName = Locale.Lookup(unitInfo.Name)
    local unitName = unit ~= nil and Locale.Lookup(unit:GetName()) or Locale.Lookup(data.Name or unitInfo.Name)

    if unitName ~= unitTypeName then
        return Locale.Lookup("LOC_UNIT_UNIT_TYPE_NAME_SUFFIX", unitTypeName)
    end

    return nil
end

local function GetUnitInfoLifespan(data)
    if data == nil or data.Lifespan == nil or data.Lifespan < 0 then
        return nil
    end

    return Locale.Lookup("LOC_HUD_UNIT_PANEL_LIFESPAN") .. "[NEWLINE]" .. tostring(data.Lifespan)
end

local function GetUnitInfoHealth(data)
    if data == nil or data.MaxDamage == nil or data.MaxDamage <= 0 then
        return nil
    end

    return CAIText.JoinLines({
        Locale.Lookup("LOC_HUD_UNIT_PANEL_HEALTH_TOOLTIP", data.MaxDamage - data.Damage, data.MaxDamage),
        GetUnitInfoLifespan(data),
    }, "[NEWLINE]")
end

local function GetUnitInfoMovement(data)
    if data == nil then
        return nil
    end

    return {
        Locale.Lookup("LOC_CAI_UNIT_MOVES", data.MovementMoves or data.Moves or 0, data.MaxMoves),
    }
end

local function IsSelectedUnit(unit)
    local selectedUnit = GetSelectedUnit()
    return selectedUnit ~= nil
        and unit ~= nil
        and selectedUnit:GetOwner() == unit:GetOwner()
        and selectedUnit:GetID() == unit:GetID()
end

local function GetUnitInfoStats(data, unit)
    if data == nil then
        return nil
    end

    local results = {}
    if data.IsSpy then
        return results
    end

    if data.IsTradeUnit then
        CAIText.AppendIfNonEmpty(results, data.TradeRouteName)
        CAIText.AppendIfNonEmpty(results,
            Locale.Lookup("LOC_HUD_UNIT_PANEL_LAND_ROUTE_RANGE") .. "[NEWLINE]" .. tostring(data.TradeLandRange or 0))
        CAIText.AppendIfNonEmpty(results,
            Locale.Lookup("LOC_HUD_UNIT_PANEL_SEA_ROUTE_RANGE") .. "[NEWLINE]" .. tostring(data.TradeSeaRange or 0))
        return results
    end

    CAIText.AppendIfNonEmpty(results,
        (data.Combat or 0) > 0 and Locale.Lookup("LOC_HUD_UNIT_PANEL_STRENGTH") .. "[NEWLINE]" .. tostring(data.Combat) or
        nil)
    CAIText.AppendIfNonEmpty(results,
        (data.RangedCombat or 0) > 0 and
        Locale.Lookup("LOC_HUD_UNIT_PANEL_RANGED_STRENGTH") .. "[NEWLINE]" .. tostring(data.RangedCombat) or nil)
    CAIText.AppendIfNonEmpty(results,
        (data.BombardCombat or 0) > 0 and
        Locale.Lookup("LOC_HUD_UNIT_PANEL_BOMBARD_STRENGTH") .. "[NEWLINE]" .. tostring(data.BombardCombat) or nil)
    CAIText.AppendIfNonEmpty(results,
        (data.ReligiousStrength or 0) > 0 and
        Locale.Lookup("LOC_HUD_UNIT_PANEL_RELIGIOUS_STRENGTH") .. "[NEWLINE]" .. tostring(data.ReligiousStrength) or nil)
    CAIText.AppendIfNonEmpty(results,
        (data.AntiAirCombat or 0) > 0 and
        Locale.Lookup("LOC_HUD_UNIT_PANEL_ANTI_AIR_STRENGTH") .. "[NEWLINE]" .. tostring(data.AntiAirCombat) or nil)
    CAIText.AppendIfNonEmpty(results,
        (data.Range or 0) > 0 and Locale.Lookup("LOC_CAI_ICON_RANGE_ALIAS") .. "[NEWLINE]" .. tostring(data.Range) or nil)

    if CAIModSupport.IsPiratesScenarioActive()
        and unit ~= nil and g_unitPropertyKeys ~= nil and g_unitPropertyKeys.Crew ~= nil then
        local crew = unit:GetProperty(g_unitPropertyKeys.Crew)
        if crew ~= nil then
            CAIText.AppendIfNonEmpty(results,
                Locale.Lookup("LOC_HUD_UNIT_PANEL_CREW") .. "[NEWLINE]" .. tostring(crew))
        end
    end

    return results
end

function CAI_CountAdjacentEnemies(unit)
    if unit == nil then
        return 0
    end

    local localPlayerID = Game.GetLocalPlayer()
    local localPlayer = localPlayerID ~= nil and localPlayerID >= 0 and Players[localPlayerID] or nil
    if localPlayer == nil then
        return 0
    end

    local diplomacy = localPlayer:GetDiplomacy()
    local observer = Game.GetLocalObserver()
    local visibility = observer ~= PlayerTypes.OBSERVER and PlayersVisibility[observer] or nil
    local count = 0

    for direction = 0, DirectionTypes.NUM_DIRECTION_TYPES - 1 do
        local plot = Map.GetAdjacentPlot(unit:GetX(), unit:GetY(), direction)
        local plotVisible = plot ~= nil
            and (observer == PlayerTypes.OBSERVER
                or (visibility ~= nil and visibility:IsVisible(plot:GetIndex())))
        if plotVisible then
            for _, adjacentUnit in ipairs(
                Units.GetUnitsInPlotLayerID(plot:GetX(), plot:GetY(), MapLayers.ANY) or {}) do
                local ownerID = adjacentUnit:GetOwner()
                local owner = Players[ownerID]
                local unitVisible = observer == PlayerTypes.OBSERVER
                    or (visibility ~= nil and visibility:IsUnitVisible(adjacentUnit))
                local isEnemy = owner ~= nil and (owner:IsBarbarian()
                    or (diplomacy ~= nil
                        and diplomacy:HasMet(ownerID)
                        and diplomacy:IsAtWarWith(ownerID)))
                if unitVisible and isEnemy then
                    count = count + 1
                end
            end
        end
    end

    return count
end

function CAI_GetUnitInfoAdjacentEnemies(data, unit)
    if unit == nil then
        return nil
    end
    return Locale.Lookup("LOC_CAI_UNIT_ADJACENT_ENEMIES", CAI_CountAdjacentEnemies(unit))
end

-- CAI_HasQueuedMovement and CAI_GetUnitActivityStatus now live in
-- inGameHelpers_CAI (shared with the Better Report Screen Units tab). They are
-- global there; call sites below (and CAI_GetUnitActivitySortRank) are unchanged.

-- Preserve Civ V's three-band shape while making each Civ VI band agree with
-- the Activity text the player hears. Named activity states occupy the middle;
-- the same IsReadyToMove() fallback used by the display separates Ready from
-- Not Ready. This is required for traders, spies, and units which can still
-- perform a non-movement action after spending their movement.
function CAI_GetUnitActivitySortRank(unit)
    if unit == nil then
        return 9
    end

    local activityType = UnitManager.GetActivityType(unit)
    local hasExplicitAssignment = unit:IsEmbarked()
        or unit:IsAutomated()
        or activityType == ActivityTypes.ACTIVITY_HEAL
        or (activityType ~= ActivityTypes.ACTIVITY_AWAKE and unit:GetFortifyTurns() > 0)
        or activityType == ActivityTypes.ACTIVITY_SLEEP
        or activityType == ActivityTypes.ACTIVITY_HOLD
        or CAI_HasQueuedMovement(unit)
    if hasExplicitAssignment then
        return 5
    end

    return unit:IsReadyToMove() and 1 or 9
end

local function GetParkCharges(unit)
    if unit == nil then
        return nil
    end

    local unitInfo = GameInfo.Units[unit:GetUnitType()]
    if unitInfo == nil or (unitInfo.ParkCharges or 0) <= 0 then
        return nil
    end

    return unit:GetParkCharges()
end

local function GetUnitInfoCharges(data, unit)
    if data == nil then
        return nil
    end

    local results = {}
    CAIText.AppendIfNonEmpty(results,
        (data.BuildCharges or 0) > 0 and
        Locale.Lookup("LOC_HUD_UNIT_PANEL_BUILDS") .. "[NEWLINE]" .. tostring(data.BuildCharges) or nil)
    CAIText.AppendIfNonEmpty(results,
        (data.DisasterCharges or 0) > 0 and
        Locale.Lookup("LOC_HUD_UNIT_PANEL_CHARGES") .. "[NEWLINE]" .. tostring(data.DisasterCharges) or nil)
    CAIText.AppendIfNonEmpty(results,
        (data.SpreadCharges or 0) > 0 and
        Locale.Lookup("LOC_HUD_UNIT_PANEL_SPREADS") .. "[NEWLINE]" .. tostring(data.SpreadCharges) or nil)
    CAIText.AppendIfNonEmpty(results,
        (data.HealCharges or 0) > 0 and
        Locale.Lookup("LOC_HUD_UNIT_PANEL_HEALS") .. "[NEWLINE]" .. tostring(data.HealCharges) or
        nil)
    CAIText.AppendIfNonEmpty(results,
        (data.ActionCharges or 0) > 0 and
        Locale.Lookup("LOC_HUD_UNIT_PANEL_CHARGES") .. "[NEWLINE]" .. tostring(data.ActionCharges) or nil)
    CAIText.AppendIfNonEmpty(results,
        (data.GreatPersonActionCharges or 0) > 0 and
        Locale.Lookup("LOC_HUD_UNIT_PANEL_GREAT_PERSON_ACTIONS") ..
        "[NEWLINE]" .. tostring(data.GreatPersonActionCharges) or
        nil)

    local parkCharges = GetParkCharges(unit)
    CAIText.AppendIfNonEmpty(results,
        parkCharges ~= nil and parkCharges > 0 and
        Locale.Lookup("LOC_HUD_UNIT_PANEL_PARK_CHARGES") .. "[NEWLINE]" .. tostring(parkCharges) or nil)

    if CAIModSupport.IsBlackDeathScenarioActive() and unit ~= nil
        and g_PropertyKeys ~= nil and g_PropertyKeys.Charges ~= nil and g_PropertyKeys.MaxCharges ~= nil then
        local usedCharges = unit:GetProperty(g_PropertyKeys.Charges)
        local maxCharges = unit:GetProperty(g_PropertyKeys.MaxCharges)
        if usedCharges ~= nil and maxCharges ~= nil then
            CAIText.AppendIfNonEmpty(results,
                Locale.Lookup("LOC_SCENARIO_HUD_CHARGES") .. "[NEWLINE]" .. tostring(maxCharges - usedCharges))
        end
    end

    return results
end

local function GetSpyOperationDescription(data)
    if data == nil or not data.IsSpy or data.SpyOperation == nil or data.SpyOperation == -1 then
        return nil
    end

    local operationInfo = GameInfo.UnitOperations[data.SpyOperation]
    if operationInfo == nil or operationInfo.Description == nil then
        return nil
    end

    return Locale.Lookup(operationInfo.Description)
end

local function GetTradeStatusText(unit)
    if Controls == nil or Controls.TradeUnitStatusLabel == nil or Controls.TradeUnitStatusLabel.GetText == nil then
        return nil
    end

    local selectedUnit = GetSelectedUnit()
    if selectedUnit == nil or unit == nil then
        return nil
    end
    if selectedUnit:GetOwner() ~= unit:GetOwner() or selectedUnit:GetID() ~= unit:GetID() then
        return nil
    end

    local text = Controls.TradeUnitStatusLabel:GetText()
    if text == nil or text == "" then
        return nil
    end

    return text
end

local function GetTradeYieldTexts(unit)
    if not IsSelectedUnit(unit)
        or Controls == nil
        or Controls.TradeYieldGrid == nil
        or Controls.TradeYieldGrid.IsHidden == nil
        or Controls.TradeYieldGrid:IsHidden()
        or Controls.TradeResourceList == nil
        or Controls.TradeResourceList.GetChildren == nil then
        return nil
    end

    local function collectTexts(control, results)
        if control == nil or (control.IsHidden ~= nil and control:IsHidden()) then
            return
        end

        local text = GetControlText(control)
        CAIText.AppendIfNonEmpty(results, text)

        local children = control.GetChildren ~= nil and control:GetChildren() or nil
        if children ~= nil then
            for _, child in ipairs(children) do
                collectTexts(child, results)
            end
        end
    end

    local results = {}
    for _, child in ipairs(Controls.TradeResourceList:GetChildren() or {}) do
        local entryParts = {}
        collectTexts(child, entryParts)
        if #entryParts > 0 then
            CAIText.AppendIfNonEmpty(results, CAIText.JoinLines(entryParts, " "))
        end
    end

    return #results > 0 and results or nil
end

local function IsBuilderTypeUnit(data, unit)
    if unit == nil then
        return false
    end

    local unitInfo = GameInfo.Units[unit:GetUnitType()]
    if unitInfo ~= nil and (unitInfo.BuildCharges or 0) > 0 then
        return true
    end

    return data ~= nil and (data.BuildCharges or 0) > 0
end

local function GetRecommendedBuilderActionText(data, unit)
    if not IsSelectedUnit(unit)
        or not IsBuilderTypeUnit(data, unit)
        or Controls == nil
        or Controls.RecommendedActionButton == nil
        or Controls.RecommendedActionButton.IsHidden == nil
        or Controls.RecommendedActionButton:IsHidden() then
        return nil
    end

    local action = GetControlTooltip(Controls.RecommendedActionButton)
    if action == nil or action == "" then
        return nil
    end

    return action ~= "" and action or nil
end

local function GetUpgradeAction(data)
    for _, action in ipairs(GetUnitActionEntries(data)) do
        if action ~= nil and action.userTag == upgradeActionHash then
            return action
        end
    end

    return nil
end

local function GetUpgradeHintText(data)
    local upgradeAction = GetUpgradeAction(data)
    if upgradeAction == nil then
        return nil
    end

    local tooltip = GetUnitActionTooltip(upgradeAction)
    if tooltip ~= nil and tooltip ~= "" then
        return tooltip
    end

    return GetUnitActionLabel(upgradeAction)
end

local function GetUnitInfoActivity(data, unit)
    if unit == nil then
        return nil
    end
    local status = CAI_GetUnitActivityStatus(unit)
    return status ~= nil and { status } or nil
end

local function GetUnitInfoNextWaypoint(unit)
    if unit == nil or info == nil or info.GetNextUnitWaypoint == nil then
        return nil
    end

    local waypointPlotId = info:GetNextUnitWaypoint(unit:GetOwner(), unit:GetID())
    if waypointPlotId == nil or waypointPlotId == false or not Map.IsPlot(waypointPlotId) then
        return nil
    end

    local waypointPlot = Map.GetPlotByIndex(waypointPlotId)
    if waypointPlot == nil then
        return nil
    end

    local direction = CAIHexCoordUtils.directionString(
        unit:GetX(), unit:GetY(), waypointPlot:GetX(), waypointPlot:GetY())
    return Locale.Lookup("LOC_CAI_UNIT_NEXT_WAYPOINT", direction)
end

local function GetCachedQueuedPathPlotIds(entries)
    local plotIds = {}
    for _, entry in ipairs(entries or {}) do
        local plotId = entry ~= nil and entry.PlotId or nil
        if plotId ~= nil and plotId ~= false and Map.IsPlot(plotId) then
            plotIds[#plotIds + 1] = plotId
        end
    end
    return plotIds
end

local function CachedPlotIdsToPathNodes(plotIds, startIndex, endIndex)
    local nodes = {}
    if plotIds == nil then
        return nodes
    end

    startIndex = startIndex or 1
    endIndex = endIndex or #plotIds
    for i = startIndex, endIndex do
        local plot = Map.GetPlotByIndex(plotIds[i])
        if plot ~= nil then
            nodes[#nodes + 1] = { x = plot:GetX(), y = plot:GetY() }
        end
    end

    return nodes
end

local function GetUnitActionFailureReasonCount(action)
    if action == nil or action.helpString == nil or action.helpString == "" then
        return 0
    end

    local count = 0
    local startIndex = 1
    while true do
        local matchStart, matchEnd = string.find(action.helpString, "%[COLOR:Red%]", startIndex)
        if matchStart == nil then
            break
        end

        count = count + 1
        startIndex = matchEnd + 1
    end

    return count
end

local function ActionHasFailureReason(action)
    return GetUnitActionFailureReasonCount(action) > 0
end

local function ShouldHideDisabledBuildAction(action)
    return action ~= nil and action.Disabled == true and not ActionHasFailureReason(action)
end

local function FilterBuildActionsForDisplay(data)
    if data == nil or data.Actions == nil or data.Actions["BUILD"] == nil then
        return
    end

    local filteredActions = {}
    for _, action in ipairs(data.Actions["BUILD"]) do
        if not ShouldHideDisabledBuildAction(action) then
            table.insert(filteredActions, action)
        end
    end

    data.Actions["BUILD"] = filteredActions
end

local function BuildQueuedPathSegmentedText(entries, plotIds, endIndex)
    if entries == nil or plotIds == nil then
        return nil
    end

    endIndex = math.min(endIndex or #plotIds, #plotIds, #entries)
    if endIndex < 2 then
        return nil
    end

    local segments = {}
    local segmentStart = 1
    for i = 2, endIndex do
        local previousEntry = entries[i - 1]
        if previousEntry ~= nil and previousEntry.IsWaypoint then
            if segmentStart < i - 1 then
                local segmentNodes = CachedPlotIdsToPathNodes(plotIds, segmentStart, i - 1)
                local segmentText = CAIHexCoordUtils.stepListFromPath(segmentNodes)
                CAIText.AppendIfNonEmpty(segments, segmentText)
            end
            segmentStart = i - 1
        end
    end

    local finalNodes = CachedPlotIdsToPathNodes(plotIds, segmentStart, endIndex)
    local finalText = CAIHexCoordUtils.stepListFromPath(finalNodes)
    CAIText.AppendIfNonEmpty(segments, finalText)

    local text = CAIHexCoordUtils.joinStepSegments(segments)
    if text == "" then
        return nil
    end

    return text
end

local function GetCachedQueuedPathVisibleText(entries, plotIds)
    if entries == nil or plotIds == nil or #plotIds < 2 then
        return nil, false, false
    end

    local entersFog = false
    local entersUnrevealed = false
    local revealedEndIndex = #plotIds
    local visibility = PlayersVisibility[Game.GetLocalPlayer()]
    if visibility ~= nil then
        for i, plotId in ipairs(plotIds) do
            if not visibility:IsRevealed(plotId) then
                entersUnrevealed = true
                revealedEndIndex = math.max(1, i - 1)
                break
            elseif not visibility:IsVisible(plotId) then
                entersFog = true
            end
        end
    end

    local steps = nil
    if revealedEndIndex >= 2 then
        steps = BuildQueuedPathSegmentedText(entries, plotIds, revealedEndIndex)
    end

    return steps, entersFog, entersUnrevealed
end

local function FormatQueuedPathArrivalTurn(arrivalTurn)
    arrivalTurn = tonumber(arrivalTurn) or 1
    if arrivalTurn <= 1 then
        return Locale.Lookup("LOC_CAI_MOVEMENT_THIS_TURN")
    end
    return Locale.Lookup("LOC_CAI_MOVEMENT_TURNS", arrivalTurn - 1)
end

local function GetQueuedPathInfo(unit)
    if unit == nil or info == nil or info.GetQueuedPathSnapshot == nil then
        return nil
    end

    local snapshot = info:GetQueuedPathSnapshot(unit:GetOwner(), unit:GetID())
    local entries = snapshot ~= nil and snapshot.Entries or nil
    if entries == nil or #entries < 2 then
        return nil
    end

    return {
        Entries = entries,
        PlotIds = GetCachedQueuedPathPlotIds(entries),
        ArrivalTurn = snapshot.ArrivalTurn,
    }
end

local function GetUnitInfoQueuedPath(unit)
    local queuedPath = GetQueuedPathInfo(unit)
    if queuedPath == nil then
        return nil
    end

    local results = {}
    CAIText.AppendIfNonEmpty(results, Locale.Lookup("LOC_CAI_MOVEMENT_QUEUED"))
    CAIText.AppendIfNonEmpty(results, FormatQueuedPathArrivalTurn(queuedPath.ArrivalTurn))

    local steps, entersFog, entersUnrevealed = GetCachedQueuedPathVisibleText(queuedPath.Entries, queuedPath.PlotIds)
    if entersUnrevealed then
        CAIText.AppendIfNonEmpty(results, Locale.Lookup("LOC_CAI_MOVEMENT_PATH_UNEXPLORED"))
    elseif entersFog then
        CAIText.AppendIfNonEmpty(results, Locale.Lookup("LOC_CAI_MOVEMENT_PATH_FOG"))
    end

    if steps ~= nil then
        CAIText.AppendIfNonEmpty(results, Locale.Lookup("LOC_CAI_MOVEMENT_PATH_STEPS", steps))
    end

    if entersUnrevealed then
        CAIText.AppendIfNonEmpty(results, Locale.Lookup("LOC_CAI_MOVEMENT_THEN_UNEXPLORED"))
    end

    return #results > 0 and results or nil
end

local function HasPromoteActionInData(data)
    if data == nil or data.Actions == nil then
        return false
    end

    for categoryName, categoryTable in pairs(data.Actions) do
        if categoryName ~= "displayOrder" and type(categoryTable) == "table" then
            for _, action in ipairs(categoryTable) do
                if action ~= nil and action.userTag == promoteActionHash and not action.Disabled then
                    return true
                end
            end
        end
    end

    return false
end

local function GetAvailablePromotionChoices(unit)
    if unit == nil then
        return nil
    end

    local canStart, results = UnitManager.CanStartCommand(unit, UnitCommandTypes.PROMOTE, true, true)
    if not canStart or results == nil then
        return nil
    end

    local promotions = results[UnitCommandResults.PROMOTIONS]
    if promotions ~= nil and #promotions > 0 then
        return promotions
    end

    return nil
end

local function CanUnitPromoteNow(data, unit)
    if HasPromoteActionInData(data) then
        return true
    end

    return GetAvailablePromotionChoices(unit) ~= nil
end

local function GetUnitInfoPromotions(data, unit)
    if data == nil then
        return nil
    end

    local results = {
        Locale.Lookup("LOC_HUD_UNIT_PANEL_LEVEL_ABBREVIATION") .. " " .. tostring(data.UnitLevel),
    }

    if (data.MaxExperience or 0) > 0 then
        CAIText.AppendIfNonEmpty(results,
            Locale.Lookup("LOC_HUD_UNIT_PANEL_XP_TT", data.UnitExperience or 0, data.MaxExperience,
                (data.UnitLevel or 0) + 1))
    end

    if data.CurrentPromotions ~= nil and #data.CurrentPromotions > 0 then
        for _, promotion in ipairs(data.CurrentPromotions) do
            local name = Locale.Lookup(promotion.Name)
            local desc = Locale.Lookup(promotion.Desc)
            if desc ~= nil and desc ~= "" then
                CAIText.AppendIfNonEmpty(results, Locale.Lookup("LOC_CAI_UNIT_PROMOTION_NAME_DESC", name, desc))
            else
                CAIText.AppendIfNonEmpty(results, name)
            end
        end
    end

    if CanUnitPromoteNow(data, unit) then
        CAIText.AppendIfNonEmpty(results, Locale.Lookup("LOC_HUD_UNIT_CHOOSE_PROMOTION_TEXT"))
    end

    return results
end

local function GetUnitInfoAbilities(data)
    if data == nil or data.Ability == nil or #data.Ability == 0 then
        return nil
    end

    local results = {}
    for idx, ability in ipairs(data.Ability) do
        if idx > UNIT_ABILITY_INFO_LIMIT then
            break
        end

        local abilityText = GetUnitAbilityDescription(ability)
        if abilityText ~= nil and abilityText ~= "" then
            CAIText.AppendIfNonEmpty(results, abilityText)
        end
    end

    local remainingCount = #data.Ability - UNIT_ABILITY_INFO_LIMIT
    if remainingCount > 0 then
        CAIText.AppendIfNonEmpty(results, Locale.Lookup("LOC_CAI_UNIT_MORE_ABILITIES", remainingCount))
    end

    return results
end

local function GetUnitInfoSpecialState(data)
    if data == nil then
        return nil
    end

    local results = {}

    return #results > 0 and results or nil
end

local function GetUnitInfoSpecialInfo(data, unit)
    if data == nil or unit == nil then
        return nil
    end

    local results = {}

    if data.GreatPersonPassiveText ~= nil and data.GreatPersonPassiveText ~= "" then
        CAIText.AppendIfNonEmpty(results,
            Locale.Lookup("LOC_HUD_UNIT_PANEL_GREAT_PERSON_PASSIVE_ABILITY_TOOLTIP", data.GreatPersonPassiveName,
                data.GreatPersonPassiveText))
    end

    if data.IsSpy then
        local operationDesc = GetSpyOperationDescription(data)
        if operationDesc ~= nil then
            CAIText.AppendIfNonEmpty(results, Locale.Lookup("LOC_CAI_UNIT_ACTIVITY_SPY_MISSION", operationDesc))
            CAIText.AppendIfNonEmpty(results, data.SpyTargetCityName)
            CAIText.AppendIfNonEmpty(results,
                (data.SpyRemainingTurns or 0) > 0
                and Locale.Lookup("LOC_UNITPANEL_ESPIONAGE_MORE_TURNS", data.SpyRemainingTurns)
                or nil)
        else
            CAIText.AppendIfNonEmpty(results, Locale.Lookup("LOC_CAI_UNIT_ACTIVITY_SPY_IDLE"))
        end
    elseif data.IsTradeUnit then
        if data.TradeRouteName ~= nil and data.TradeRouteName ~= "" then
            CAIText.AppendIfNonEmpty(results, Locale.Lookup("LOC_CAI_UNIT_ACTIVITY_TRADE_ROUTE", data.TradeRouteName))
        else
            CAIText.AppendIfNonEmpty(results, GetTradeStatusText(unit) or Locale.Lookup("LOC_CAI_UNIT_ACTIVITY_TRADE_IDLE"))
        end

        local tradeYieldTexts = GetTradeYieldTexts(unit)
        if tradeYieldTexts ~= nil then
            for _, text in ipairs(tradeYieldTexts) do
                CAIText.AppendIfNonEmpty(results, text)
            end
        end
    end

    if data.IsRockbandUnit then
        CAIText.AppendIfNonEmpty(results,
            (data.RockBandLevel or -1) >= 0 and
            Locale.Lookup("LOC_HUD_UNIT_PANEL_ROCK_BAND_LEVEL") .. "[NEWLINE]" .. tostring(data.RockBandLevel) or nil)
        CAIText.AppendIfNonEmpty(results,
            (data.AlbumSales or 0) > 0 and
            Locale.Lookup("LOC_HUD_UNIT_PANEL_ROCK_BAND_ALBUM_SALES") .. "[NEWLINE]" .. tostring(data.AlbumSales) or nil)
    end

    local hostedAircraftData = GetHostedAircraftData(unit)
    if hostedAircraftData ~= nil then
        CAIText.AppendIfNonEmpty(results,
            Locale.Lookup("LOC_CAI_UNIT_CARRIER_AIRCRAFT_CAPACITY", hostedAircraftData.CurrentCount,
                hostedAircraftData.MaxSlots))

        local hostedAircraftNames = GetHostedAircraftUnitNames(unit)
        if hostedAircraftNames ~= nil and #hostedAircraftNames > 0 then
            CAIText.AppendIfNonEmpty(results,
                Locale.Lookup("LOC_CAI_UNIT_CARRIER_STATIONED_AIRCRAFT",
                    CAIText.JoinLines(hostedAircraftNames, "[NEWLINE]")))
        end
    end

    return #results > 0 and results or nil
end

GetControlText = function(control)
    if control ~= nil and control.GetText ~= nil then
        local text = control:GetText()
        if text ~= nil and text ~= "" then
            return text
        end
    end

    return nil
end

GetControlTooltip = function(control)
    if control ~= nil and control.GetToolTipString ~= nil then
        local tooltip = control:GetToolTipString()
        if tooltip ~= nil and tooltip ~= "" then
            return tooltip
        end
    end

    return nil
end

local function GetControlChildren(control)
    if control ~= nil and control.GetChildren ~= nil then
        return control:GetChildren() or {}
    end

    return {}
end

local function CollectControlTextsRecursive(control, results)
    if control == nil then
        return
    end

    if control.IsHidden == nil or not control:IsHidden() then
        local text = GetControlText(control)
        CAIText.AppendIfNonEmpty(results, text)

        for _, child in ipairs(GetControlChildren(control)) do
            CollectControlTextsRecursive(child, results)
        end
    end
end

local function AppendStackTexts(results, stack)
    if stack == nil or (stack.IsHidden ~= nil and stack:IsHidden()) then
        return
    end

    local stackTexts = {}
    for _, child in ipairs(GetControlChildren(stack)) do
        CollectControlTextsRecursive(child, stackTexts)
    end

    for _, text in ipairs(stackTexts) do
        CAIText.AppendIfNonEmpty(results, text)
    end
end

local function BuildLabeledText(labelTag, text)
    if text == nil or text == "" then
        return nil
    end

    return Locale.Lookup(labelTag, text)
end

local function GetSubjectCombatStatLabel()
    local combatType = GetCombatPreviewResults()[CombatResultParameters.COMBAT_TYPE]
    if combatType == CombatTypes.RANGED then
        return Locale.Lookup("LOC_HUD_UNIT_PANEL_RANGED_STRENGTH")
    elseif combatType == CombatTypes.BOMBARD then
        return Locale.Lookup("LOC_HUD_UNIT_PANEL_BOMBARD_STRENGTH")
    elseif combatType == CombatTypes.AIR then
        return Locale.Lookup("LOC_HUD_UNIT_PANEL_ANTI_AIR_STRENGTH")
    elseif combatType == CombatTypes.RELIGIOUS then
        return Locale.Lookup("LOC_HUD_UNIT_PANEL_RELIGIOUS_STRENGTH")
    end

    return Locale.Lookup("LOC_HUD_UNIT_PANEL_STRENGTH")
end

local function GetTargetCombatStatLabel()
    local combatType = GetCombatPreviewResults()[CombatResultParameters.COMBAT_TYPE]
    if combatType == CombatTypes.RELIGIOUS then
        return Locale.Lookup("LOC_HUD_UNIT_PANEL_RELIGIOUS_STRENGTH")
    end

    return Locale.Lookup("LOC_HUD_UNIT_PANEL_STRENGTH")
end

local function BuildStrengthText(control, statLabel)
    return CAIText.JoinLines({ GetControlText(control), statLabel }, " ")
end

local function GetCombatPreviewActorName(control)
    local text = GetControlText(control)
    if text == nil or text == "" then
        return nil
    end

    return text
end

local function GetCombatPreviewSummaryText()
    local attackerName = GetCombatPreviewActorName(Controls.CombatPreviewUnitName)
    local targetName = GetCombatPreviewActorName(Controls.TargetUnitName)
    local assessment = GetControlText(Controls.CombatAssessmentText)
    if attackerName == nil or targetName == nil or assessment == nil or assessment == "" then
        return nil
    end

    return Locale.Lookup("LOC_CAI_COMBAT_PREVIEW_SUMMARY", attackerName, targetName, assessment)
end

local function GetCombatPreviewTargetName()
    return GetCombatPreviewActorName(Controls.TargetUnitName)
end

local function AppendLabeledStrengthText(results, labelTag, control, statLabel)
    CAIText.AppendIfNonEmpty(results, BuildLabeledText(labelTag, BuildStrengthText(control, statLabel)))
end

local function AppendLabeledText(results, labelTag, text)
    CAIText.AppendIfNonEmpty(results, BuildLabeledText(labelTag, text))
end

local function AppendModifierTexts(results, labelTag, stack)
    local modifierTexts = {}
    AppendStackTexts(modifierTexts, stack)
    if #modifierTexts > 0 then
        AppendLabeledText(results, labelTag, CAIText.JoinLines(modifierTexts, "[NEWLINE]"))
    end
end

local function GetPreviewDamageText(damage)
    if damage <= 0 then
        return Locale.Lookup("LOC_CAI_COMBAT_PREVIEW_NO_DAMAGE")
    end

    return tostring(damage)
end

local function GetSubjectPreviewDamageText()
    local combatResults = GetCombatPreviewResults()
    return GetPreviewDamageText(combatResults[CombatResultParameters.ATTACKER][CombatResultParameters.DAMAGE_TO])
end

local function GetTargetPreviewDamageText()
    local combatResults = GetCombatPreviewResults()
    local defender = combatResults[CombatResultParameters.DEFENDER]
    local cityDamage = defender[CombatResultParameters.DAMAGE_TO] or 0
    local wallDamage = defender[CombatResultParameters.DEFENSE_DAMAGE_TO] or 0
    local maxWallHitPoints = defender[CombatResultParameters.MAX_DEFENSE_HIT_POINTS] or 0
    local finalWallDamage = defender[CombatResultParameters.FINAL_DEFENSE_DAMAGE_TO] or 0
    local destroysWalls = maxWallHitPoints > 0 and wallDamage > 0 and finalWallDamage >= maxWallHitPoints

    if not Controls.TargetCityHealthMeters:IsHidden() then
        if cityDamage > 0 and wallDamage > 0 then
            return GetPreviewDamageText(cityDamage) .. "[NEWLINE]"
                .. Locale.Lookup(destroysWalls and "LOC_CAI_COMBAT_PREVIEW_WALLS_DESTROYED_SUFFIX"
                    or "LOC_CAI_COMBAT_PREVIEW_WALL_DAMAGE_SUFFIX", GetPreviewDamageText(wallDamage))
        end

        if wallDamage > 0 then
            return Locale.Lookup(destroysWalls and "LOC_CAI_COMBAT_PREVIEW_WALLS_DESTROYED_SUFFIX"
                or "LOC_CAI_COMBAT_PREVIEW_WALL_DAMAGE_SUFFIX", GetPreviewDamageText(wallDamage))
        end

        return GetPreviewDamageText(cityDamage)
    end

    return GetPreviewDamageText(cityDamage)
end

local function GetInterceptorPreviewDamageText()
    local combatResults = GetCombatPreviewResults()
    return GetPreviewDamageText(combatResults[CombatResultParameters.INTERCEPTOR][CombatResultParameters.DAMAGE_TO])
end

local function GetLocalPlayerVisibility()
    local localPlayer = Game.GetLocalPlayer()
    if localPlayer == nil or localPlayer == -1 then
        return nil
    end

    return PlayerVisibilityManager.GetPlayerVisibility(localPlayer)
end

local function IsCombatLocationVisibleToLocalPlayer(results)
    local visibility = GetLocalPlayerVisibility()
    local location = results ~= nil and results[CombatResultParameters.LOCATION] or nil
    if visibility == nil or location == nil or location.x == nil or location.y == nil then
        return false
    end

    return visibility:IsVisible(location.x, location.y)
end

local function DoesCombatComponentBelongToLocalPlayer(componentData)
    local localPlayer = Game.GetLocalPlayer()
    if localPlayer == nil or localPlayer == -1 or componentData == nil then
        return false
    end

    local componentId = componentData[CombatResultParameters.ID]
    return componentId ~= nil and componentId.player == localPlayer
end

local function IsCombatVisibleToLocalPlayer(results, requireLocalParticipant)
    if results == nil then
        return false
    end

    if DoesCombatComponentBelongToLocalPlayer(results[CombatResultParameters.ATTACKER])
        or DoesCombatComponentBelongToLocalPlayer(results[CombatResultParameters.DEFENDER])
        or DoesCombatComponentBelongToLocalPlayer(results[CombatResultParameters.INTERCEPTOR])
        or DoesCombatComponentBelongToLocalPlayer(results[CombatResultParameters.ANTI_AIR]) then
        return true
    end

    if requireLocalParticipant then
        return false
    end

    return IsCombatLocationVisibleToLocalPlayer(results)
end

local function IsWMDCombatResult(results)
    if results == nil then
        return false
    end

    local wmdType = results[CombatResultParameters.WMD_TYPE]
    if wmdType ~= nil and wmdType ~= -1 then
        return true
    end

    local wmdStatus = results[CombatResultParameters.WMD_STATUS]
    if wmdStatus ~= nil and wmdStatus ~= WMDStatus.WMD_NONE then
        return true
    end

    return false
end

local function ResolveCombatCityName(playerID, city)
    if city == nil then
        return nil
    end

    local cityName = city:GetName()
    if cityName == nil or cityName == "" then
        return nil
    end

    return Locale.Lookup(cityName)
end

local function ResolveCombatDistrictName(playerID, district)
    if district == nil then
        return nil
    end

    local districtInfo = GameInfo.Districts[district:GetType()]
    local city = district:GetCity()
    if districtInfo ~= nil and districtInfo.CityCenter and city ~= nil then
        return ResolveCombatCityName(playerID, city)
    end

    if districtInfo ~= nil and districtInfo.Name ~= nil and districtInfo.Name ~= "" then
        return Locale.Lookup(districtInfo.Name)
    end

    if city ~= nil then
        return ResolveCombatCityName(playerID, city)
    end

    return nil
end

local function ResolveCombatPlotTargetInfo(location)
    local info = {
        Name = nil,
        HasImprovementOrDistrict = false,
        IsCityCenter = false,
    }

    if location == nil or location.x == nil or location.y == nil then
        return info
    end

    local plot = Map.GetPlot(location.x, location.y)
    if plot == nil or not plot:IsOwned() then
        return info
    end

    local improvementType = plot:GetImprovementType()
    if improvementType ~= -1 then
        local improvementInfo = GameInfo.Improvements[improvementType]
        if improvementInfo ~= nil and improvementInfo.Name ~= nil and improvementInfo.Name ~= "" then
            info.Name = Locale.Lookup(improvementInfo.Name)
            info.HasImprovementOrDistrict = true
            return info
        end
    end

    local districtType = plot:GetDistrictType()
    if districtType ~= -1 then
        local districtInfo = GameInfo.Districts[districtType]
        if districtInfo ~= nil then
            if not districtInfo.CityCenter then
                if districtInfo.Name ~= nil and districtInfo.Name ~= "" then
                    info.Name = Locale.Lookup(districtInfo.Name)
                end
            else
                local city = CityManager.GetCityAt(location.x, location.y)
                if city ~= nil then
                    info.Name = ResolveCombatCityName(city:GetOwner(), city)
                    info.IsCityCenter = true
                end
            end

            info.HasImprovementOrDistrict = true
        end
    end

    return info
end

local function ResolveCombatComponentName(componentData)
    if componentData == nil then
        return nil
    end

    local componentId = componentData[CombatResultParameters.ID]
    if componentId == nil then
        return nil
    end

    if componentId.type == ComponentType.UNIT then
        local unit = UnitManager.GetUnit(componentId.player, componentId.id)
        if unit ~= nil then
            return FormatOwnedUnitDisplayName(unit)
        end
    elseif componentId.type == ComponentType.DISTRICT then
        local player = Players[componentId.player]
        if player ~= nil then
            local district = player:GetDistricts():FindID(componentId.id)
            if district ~= nil then
                return ResolveCombatDistrictName(componentId.player, district)
            end
        end
    elseif componentId.type == ComponentType.CITY then
        local player = Players[componentId.player]
        if player ~= nil and player.GetCities ~= nil then
            local city = player:GetCities():FindID(componentId.id)
            if city ~= nil then
                return ResolveCombatCityName(componentId.player, city)
            end
        end
    end

    return nil
end

local function IsCombatCityTarget(componentData, plotTargetInfo)
    if componentData ~= nil then
        local componentId = componentData[CombatResultParameters.ID]
        if componentId ~= nil then
            if componentId.type == ComponentType.CITY then
                return true
            end

            if componentId.type == ComponentType.DISTRICT then
                local player = Players[componentId.player]
                if player ~= nil then
                    local district = player:GetDistricts():FindID(componentId.id)
                    if district ~= nil then
                        local districtInfo = GameInfo.Districts[district:GetType()]
                        if districtInfo ~= nil and districtInfo.CityCenter then
                            return true
                        end
                    end
                end
            end
        end
    end

    return plotTargetInfo ~= nil and plotTargetInfo.IsCityCenter or false
end

local function ResolveCombatSupportUnitName(componentData)
    if componentData == nil then
        return nil
    end

    local componentId = componentData[CombatResultParameters.ID]
    if componentId == nil or componentId.type ~= ComponentType.UNIT then
        return nil
    end

    local unit = UnitManager.GetUnit(componentId.player, componentId.id)
    if unit == nil then
        return nil
    end

    return FormatOwnedUnitDisplayName(unit)
end

local function AreCombatComponentIdsEqual(leftData, rightData)
    local leftId = leftData ~= nil and leftData[CombatResultParameters.ID] or nil
    local rightId = rightData ~= nil and rightData[CombatResultParameters.ID] or nil
    if leftId == nil or rightId == nil then
        return false
    end

    return leftId.player == rightId.player
        and leftId.id == rightId.id
        and leftId.type == rightId.type
end

local function GetCombatDamageValue(componentData)
    if componentData == nil then
        return 0
    end

    return componentData[CombatResultParameters.DAMAGE_TO] or 0
end

local function GetCombatFinalDamageValue(componentData)
    if componentData == nil then
        return 0
    end

    return componentData[CombatResultParameters.FINAL_DAMAGE_TO] or 0
end

local function GetCombatMaxHitPoints(componentData)
    if componentData == nil then
        return 0
    end

    return componentData[CombatResultParameters.MAX_HIT_POINTS] or 0
end

local function IsCombatComponentKilled(componentData)
    local maxHitPoints = GetCombatMaxHitPoints(componentData)
    return maxHitPoints > 0 and GetCombatFinalDamageValue(componentData) >= maxHitPoints
end

-- A city at zero health still stands until a unit walks in. Ranged attackers never
-- do, and barbarians cannot take a capital although the game reports that they advance.
local function DidCombatTakeCity(results)
    if results[CombatResultParameters.ATTACKER_ADVANCES] ~= true
        or not IsCombatComponentKilled(results[CombatResultParameters.DEFENDER]) then
        return false
    end

    local attackerData = results[CombatResultParameters.ATTACKER]
    local attackerId = attackerData ~= nil and attackerData[CombatResultParameters.ID] or nil
    local attacker = attackerId ~= nil and Players[attackerId.player] or nil
    if attacker == nil or not attacker:IsBarbarian() then
        return true
    end

    local location = results[CombatResultParameters.LOCATION]
    local city = location ~= nil and CityManager.GetCityAt(location.x, location.y) or nil
    return city == nil or not (city:IsCapital() or city:IsOriginalCapital())
end

local function GetCombatWallDamageValue(componentData)
    if componentData == nil then
        return 0
    end

    return componentData[CombatResultParameters.DEFENSE_DAMAGE_TO] or 0
end

local function ShouldSpeakCombatWallDamage(componentData)
    if componentData == nil then
        return false
    end

    local maxWallHitPoints = componentData[CombatResultParameters.MAX_DEFENSE_HIT_POINTS] or 0
    if maxWallHitPoints <= 0 then
        return false
    end

    local finalWallDamage = componentData[CombatResultParameters.FINAL_DEFENSE_DAMAGE_TO] or 0
    local wallDamage = componentData[CombatResultParameters.DEFENSE_DAMAGE_TO] or 0
    local priorWallDamage = finalWallDamage - wallDamage
    return priorWallDamage < maxWallHitPoints
end

local function DidCombatWallsGetDestroyed(componentData)
    if componentData == nil then
        return false
    end

    local maxWallHitPoints = componentData[CombatResultParameters.MAX_DEFENSE_HIT_POINTS] or 0
    if maxWallHitPoints <= 0 then
        return false
    end

    if not ShouldSpeakCombatWallDamage(componentData) then
        return false
    end

    local finalWallDamage = componentData[CombatResultParameters.FINAL_DEFENSE_DAMAGE_TO] or 0
    return finalWallDamage >= maxWallHitPoints
end

local function BuildCombatDamageClause(name, damage)
    if name == nil or name == "" then
        return nil
    end

    if damage > 0 then
        return Locale.Lookup("LOC_CAI_COMBAT_RESULT_TOOK_DAMAGE", name, damage)
    end

    return Locale.Lookup("LOC_CAI_COMBAT_RESULT_UNHARMED", name)
end

local function BuildCombatWallDamageClause(name, damage)
    if name == nil or name == "" or damage <= 0 then
        return nil
    end

    return Locale.Lookup("LOC_CAI_COMBAT_RESULT_WALLS_TOOK_DAMAGE", name, damage)
end

local function BuildCombatSupportClause(name, damage, withDamageTag, withoutDamageTag)
    if name == nil or name == "" then
        return nil
    end

    if damage ~= nil and damage > 0 then
        return Locale.Lookup(withDamageTag, name, damage)
    end

    return Locale.Lookup(withoutDamageTag, name)
end

local function BuildCombatOutcomeClause(name, locTag)
    if name == nil or name == "" then
        return nil
    end

    return Locale.Lookup(locTag, name)
end

local function BuildCombatResultIntroClause(attackerName, defenderName)
    if attackerName == nil or attackerName == "" or defenderName == nil or defenderName == "" then
        return nil
    end

    local text = Locale.Lookup("LOC_CAI_COMBAT_PREVIEW_SUMMARY", attackerName, defenderName, "")
    if text == nil or text == "" then
        return nil
    end

    text = string.gsub(text, ":[ \t\r\n]*%.$", ".")
    text = string.gsub(text, "[ \t\r\n]+", " ") -- ASCII only; %s corrupts UTF-8 (0xA0)
    text = string.gsub(text, "^[ \t\r\n]*(.-)[ \t\r\n]*$", "%1")
    return text
end

local function BuildCombatResultText(results)
    if results == nil or IsWMDCombatResult(results)
        or not IsCombatVisibleToLocalPlayer(results, not CAISettings.GetBool("AnnounceUnownedCombatResults")) then
        return nil
    end

    local location = results[CombatResultParameters.LOCATION]
    local attackerData = results[CombatResultParameters.ATTACKER]
    local defenderData = results[CombatResultParameters.DEFENDER]
    local interceptorData = results[CombatResultParameters.INTERCEPTOR]
    local antiAirData = results[CombatResultParameters.ANTI_AIR]

    local attackerName = ResolveCombatComponentName(attackerData)
    local defenderName = ResolveCombatComponentName(defenderData)
    local plotTargetInfo = nil
    if defenderName == nil then
        plotTargetInfo = ResolveCombatPlotTargetInfo(location)
        defenderName = plotTargetInfo.Name
    end
    local isCityTarget = IsCombatCityTarget(defenderData, plotTargetInfo)

    local parts = {}
    CAIText.AppendIfNonEmpty(parts, BuildCombatResultIntroClause(attackerName, defenderName))
    CAIText.AppendIfNonEmpty(parts, BuildCombatDamageClause(attackerName, GetCombatDamageValue(attackerData)))

    local defenderDamage = GetCombatDamageValue(defenderData)
    local defenderWallDamage = GetCombatWallDamageValue(defenderData)
    local defenderMaxWallHitPoints = defenderData ~= nil and defenderData[CombatResultParameters.MAX_DEFENSE_HIT_POINTS] or
        0
    local defenderFinalWallDamage = defenderData ~= nil and defenderData[CombatResultParameters.FINAL_DEFENSE_DAMAGE_TO] or
        0
    if defenderWallDamage > 0 and ShouldSpeakCombatWallDamage(defenderData) then
        CAIText.AppendIfNonEmpty(parts, BuildCombatWallDamageClause(defenderName, defenderWallDamage))
    end
    if defenderDamage > 0 then
        CAIText.AppendIfNonEmpty(parts, BuildCombatDamageClause(defenderName, defenderDamage))
    elseif defenderName ~= nil and defenderName ~= "" then
        CAIText.AppendIfNonEmpty(parts, BuildCombatDamageClause(defenderName, 0))
    end

    if interceptorData ~= nil and not AreCombatComponentIdsEqual(interceptorData, defenderData) then
        local interceptorName = ResolveCombatSupportUnitName(interceptorData)
        if interceptorName ~= nil and interceptorName ~= "" then
            CAIText.AppendIfNonEmpty(parts,
                BuildCombatSupportClause(interceptorName, GetCombatDamageValue(interceptorData),
                    "LOC_CAI_COMBAT_RESULT_INTERCEPTED_BY_DAMAGE", "LOC_CAI_COMBAT_RESULT_INTERCEPTED_BY"))
        end
    end

    if antiAirData ~= nil and not AreCombatComponentIdsEqual(antiAirData, defenderData) then
        local antiAirName = ResolveCombatSupportUnitName(antiAirData)
        if antiAirName ~= nil and antiAirName ~= "" then
            CAIText.AppendIfNonEmpty(parts,
                BuildCombatSupportClause(antiAirName, GetCombatDamageValue(antiAirData),
                    "LOC_CAI_COMBAT_RESULT_ANTI_AIR_FROM_DAMAGE", "LOC_CAI_COMBAT_RESULT_ANTI_AIR_FROM"))
        end
    end

    if DidCombatWallsGetDestroyed(defenderData) then
        CAIText.AppendIfNonEmpty(parts, BuildCombatOutcomeClause(defenderName, "LOC_CAI_COMBAT_RESULT_WALLS_DESTROYED"))
    end

    if IsCombatComponentKilled(attackerData) then
        CAIText.AppendIfNonEmpty(parts, BuildCombatOutcomeClause(attackerName, "LOC_CAI_COMBAT_RESULT_KILLED"))
    end

    if results[CombatResultParameters.DEFENDER_CAPTURED] or (isCityTarget and DidCombatTakeCity(results)) then
        CAIText.AppendIfNonEmpty(parts, BuildCombatOutcomeClause(defenderName, "LOC_CAI_COMBAT_RESULT_CAPTURED"))
    elseif not isCityTarget and IsCombatComponentKilled(defenderData) then
        CAIText.AppendIfNonEmpty(parts, BuildCombatOutcomeClause(defenderName, "LOC_CAI_COMBAT_RESULT_KILLED"))
    end

    local hasImprovementOrDistrict = plotTargetInfo ~= nil and plotTargetInfo.HasImprovementOrDistrict or false
    if hasImprovementOrDistrict then
        if results[CombatResultParameters.LOCATION_PILLAGED] then
            CAIText.AppendIfNonEmpty(parts, Locale.Lookup("LOC_CAI_COMBAT_RESULT_PILLAGED"))
        else
            CAIText.AppendIfNonEmpty(parts, Locale.Lookup("LOC_CAI_COMBAT_RESULT_PILLAGE_FAILED"))
        end
    elseif results[CombatResultParameters.LOCATION_PILLAGED] then
        CAIText.AppendIfNonEmpty(parts, Locale.Lookup("LOC_CAI_COMBAT_RESULT_PILLAGED"))
    end

    if #parts == 0 then
        return nil
    end

    return CAIText.JoinLines(parts, "[NEWLINE]")
end

local function GetUnitInfoCombatPreview()
    if Controls == nil or Controls.EnemyUnitPanel == nil or Controls.EnemyUnitPanel:IsHidden() then
        return nil
    end

    local results = {}
    local targetName = GetCombatPreviewTargetName()

    CAIText.AppendIfNonEmpty(results, GetCombatPreviewSummaryText())

    if not Controls.InterceptorGrid:IsHidden() then
        CAIText.AppendIfNonEmpty(results,
            Locale.Lookup("LOC_CAI_COMBAT_PREVIEW_INTERCEPTED_BY", GetControlText(Controls.InterceptorName)))
    end

    if not Controls.AAGrid:IsHidden() then
        CAIText.AppendIfNonEmpty(results, Locale.Lookup("LOC_CAI_COMBAT_PREVIEW_ANTI_AIR_FROM", GetControlText(Controls.AAName)))
    end

    AppendLabeledText(results, "LOC_CAI_COMBAT_PREVIEW_MY_DAMAGE", GetSubjectPreviewDamageText())
    if targetName ~= nil then
        CAIText.AppendIfNonEmpty(results, Locale.Lookup("LOC_CAI_COMBAT_PREVIEW_THEIR_DAMAGE_TARGET", targetName,
            GetTargetPreviewDamageText()))
    else
        AppendLabeledText(results, "LOC_CAI_COMBAT_PREVIEW_THEIR_DAMAGE", GetTargetPreviewDamageText())
    end

    if not Controls.InterceptorGrid:IsHidden() then
        AppendLabeledText(results, "LOC_CAI_COMBAT_PREVIEW_INTERCEPTOR_DAMAGE", GetInterceptorPreviewDamageText())
    end

    AppendLabeledStrengthText(results, "LOC_CAI_COMBAT_PREVIEW_MY_STRENGTH",
        Controls.CombatPreview_CombatStatStrength, GetSubjectCombatStatLabel())
    if not Controls.CombatPreview_CombatStatFoeStrength:IsHidden() then
        AppendLabeledStrengthText(results, "LOC_CAI_COMBAT_PREVIEW_THEIR_STRENGTH",
            Controls.CombatPreview_CombatStatFoeStrength, GetTargetCombatStatLabel())
    end

    if not Controls.InterceptorGrid:IsHidden() then
        AppendLabeledStrengthText(results, "LOC_CAI_COMBAT_PREVIEW_INTERCEPTOR_STRENGTH",
            Controls.InterceptorStrength, Locale.Lookup("LOC_HUD_UNIT_PANEL_ANTI_AIR_STRENGTH"))
    end

    if not Controls.AAGrid:IsHidden() then
        AppendLabeledStrengthText(results, "LOC_CAI_COMBAT_PREVIEW_ANTI_AIR_STRENGTH",
            Controls.AAStrength, Locale.Lookup("LOC_HUD_UNIT_PANEL_ANTI_AIR_STRENGTH"))
    end

    AppendModifierTexts(results, "LOC_CAI_COMBAT_PREVIEW_MY_MODIFIERS", Controls.SubjectModifierStack)
    AppendModifierTexts(results, "LOC_CAI_COMBAT_PREVIEW_THEIR_MODIFIERS", Controls.TargetModifierStack)
    AppendModifierTexts(results, "LOC_CAI_COMBAT_PREVIEW_INTERCEPTOR_MODIFIERS", Controls.InterceptorModifierStack)
    AppendModifierTexts(results, "LOC_CAI_COMBAT_PREVIEW_ANTI_AIR_MODIFIERS", Controls.AntiAirModifierStack)

    return #results > 0 and CAIText.JoinLines(results, "[NEWLINE]") or nil
end

UnitInfo = {
    Summary = function(data, unit)
        return info:RequestUnitInfo(unit:GetID(), UnitSummaryRequestedKeys, unit:GetOwner())
    end,

    UnitName = function(data, unit)
        return GetUnitInfoName(data, unit)
    end,

    Identity = function(data, unit)
        return CAIText.JoinLines({
            GetUnitInfoName(data, unit),
            GetUnitTypeDetail(data, unit),
        }, "[NEWLINE]")
    end,

    Health = function(data, unit)
        return GetUnitInfoHealth(data)
    end,

    Movement = function(data, unit)
        return GetUnitInfoMovement(data)
    end,

    Moves = function(data, unit)
        return GetUnitInfoMovement(data)
    end,

    Activity = function(data, unit)
        return GetUnitInfoActivity(data, unit)
    end,

    NextWaypoint = function(data, unit)
        return GetUnitInfoNextWaypoint(unit)
    end,

    Stats = function(data, unit)
        return GetUnitInfoStats(data, unit)
    end,

    AdjacentEnemies = function(data, unit)
        return CAI_GetUnitInfoAdjacentEnemies(data, unit)
    end,

    Charges = function(data, unit)
        return GetUnitInfoCharges(data, unit)
    end,

    Promotions = function(data, unit)
        return GetUnitInfoPromotions(data, unit)
    end,

    Abilities = function(data, unit)
        return GetUnitInfoAbilities(data)
    end,

    SpecialInfo = function(data, unit)
        return GetUnitInfoSpecialInfo(data, unit)
    end,

    SpecialState = function(data, unit)
        return GetUnitInfoSpecialState(data)
    end,

    CombatPreview = function(data, unit)
        return GetUnitInfoCombatPreview()
    end,

    QueuedPath = function(data, unit)
        local results = {}
        CAIText.AppendIfNonEmpty(results, GetUnitInfoNextWaypoint(unit))
        local queuedPathInfo = GetUnitInfoQueuedPath(unit)
        if type(queuedPathInfo) == "table" then
            for _, value in ipairs(queuedPathInfo) do
                CAIText.AppendIfNonEmpty(results, value)
            end
        else
            CAIText.AppendIfNonEmpty(results, queuedPathInfo)
        end
        return #results > 0 and results or nil
    end,

    BuilderRecommendation = function(data, unit)
        return GetRecommendedBuilderActionText(data, unit)
    end,

    UpgradeHint = function(data, unit)
        return GetUpgradeHintText(data)
    end,
}

info.UnitInfo = UnitInfo
info.UnitInfoPriority = UnitInfoPriority

GetUnitActionLabel = function(action)
    if action == nil then
        return nil
    end

    if action.userTag == promoteActionHash then
        return Locale.Lookup("LOC_HUD_UNIT_CHOOSE_PROMOTION_TEXT")
    end

    local label = GetFirstUnitInfoLine(action.helpString)
    if label ~= nil and label ~= "" and not string.match(label, "^%[ICON_[^%]]+%]$") then
        return label
    end

    if action.userTag == upgradeActionHash then
        return Locale.Lookup("LOC_UNITCOMMAND_UPGRADE_DESCRIPTION")
    end

    return Locale.Lookup("LOC_OPTIONS_HOTKEY_CATEGORY_UNIT")
end

local function GetMissingUnitActionChargeCost(action)
    local unit = GetSelectedUnit()
    if unit == nil then
        return nil
    end

    local unitInfo = GameInfo.Units[unit:GetUnitType()]
    local actionHash = action.userTag
    if actionHash == UnitOperationTypes.DESIGNATE_PARK then
        return unitInfo.ParkCharges > 0 and 1 or nil
    end

    if unitInfo.BuildCharges <= 0 then
        return nil
    end

    if IsBuildingImprovement(actionHash) then
        local improvement = GameInfo.Improvements[action.CallbackVoid1]
        for row in GameInfo.Improvement_ValidBuildUnits() do
            if row.ImprovementType == improvement.ImprovementType and row.UnitType == unitInfo.UnitType then
                return (row.ConsumesCharge == true or row.ConsumesCharge == 1) and 1 or nil
            end
        end
        -- A custom action may allow a build without a matching database rule.
        LogWarn("CAI UnitPanel charge cost has no build rule for " .. unitInfo.UnitType .. ": " .. improvement.ImprovementType)
        return nil
    end

    if actionHash == UnitOperationTypes.HARVEST_RESOURCE
        or actionHash == UnitOperationTypes.REMOVE_FEATURE
        or actionHash == UnitOperationTypes.PLANT_FOREST then
        return 1
    end
    return nil
end

GetUnitActionTooltip = function(action)
    if action == nil then
        return ""
    end

    local tooltip = action.helpString or ""
    local label = GetUnitActionLabel(action) or ""
    if tooltip == label then
        tooltip = ""
    else
        tooltip = tooltip:gsub(label, "")
    end

    local chargeCost = GetMissingUnitActionChargeCost(action)
    if chargeCost ~= nil then
        local costText = Locale.Lookup("LOC_CAI_UNIT_ACTION_CHARGE_COST", chargeCost)
        tooltip = tooltip == "" and costText or costText .. "[NEWLINE]" .. tooltip
    end

    if action.IsActive ~= nil then
        local state = action.IsActive(action.OwnerID, action.UnitID)
            and Locale.Lookup("LOC_CAI_UNIT_ACTION_ACTIVE")
            or Locale.Lookup("LOC_CAI_UNIT_ACTION_INACTIVE")
        if tooltip == "" then return state end
        return tooltip .. "[NEWLINE]" .. state
    end
    return tooltip
end

local function BuildUnitActionHotkeyIds()
    local hotkeyIds = {}

    for row in GameInfo.UnitOperations() do
        if row.Hash ~= nil and row.HotkeyId ~= nil and row.HotkeyId ~= "" then
            hotkeyIds[row.Hash] = row.HotkeyId
        end
    end

    for row in GameInfo.UnitCommands() do
        if row.Hash ~= nil and row.HotkeyId ~= nil and row.HotkeyId ~= "" then
            hotkeyIds[row.Hash] = row.HotkeyId
        end
    end

    hotkeyIds[deleteActionHash] = "CAIDeleteUnit"
    return hotkeyIds
end

local function GetUnitActionInputActionId(action)
    if action == nil or action.userTag == nil then
        return nil
    end

    if UnitActionHotkeyIds == nil then
        UnitActionHotkeyIds = BuildUnitActionHotkeyIds()
    end

    local hotkeyId = UnitActionHotkeyIds[action.userTag]
    if hotkeyId == nil or hotkeyId == "" then
        return nil
    end

    return SafeActionId(hotkeyId)
end

local function GetInputActionBindingText(actionId)
    if actionId == nil then
        return nil
    end

    local bindings = {}
    local g1 = GetGestureDisplayText(actionId, 0)
    local g2 = GetGestureDisplayText(actionId, 1)
    CAIText.AppendIfNonEmpty(bindings, g1)
    CAIText.AppendIfNonEmpty(bindings, g2)

    if #bindings == 0 then
        return nil
    end

    return table.concat(bindings, "[NEWLINE]")
end

local function GetUnitActionLabelWithBinding(action)
    local label = GetUnitActionLabel(action) or ""
    local binding = GetInputActionBindingText(GetUnitActionInputActionId(action))
    if binding == nil then
        return label
    end

    return label .. ": " .. binding
end

GetUnitActionEntries = function(data)
    if data == nil or data.Actions == nil then
        return {}
    end

    local results = {}
    local actionOrder = {}

    if data.Actions.displayOrder ~= nil then
        for _, categoryName in ipairs(data.Actions.displayOrder.primaryArea or {}) do
            table.insert(actionOrder, categoryName)
        end
        for _, categoryName in ipairs(data.Actions.displayOrder.secondaryArea or {}) do
            table.insert(actionOrder, categoryName)
        end
    end

    local seenCategories = {}
    for _, categoryName in ipairs(actionOrder) do
        if not seenCategories[categoryName] then
            seenCategories[categoryName] = true
            local categoryTable = data.Actions[categoryName]
            if categoryTable ~= nil then
                for _, action in ipairs(categoryTable) do
                    table.insert(results, action)
                end
            end
        end
    end

    return results
end

local function AddSyntheticPromoteActionIfNeeded(actions, data)
    if HasPromoteActionInData(data) then
        return
    end

    local promotions = GetAvailablePromotionChoices(GetSelectedUnit())
    if promotions == nil then
        return
    end

    actions[#actions + 1] = {
        Disabled = false,
        helpString = Locale.Lookup("LOC_UNITCOMMAND_PROMOTE_DESCRIPTION"),
        userTag = promoteActionHash,
        CallbackFunc = function()
            ShowPromotionsList(promotions)
        end,
    }
end

local function GetBuildUnitActionEntries(data)
    if data == nil or data.Actions == nil or data.Actions["BUILD"] == nil then
        return {}
    end

    return data.Actions["BUILD"]
end

local function RunUnitListAction(callback, ...)
    local list = UnitActionList
    if not list or list.ActionPending then return end
    list.ActionPending = true
    callback(...)
    if UnitActionList ~= list then return end
    if mgr:GetTop() ~= list then
        CloseUnitActionList()
    else
        -- The native callback can return before WorldInput receives the mode change.
        LuaEvents.CAISelectionActionDispatched(list:GetId())
    end
end

local function CreateUnitActionMenuItem(currentAction)
    local function IsAlreadyInMovementMode()
        return currentAction.userTag == UnitOperationTypes.MOVE_TO
            and UI.GetInterfaceMode() == InterfaceModeTypes.MOVE_TO
    end

    local w = mgr:CreateWidget(mgr:GenerateWidgetId("CAIUnitPanelMenuItem"), "MenuItem", {
        GetLabel = function()
            return GetUnitActionLabelWithBinding(currentAction)
        end,
        GetTooltip = function()
            if IsAlreadyInMovementMode() then
                return Locale.Lookup("LOC_CAI_UNIT_ALREADY_IN_MOVEMENT_MODE")
            end
            return GetUnitActionTooltip(currentAction)
        end,
        DisabledPredicate = function()
            return currentAction.Disabled == true or IsAlreadyInMovementMode()
        end,
    })
    w:SetFocusSound("Main_Menu_Mouse_Over")
    w:On("activate", function()
        if currentAction.Disabled then
            local tooltip = GetUnitActionTooltip(currentAction)
            if tooltip ~= "" then
                Speak(tooltip)
            end
            return
        end

        UI.PlaySound("Play_UI_Click")
        if currentAction.Sound ~= nil and currentAction.Sound ~= "" then
            UI.PlaySound(currentAction.Sound)
        end
        RunUnitListAction(currentAction.CallbackFunc, currentAction.CallbackVoid1, currentAction.CallbackVoid2)
    end)
    return w
end

local function CreateBuildImprovementsSubMenu(data)
    local buildActions = GetBuildUnitActionEntries(data)
    if buildActions == nil or #buildActions == 0 then
        return nil
    end

    local submenu = mgr:CreateWidget(UNIT_BUILD_IMPROVEMENTS_SUBMENU_ID, "SubMenu", {
        GetLabel = function()
            return Locale.Lookup("LOC_CAI_UNIT_BUILD_IMPROVEMENTS_SUBMENU")
        end,
        GetTooltip = function()
            return Locale.Lookup("LOC_CAI_UNIT_BUILD_IMPROVEMENTS_SUBMENU_TOOLTIP")
        end,
    })
    submenu:SetFocusSound("Main_Menu_Mouse_Over")
    for _, action in ipairs(buildActions) do
        submenu:AddChild(CreateUnitActionMenuItem(action))
    end

    return submenu
end

local function ShouldOpenSimplePromotionList()
    if mgr == nil or ContextPtr:IsHidden() then
        return false
    end

    if Controls.PromotionPanel == nil
        or Controls.PromotionPanel.IsHidden == nil
        or Controls.PromotionPanel:IsHidden() then
        return false
    end

    local unit = GetSelectedUnit()
    if unit == nil then
        return false
    end

    local unitInfo = GameInfo.Units[unit:GetUnitType()]
    return unitInfo ~= nil and (unitInfo.NumRandomChoices or 0) > 0
end

local function FindChildById(control, id)
    if control == nil then
        return nil
    end

    if control.GetID ~= nil and control:GetID() == id then
        return control
    end

    for _, child in ipairs(GetControlChildren(control)) do
        local result = FindChildById(child, id)
        if result ~= nil then
            return result
        end
    end

    return nil
end

local function GetSimplePromotionChoiceLabel(row)
    local tier = GetControlText(row.Tier)
    local name = GetControlText(row.Name)

    return CAIText.JoinLines({ tier, name }, "[NEWLINE]")
end

local function GetSimplePromotionChoiceTooltip(row)
    return GetControlText(row.Description) or GetControlTooltip(row.Slot) or ""
end

local function CreateSimplePromotionChoice(row)
    if row == nil or row.Slot == nil then
        return nil
    end

    local capturedRow = row
    local item = mgr:CreateWidget(mgr:GenerateWidgetId("CAIUnitSimplePromotionChoice"), "MenuItem", {
        GetLabel = function()
            return GetSimplePromotionChoiceLabel(capturedRow)
        end,
        GetTooltip = function()
            return GetSimplePromotionChoiceTooltip(capturedRow)
        end,
        FocusKey = "simple-promotion:" .. tostring(capturedRow.Index),
    })
    item:SetFocusSound("Main_Menu_Mouse_Over")
    item:On("activate", function()
        RemoveSimplePromotionList()
        capturedRow.Slot:DoLeftClick()
    end)
    return item
end

local function GetVanillaSimplePromotionRows()
    local rows = {}
    if Controls.PromotionList == nil then
        return rows
    end

    for index, root in ipairs(GetControlChildren(Controls.PromotionList)) do
        if root.IsHidden == nil or not root:IsHidden() then
            local slot = FindChildById(root, "PromotionSlot")
            if slot ~= nil then
                rows[#rows + 1] = {
                    Index = index,
                    Root = root,
                    Slot = slot,
                    Tier = FindChildById(root, "PromotionTier"),
                    Name = FindChildById(root, "PromotionName"),
                    Description = FindChildById(root, "PromotionDescription"),
                }
            end
        end
    end

    return rows
end

local function OpenSimplePromotionList()
    if not ShouldOpenSimplePromotionList() then
        RemoveSimplePromotionList()
        return
    end

    local rows = GetVanillaSimplePromotionRows()
    if #rows == 0 then
        RemoveSimplePromotionList()
        return
    end

    RemoveSimplePromotionList()

    local list = mgr:CreateWidget(UNIT_SIMPLE_PROMOTION_LIST_ID, "List", {
        GetLabel = function()
            return Locale.Lookup("LOC_HUD_UNIT_CHOOSE_PROMOTION_TEXT")
        end,
    })
    list:AddInputBinding({
        Key = Keys.VK_ESCAPE,
        Description = "LOC_CAI_KB_CLOSE",
        Action = function()
            RemoveSimplePromotionList()
            HidePromotionPanel()
            return true
        end,
    })

    for _, row in ipairs(rows) do
        local item = CreateSimplePromotionChoice(row)
        if item ~= nil then
            list:AddChild(item)
        end
    end

    if list.Children ~= nil and #list.Children > 0 then
        SimplePromotionList = list
        mgr:Push(SimplePromotionList, PopupPriority.Low)
    end
end

local function ShouldOpenUnitNamePanel()
    if mgr == nil or ContextPtr:IsHidden() then
        return false
    end

    if Controls.VeteranNamePanel == nil
        or Controls.VeteranNamePanel.IsHidden == nil
        or Controls.VeteranNamePanel:IsHidden() then
        return false
    end

    return GetSelectedUnit() ~= nil
end

local function GetVeteranNameFieldText()
    if Controls.VeteranNameField ~= nil and Controls.VeteranNameField.GetText ~= nil then
        return Controls.VeteranNameField:GetText() or ""
    end

    return ""
end

local function SyncUnitNameEditFromVanilla(silent)
    if UnitNameEdit ~= nil then
        UnitNameEdit:SetText(GetVeteranNameFieldText(), silent == true)
    end
end

local function CommitUnitNameToVanilla(text)
    if Controls.VeteranNameField == nil then
        return
    end

    Controls.VeteranNameField:SetText(text or "")
    if OnEditCustomVeteranName ~= nil then
        OnEditCustomVeteranName()
    end
end

local function CommitUnitNameEdit()
    if UnitNameEdit ~= nil then
        UnitNameEdit:Commit()
    end
end

local function ClickConfirmVeteranName()
    if Controls.ConfirmVeteranName ~= nil then
        Controls.ConfirmVeteranName:DoLeftClick()
    end
end

local function CreateUnitNameButton(id, vanillaControl, activate)
    if vanillaControl == nil then
        return nil
    end

    local control = vanillaControl
    local button = mgr:CreateWidget(id, "Button", {
        GetLabel = function()
            return GetControlText(control) or ""
        end,
        GetTooltip = function()
            return GetControlTooltip(control) or ""
        end,
        HiddenPredicate = function()
            return Controls.VeteranNamePanel == nil
                or Controls.VeteranNamePanel:IsHidden()
                or (control.IsHidden ~= nil and control:IsHidden())
        end,
        DisabledPredicate = function()
            return control.IsDisabled ~= nil and control:IsDisabled()
        end,
    })
    button:SetFocusSound("Main_Menu_Mouse_Over")
    button:On("activate", function()
        if control.IsDisabled ~= nil and control:IsDisabled() then
            return
        end

        activate(control)
    end)
    return button
end

local function OpenUnitNamePanel()
    if not ShouldOpenUnitNamePanel() then
        RemoveUnitNamePanel()
        return
    end

    RemoveUnitNamePanel()

    local panel = mgr:CreateWidget(UNIT_NAME_PANEL_ID, "Panel", {
        GetLabel = function()
            return Locale.Lookup("LOC_UNITNAME_CHOOSE_NAME")
        end,
    })
    panel:AddInputBinding({
        Key = Keys.VK_ESCAPE,
        Description = "LOC_CAI_KB_CLOSE",
        Action = function()
            Controls.VeteranNamingCancelButton:DoLeftClick()
            return true
        end,
    })
    panel:AddInputBinding({
        Key = Keys.VK_RETURN,
        Description = "LOC_CAI_KB_CONFIRM_UNIT_NAME",
        Action = function()
            ClickConfirmVeteranName()
            return true
        end,
    })

    local edit = mgr:CreateWidget(UNIT_NAME_EDIT_ID, "EditBox", {
        GetLabel = function()
            return Locale.Lookup("LOC_UNITNAME_CHOOSE_NAME")
        end,
        HiddenPredicate = function()
            return Controls.VeteranNamePanel == nil
                or Controls.VeteranNamePanel:IsHidden()
                or Controls.VeteranNameField == nil
                or (Controls.VeteranNameField.IsHidden ~= nil and Controls.VeteranNameField:IsHidden())
        end,
    })
    edit:SetAlwaysEdit(true)
    edit:SetHighlightOnEdit(true)
    edit:SetMaxCharacters(48)
    edit:SetText(GetVeteranNameFieldText(), true)
    edit:SetValueSetter(function(_, text)
        CommitUnitNameToVanilla(text)
    end)
    panel:AddChild(edit)

    local randomizeButton = CreateUnitNameButton(
        mgr:GenerateWidgetId("CAIUnitNameRandomize"),
        Controls.RandomNameButton,
        function(control)
            control:DoLeftClick()
            SyncUnitNameEditFromVanilla(true)
            if UnitNameEdit ~= nil then
                UnitNameEdit:Announce({ "value" })
            end
        end
    )
    if randomizeButton ~= nil then
        panel:AddChild(randomizeButton)
    end

    local confirmButton = CreateUnitNameButton(
        mgr:GenerateWidgetId("CAIUnitNameConfirm"),
        Controls.ConfirmVeteranName,
        function(control)
            control:DoLeftClick()
        end
    )
    if confirmButton ~= nil then
        panel:AddChild(confirmButton)
    end

    UnitNamePanel = panel
    UnitNameEdit = edit
    mgr:Push(UnitNamePanel, { priority = PopupPriority.Low, focus = UnitNameEdit })
end

local g_unitActionSuspendToken = nil

function CloseUnitActionList()
    if UnitActionList ~= nil then
        mgr:UnregisterSuspendCloser(g_unitActionSuspendToken)
        g_unitActionSuspendToken = nil
        mgr:RemoveFromStack(UNIT_ACTION_LIST_ID)
        UnitActionList = nil
    end
end

local function BuildUnitActionList(data)
    local selectedUnit = GetSelectedUnit()
    local unitName = GetUnitInfoName(data, selectedUnit) or Locale.Lookup("LOC_OPTIONS_HOTKEY_CATEGORY_UNIT")
    local list = mgr:CreateWidget(UNIT_ACTION_LIST_ID, "List", {
        GetLabel = function()
            return Locale.Lookup("LOC_CAI_SELECTION_ACTIONS_FOR", unitName)
        end,
    })
    list:On("action_complete", function()
        if UnitActionList == list then CloseUnitActionList() end
    end)

    list:AddInputBinding({
        Key = Keys.VK_ESCAPE,
        Description = "LOC_CAI_KB_CLOSE",
        Action = function()
            CloseUnitActionList()
            return true
        end,
    })

    local buildSubMenu = CreateBuildImprovementsSubMenu(data)
    if buildSubMenu ~= nil then
        list:AddChild(buildSubMenu)
    end

    local actions = GetUnitActionEntries(data)
    AddSyntheticPromoteActionIfNeeded(actions, data)

    for _, action in ipairs(actions) do
        local hidePiratesNavalRepair = CAIModSupport.IsPiratesScenarioActive()
            and selectedUnit ~= nil
            and GameInfo.Units[selectedUnit:GetUnitType()] ~= nil
            and GameInfo.Units[selectedUnit:GetUnitType()].Domain == "DOMAIN_SEA"
            and action.IconId == "ICON_UNITOPERATION_HEAL"
        if not hidePiratesNavalRepair then
            list:AddChild(CreateUnitActionMenuItem(action))
        end
    end

    if data ~= nil and data.Ability ~= nil and #data.Ability > 0 then
        local abilities = mgr:CreateWidget(mgr:GenerateWidgetId("CAIUnitViewAbilities"), "MenuItem", {
            GetLabel = function()
                local label = Locale.Lookup("LOC_CAI_UNIT_VIEW_ABILITIES")
                local binding = GetInputActionBindingText(unitViewAbilitiesAction)
                if binding ~= nil then
                    return label .. ": " .. binding
                end
                return label
            end,
            GetTooltip = function() return Locale.Lookup("LOC_CAI_UNIT_VIEW_ABILITIES_TOOLTIP") end,
        })
        abilities:SetFocusSound("Main_Menu_Mouse_Over")
        abilities:On("activate", function(w, ...)
            UI.PlaySound("Play_UI_Click")
            RunUnitListAction(OnUnitPanelSelectionActionInputStarted, unitViewAbilitiesAction)
        end)
        list:AddChild(abilities)
    end

    return list
end

local function OpenUnitActionList()
    if mgr == nil or ContextPtr:IsHidden() or GetSelectedUnit() == nil then
        return
    end

    if UnitActionList ~= nil then
        CloseUnitActionList()
    end

    local data = ReadCurrentUnitData()
    FilterBuildActionsForDisplay(data)

    UnitActionList = BuildUnitActionList(data)
    if UnitActionList ~= nil and UnitActionList.Children ~= nil and #UnitActionList.Children > 0 then
        mgr:Push(UnitActionList, PopupPriority.Low)
        g_unitActionSuspendToken = mgr:RegisterSuspendCloser(CloseUnitActionList)
    else
        UnitActionList = nil
    end
end

local function BuildUnitDestinationLabel(plotIndex)
    local plot = Map.GetPlotByIndex(plotIndex)
    if plot == nil then
        return ""
    end

    local city = Cities.GetPlotPurchaseCity(plot) or Cities.GetCityInPlot(plot:GetX(), plot:GetY())
    if city ~= nil then
        return Locale.ToUpper(city:GetName())
    end

    LogWarn("CAI UnitPanel could not resolve destination city at plot " .. tostring(plotIndex))
    return Locale.Lookup("LOC_CAI_VALID_TARGET_PLOT", plot:GetX(), plot:GetY())
end

local function ActivateUnitDestination(mode, unit, plotIndex, operationType)
    local plot = Map.GetPlotByIndex(plotIndex)
    if plot == nil then
        return
    end

    if mode == InterfaceModeTypes.TELEPORT_TO_CITY then
        local parameters = {
            [UnitOperationTypes.PARAM_X] = plot:GetX(),
            [UnitOperationTypes.PARAM_Y] = plot:GetY(),
        }
        if UnitManager.CanStartOperation(unit, operationType, nil, parameters) then
            UnitManager.RequestOperation(unit, operationType, parameters)
            UI.SetInterfaceMode(InterfaceModeTypes.SELECTION)
            UI.PlaySound("Unit_Relocate")
        else
            Speak(Locale.Lookup("LOC_CAI_PLOT_INTERFACE_INVALID_TARGET"))
        end
    end
end

local function GetUnitDestinationPlots(mode, unit, operationType)
    local results
    local plots
    if mode == InterfaceModeTypes.TELEPORT_TO_CITY then
        results = UnitManager.GetOperationTargets(unit, operationType)
        plots = results and results[UnitOperationResults.PLOTS] or nil
    end
    return plots or {}
end

local function OpenUnitDestinationList(mode)
    RemoveUnitDestinationList()

    local unit = GetSelectedUnit()
    if mgr == nil or ContextPtr:IsHidden() or unit == nil then
        return
    end

    if mode == InterfaceModeTypes.TELEPORT_TO_CITY then
        -- Vanilla TradeOriginChooser owns transfer for units that make trade routes.
        local unitInfo = GameInfo.Units[unit:GetUnitType()]
        if unitInfo.MakeTradeRoute then
            return
        end
    end

    local operationType = nil
    local labelKey
    if mode == InterfaceModeTypes.TELEPORT_TO_CITY then
        operationType = UI.GetInterfaceModeParameter(UnitOperationTypes.PARAM_OPERATION_TYPE)
        if operationType == nil then
            LogWarn("CAI UnitPanel transfer destination list has no operation type")
            return
        end
        labelKey = "LOC_UNITOPERATION_TELEPORT_TO_CITY_DESCRIPTION"
    else
        return
    end

    local plots = GetUnitDestinationPlots(mode, unit, operationType)
    local list = mgr:CreateWidget(UNIT_DESTINATION_LIST_ID, "List", {
        Label = function() return Locale.Lookup(labelKey) end,
    })
    list:AddInputBinding({
        Key = Keys.VK_ESCAPE,
        MSG = KeyEvents.KeyUp,
        Description = "LOC_CAI_KB_CLOSE",
        Action = function()
            UI.SetInterfaceMode(InterfaceModeTypes.SELECTION)
            return true
        end,
    })

    for _, plotIndex in ipairs(plots) do
        local destinationPlotIndex = plotIndex
        local row = mgr:CreateWidget(mgr:GenerateWidgetId("CAIUnitDestination"), "Button", {
            Label = function() return BuildUnitDestinationLabel(destinationPlotIndex) end,
            FocusKey = "unit-destination:" .. tostring(destinationPlotIndex),
        })
        row:SetFocusSound("Main_Menu_Mouse_Over")
        row:On("activate", function()
            ActivateUnitDestination(mode, unit, destinationPlotIndex, operationType)
        end)
        list:AddChild(row)
    end

    if list.Children ~= nil and #list.Children > 0 then
        UnitDestinationList = list
        mgr:Push(UnitDestinationList, PopupPriority.Low)
    else
        list:Destroy()
        LogWarn("CAI UnitPanel destination mode opened without available destinations")
        UI.SetInterfaceMode(InterfaceModeTypes.SELECTION)
    end
end

local function OnCAIInterfaceModeChanged(oldMode, newMode)
    if oldMode == InterfaceModeTypes.TELEPORT_TO_CITY then
        RemoveUnitDestinationList()
    end
    if newMode == InterfaceModeTypes.TELEPORT_TO_CITY then
        OpenUnitDestinationList(newMode)
    end
end

local unitBrowser = CAIUnitBrowser.Create({
    Manager = mgr,
    Cursor = CAICursor,
    GetSelectedUnit = GetSelectedUnit,
    GetParkCharges = GetParkCharges,
    GetSummary = function(record)
        return info:RequestUnitInfo(record.UnitID, { "Summary" }, record.PlayerID)
    end,
    GetActivitySortRank = CAI_GetUnitActivitySortRank,
    CountAdjacentEnemies = CAI_CountAdjacentEnemies,
    ScenarioChargeKeys = g_PropertyKeys,
})

Events.InputActionTriggered.Remove(OnInputActionTriggered)
OnInputActionStarted = WrapFunc(OnInputActionTriggered, function(orig, actionId)
    if not IsCAIActive() then
        orig(actionId)
        return
    end
    if actionId == SafeActionId("DeleteUnit") or actionId == SafeActionId("Attack") then return end
    orig(actionId)
end)

function OnHandleInput(inputStruct)
    if not mgr then return false end
    return mgr:HandleInput(inputStruct)
end

function InitializeUnitInfoActionMap()
    UnitInfoActionMap = {
        [SafeActionId("ReadSelectionSummary")] = { "Summary" },
        [SafeActionId("ReadSelectionInfo1")] = { "Identity", "Health" },
        [SafeActionId("ReadSelectionInfo2")] = { "Movement" },
        [SafeActionId("ReadSelectionInfo3")] = { "Activity" },
        [SafeActionId("ReadSelectionInfo4")] = { "Charges" },
        [SafeActionId("ReadSelectionInfo5")] = { "Promotions" },
        [SafeActionId("ReadSelectionInfo6")] = { "Stats" },
        [SafeActionId("ReadSelectionInfo7")] = { "Abilities" },
        [SafeActionId("ReadSelectionInfo8")] = { "SpecialInfo" },
        [SafeActionId("ReadSelectionInfo9")] = { "QueuedPath" },
        [SafeActionId("ReadSelectionInfo10")] = { "AdjacentEnemies" },
    }
end

function OnUnitPanelSelectionInfoInputActionStarted(actionId)
    local selectedUnit = GetSelectedUnit()
    if ContextPtr:IsHidden() or selectedUnit == nil then
        return
    end

    local requestedKeys = UnitInfoActionMap[actionId]
    if requestedKeys == nil then
        return
    end

    local results = info:RequestUnitInfo(nil, requestedKeys)
    if results == nil or #results == 0 then
        if #requestedKeys == 1 then
            local fallback = UnitInfoFallbacks[requestedKeys[1]]
            if fallback ~= nil then
                Speak(Locale.Lookup(fallback))
            end
        end
        return
    end

    local summary = table.concat(results, "[NEWLINE]")
    if actionId == SafeActionId("ReadSelectionSummary") and CAICursor ~= nil then
        local cursorX, cursorY = CAICursor:GetCoords()
        if cursorX ~= nil and cursorY ~= nil then
            local direction = CAIHexCoordUtils.directionString(
                cursorX, cursorY, selectedUnit:GetX(), selectedUnit:GetY())
            SpeakLines({ direction, summary })
            return
        end
    end

    Speak(summary)
end

function OnUnitPanelSelectionActionInputStarted(actionId)
    if actionId == selectionActionsAction then
        OpenUnitActionList()
        return
    end

    if actionId == caiDeleteUnitAction then
        if ContextPtr:IsHidden() or GetSelectedUnit() == nil then return end

        UI.PlaySound("Play_UI_Click")
        OnPromptToDeleteUnit()
        return
    end

    if actionId == openUnitListAction then
        unitBrowser.Open()
        UI.PlaySound("Play_UI_Click");
        return
    end

    if actionId == unitViewAbilitiesAction then
        if ContextPtr:IsHidden() or GetSelectedUnit() == nil then return end

        local data = ReadCurrentUnitData()
        if data == nil or data.Ability == nil or #data.Ability == 0 then
            Speak(Locale.Lookup("LOC_CAI_UNIT_NO_ABILITIES"))
            return
        end
        UI.PlaySound("Play_UI_Click");
        local list = mgr:CreateWidget(UNIT_ABILITIES_LIST_ID, "List", {
            GetLabel = function() return Locale.Lookup("LOC_CAI_UNIT_ABILITIES_LIST") end,
        })
        list:AddInputBinding({
            Key = Keys.VK_ESCAPE,
            Description = "LOC_CAI_KB_CLOSE",
            Action = function()
                mgr:RemoveFromStack(UNIT_ABILITIES_LIST_ID)
                return true
            end
        })

        for _, ability in ipairs(data.Ability) do
            local abilityText = GetUnitAbilityDescription(ability)
            if abilityText ~= nil and abilityText ~= "" then
                local item = mgr:CreateWidget(mgr:GenerateWidgetId("CAIUnitAbilityItem"), "MenuItem", {
                    GetLabel = function() return abilityText end,
                })
                item:SetFocusSound("Main_Menu_Mouse_Over")
                item:On("activate", function()
                    mgr:RemoveFromStack(UNIT_ABILITIES_LIST_ID)
                end)
                list:AddChild(item)
            end
        end

        if list.Children ~= nil and #list.Children > 0 then
            mgr:Push(list, PopupPriority.Low)
        end
    end
end

function OnLoadScreenClose()
    m_IsGameStarted = true
end

function OnCAIUnitSelectionChanged(player, unitId, locationX, locationY, locationZ, isSelected, isEditable)
    if ContextPtr:IsHidden() or not isSelected then
        return
    end
    RemoveSimplePromotionList()
    RemoveUnitNamePanel()

    if not m_IsGameStarted then return end
    if CAISettings.GetBool("AutoMoveCursorToSelectedUnit") then
        local plot = Map.GetPlot(locationX, locationY)
        if plot == nil then
            LogWarn("CAI UnitPanel could not resolve selected unit plot: " ..
                tostring(locationX) .. ", " .. tostring(locationY))
            return
        end
        LuaEvents.CAICursorMoveTo(plot:GetIndex(), "select")
    end
    local focused = mgr:GetFocusedWidget()
    local isInWorld = focused and (focused.Type == "GameView" or focused.Type == "InterfaceMode")
    if isInWorld then
        local results = info:RequestUnitInfo(unitId, { "Summary" }, player)
        if results == nil or #results == 0 then
            return
        end

        Speak(table.concat(results, "[NEWLINE]"))
    end
end

View = WrapFunc(View, function(orig, data)
    FilterBuildActionsForDisplay(data)
    return orig(data)
end)

ShowPromotionsList = WrapFunc(ShowPromotionsList, function(orig, promotions)
    orig(promotions)
    OpenSimplePromotionList()
end)

HidePromotionPanel = WrapFunc(HidePromotionPanel, function(orig)
    RemoveSimplePromotionList()
    orig()
end)

ShowNameUnitPanel = WrapFunc(ShowNameUnitPanel, function(orig)
    orig()
    OpenUnitNamePanel()
end)

HideNameUnitPanel = WrapFunc(HideNameUnitPanel, function(orig)
    RemoveUnitNamePanel()
    orig()
end)

OnConfirmVeteranName = WrapFunc(OnConfirmVeteranName, function(orig)
    CommitUnitNameEdit()
    orig()
end)
Controls.ConfirmVeteranName:RegisterCallback(Mouse.eLClick, OnConfirmVeteranName)

RandomizeName = WrapFunc(RandomizeName, function(orig)
    orig()
    SyncUnitNameEditFromVanilla(true)
end)
Controls.RandomNameButton:RegisterCallback(Mouse.eLClick, RandomizeName)

local function OnCAICursorMoved(state)
    InspectWhatsBelowTheCursor()
    unitBrowser.OnCursorMoved()
end

local function SpeakCurrentCombatPreview()
    local results = GetUnitInfoCombatPreview()
    if results == nil or results == "" then
        Speak(Locale.Lookup("LOC_CAI_UNIT_NO_COMBAT"))
        return
    end

    Speak(results)
end

local function OnCAISpeakCombatPreview()
    SpeakCurrentCombatPreview()
end

local function InspectCombatPreviewAtPlotId(plotId)
    local localPlayerID = Game.GetLocalPlayer()
    if localPlayerID == nil or localPlayerID == -1 then
        return false
    end

    local playerVisibility = PlayersVisibility[localPlayerID]
    if playerVisibility == nil then
        return false
    end

    local selectedPlayerUnit = UI.GetHeadSelectedUnit()
    if selectedPlayerUnit ~= nil then
        if selectedPlayerUnit:GetCombat() == 0 and selectedPlayerUnit:GetReligiousStrength() == 0 then
            return false
        end
    end

    if plotId == nil or not Map.IsPlot(plotId) then
        OnShowCombat(false)
        return false
    end

    local plot = Map.GetPlotByIndex(plotId)
    if plot == nil then
        OnShowCombat(false)
        return false
    end

    if not playerVisibility:IsVisible(plotId) then
        OnShowCombat(false)
        return false
    end

    m_plotId = plotId
    InspectPlot(plot)
    return true
end

local function OnCAISpeakCombatPreviewForPlot(plotId)
    if not InspectCombatPreviewAtPlotId(plotId) then
        Speak(Locale.Lookup("LOC_CAI_UNIT_NO_COMBAT"))
        return
    end

    SpeakCurrentCombatPreview()
end

local function OnCAIUnitOperationStarted(playerID, unitID, operationID)
    ConfirmUnitActionIntent("operation", playerID, unitID, operationID)
    unitBrowser.OnUnitStateChanged(playerID)
end

local function OnCAIUnitOperationAdded(playerID, unitID, unknown, operationType)
    local operation = GameInfo.UnitOperations[operationType]
    if operation == nil then
        LogWarn("CAI UnitPanel could not resolve added unit operation index " .. tostring(operationType))
        return
    end
    ConfirmUnitActionIntent("operation", playerID, unitID, operation.Hash)
    unitBrowser.OnUnitStateChanged(playerID)
end

local function OnCAIUnitCommandStarted(playerID, unitID, commandID)
    ConfirmUnitActionIntent("command", playerID, unitID, commandID)
    unitBrowser.OnUnitStateChanged(playerID)
end

-- Temporary raw-event diagnostics for the nuclear payload investigation.
local combatPayloadDump = { sequence = 0 }
function combatPayloadDump.Write(results)
    if not CAILogging.ShouldLog("message") then return end
    combatPayloadDump.sequence = combatPayloadDump.sequence + 1
    local prefix = "CombatPayload #" .. combatPayloadDump.sequence .. " "
    local names = {}
    for name, value in pairs(CombatResultParameters) do names[value] = name end
    local function scalar(value)
        if type(value) == "string" then return (string.format("%q", value):gsub("\n", "n")) end
        return tostring(value)
    end
    local function field(key)
        local label = scalar(key)
        if type(key) == "number" and names[key] ~= nil then label = label .. " (" .. names[key] .. ")" end
        return "[" .. label .. "]"
    end
    local seen = {}
    local function dump(value, path)
        if type(value) ~= "table" then
            LogMessage(prefix .. path .. " = " .. scalar(value) .. " <" .. type(value) .. ">")
            return
        end
        if seen[value] ~= nil then
            LogMessage(prefix .. path .. " = <table reference: " .. seen[value] .. ">")
            return
        end
        seen[value] = path
        LogMessage(prefix .. path .. " = {")
        local keys = {}
        for key in pairs(value) do keys[#keys + 1] = key end
        table.sort(keys, function(left, right)
            local leftType, rightType = type(left), type(right)
            if leftType ~= rightType then return leftType < rightType end
            if leftType == "number" or leftType == "string" then return left < right end
            return tostring(left) < tostring(right)
        end)
        for _, key in ipairs(keys) do dump(value[key], path .. field(key)) end
        LogMessage(prefix .. path .. " = }")
    end
    LogMessage(prefix .. "BEGIN Events.Combat")
    dump(results, "results")
    LogMessage(prefix .. "END Events.Combat")
end

local nuclearResults = CAINuclearCombatResults.New({
    IsNuclear = IsWMDCombatResult,
    Visible = function(results)
        return IsCombatVisibleToLocalPlayer(results, not CAISettings.GetBool("AnnounceUnownedCombatResults"))
    end,
    Name = ResolveCombatComponentName,
    Support = BuildCombatSupportClause,
    Killed = IsCombatComponentKilled,
    SameComponent = AreCombatComponentIdsEqual,
})
local function OnCombatResolved(results)
    combatPayloadDump.Write(results)
    if nuclearResults.Combat(results) then return end
    local text = BuildCombatResultText(results)
    if text == nil or text == "" then
        return
    end
    local location = results ~= nil and results[CombatResultParameters.LOCATION] or nil
    LuaEvents.CAIAppendToMessageBuffer(text, "combat", location)
end

function info:RequestUnitInfo(unitID, requestedKeys, playerID)
    local data, unit = ResolveUnitData(unitID, playerID)
    local results = {}

    if data == nil or unit == nil then
        return results
    end

    requestedKeys = requestedKeys or UnitInfoPriority

    for _, key in ipairs(requestedKeys) do
        local helper = self.UnitInfo[key]
        if helper ~= nil then
            local output = helper(data, unit)
            if type(output) == "table" then
                for _, value in ipairs(output) do
                    CAIText.AppendIfNonEmpty(results, value)
                end
            else
                CAIText.AppendIfNonEmpty(results, output)
            end
        end
    end

    return results
end

InitializeUnitInfoActionMap()
Events.InputActionStarted.Add(OnUnitPanelSelectionInfoInputActionStarted)
Events.InputActionStarted.Add(OnUnitPanelSelectionActionInputStarted)
Events.LoadScreenClose.Add(OnLoadScreenClose)
Events.InterfaceModeChanged.Add(OnCAIInterfaceModeChanged)
Events.UnitSelectionChanged.Add(OnCAIUnitSelectionChanged)
Events.UnitOperationStarted.Add(OnCAIUnitOperationStarted)
Events.UnitOperationAdded.Add(OnCAIUnitOperationAdded)
Events.UnitCommandStarted.Add(OnCAIUnitCommandStarted)
Events.UnitAddedToMap.Add(unitBrowser.OnUnitsChanged)
Events.UnitRemovedFromMap.Add(unitBrowser.OnUnitsChanged)
Events.UnitMoveComplete.Add(unitBrowser.OnUnitStateChanged)
Events.UnitDamageChanged.Add(unitBrowser.OnUnitStateChanged)
Events.UnitOperationDeactivated.Add(unitBrowser.OnUnitStateChanged)
Events.UnitOperationsCleared.Add(unitBrowser.OnUnitStateChanged)
Events.LocalPlayerTurnEnd.Add(ClearUnitActionIntents)
Events.Combat.Add(OnCombatResolved)
Events.InputActionStarted.Add(OnInputActionStarted)
LuaEvents.CAICursorMoved.Add(OnCAICursorMoved)
LuaEvents.CAICycleSelectedUnit.Add(unitBrowser.Cycle)
LuaEvents.CAISpeakCombatPreview.Add(OnCAISpeakCombatPreview)
LuaEvents.CAISpeakCombatPreviewForPlot.Add(OnCAISpeakCombatPreviewForPlot)
ContextPtr:SetInputHandler(OnHandleInput, true)
InstallUIOverrides()
