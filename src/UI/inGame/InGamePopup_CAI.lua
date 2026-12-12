include("InGamePopup")
include("Civ6Common")

local mgr = CAI:GetUIManager()
local popupOwner = nil
local pendingPlacementOwner = nil
local pendingPlacementDialog = nil

local function ReleasePlacementDialog()
    local dialog = pendingPlacementDialog
    pendingPlacementOwner = nil
    pendingPlacementDialog = nil
    if dialog and mgr:GetWidgetById(dialog:GetId()) then
        mgr:RemoveFromStack(dialog:GetId())
    end
end

PopupDialog.KeepWidgetThroughButtonActions(function(widget, command)
    local owner = popupOwner
    popupOwner = nil
    if command ~= PopupDialog.COMMAND_CONFIRM or not owner or mgr:GetWidgetById(owner:GetId()) ~= owner then
        return false
    end

    if owner:GetId() == "CAIWorldInputTargetingMode" then
        return owner:HoldConfirmation(widget)
    end

    -- The native Yes callback always exits placement. The engine can delay
    -- that event until after the callback returns and resets the controls.
    ReleasePlacementDialog()
    widget:ClearChildren()
    widget:SetDefaultActionWidget(nil)
    widget.TrapInput = true
    pendingPlacementOwner = owner
    pendingPlacementDialog = widget
    return true
end)

local nativeOnPopupOpen = OnPopupOpen
OnPopupOpen = WrapFunc(OnPopupOpen, function(orig, uniqueStringName, options)
    popupOwner = nil
    if mgr and type(uniqueStringName) == "string" then
        if uniqueStringName:match("^PlaceDistrictAt_X") then
            popupOwner = mgr:GetWidgetById("CAIWorldInputDistrictPlacementMode")
        elseif uniqueStringName:match("^PlaceWonderAt_X") then
            popupOwner = mgr:GetWidgetById("CAIWorldInputBuildingPlacementMode")
        elseif uniqueStringName == "ConfirmWMDStrike" or uniqueStringName == "ConfirmICBMStrike" then
            popupOwner = mgr:GetWidgetById("CAIWorldInputTargetingMode")
        end
    end
    orig(uniqueStringName, options)
    if IsTutorialRunning() then
        UITutorialManager:AddControlToAlwaysReceiveInput(ContextPtr)
    end
end)
LuaEvents.OnRaisePopupInGame.Remove(nativeOnPopupOpen)
LuaEvents.OnRaisePopupInGame.Add(OnPopupOpen)

LuaEvents.CAI_PlacementWidgetRemoved.Add(function(widgetId)
    if pendingPlacementOwner and pendingPlacementOwner:GetId() == widgetId then
        ReleasePlacementDialog()
    end
end)

OnClosePopup = WrapFunc(OnClosePopup, function(orig)
    orig()
    if IsTutorialRunning() then
        UITutorialManager:RemoveControlToAlwaysReceiveInput(ContextPtr)
    end
end)
InputHandler = WrapFunc(InputHandler, function(orig, input)
    if mgr and mgr:HandleInput(input) then
        return true
    end

    return orig(input:GetMessageType(), input:GetKey(), nil)
end)

ContextPtr:SetInputHandler(InputHandler, true)
ContextPtr:SetShutdown(ReleasePlacementDialog)
