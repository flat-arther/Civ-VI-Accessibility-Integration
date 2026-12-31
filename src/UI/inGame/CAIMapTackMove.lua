-- A CAI-only interface mode. Keep native selection active while exploring.
CAIMapTackMove = {}

local function ReadPin(pin)
    return {
        name = pin:GetName(), icon = pin:GetIconName(), visibility = pin:GetVisibility(),
    }
end

local function WritePin(pin, saved)
    pin:SetName(saved.name)
    pin:SetIconName(saved.icon)
    pin:SetVisibility(saved.visibility)
end

local function FindTarget(config, x, y)
    for _, pin in pairs(config:GetMapPins()) do
        if pin:GetHexX() == x and pin:GetHexY() == y then return pin end
    end
end

function CAIMapTackMove.Create(mgr, cursor, findOwned, transferBookmarks)
    local widget
    local function Close()
        if widget then mgr:RemoveFromStack(widget:GetId()) end
    end

    local function Start()
        local top = mgr:GetTop()
        if widget or CAI.Active == false or not top or top.Type ~= "GameView"
            or UI.GetInterfaceMode() ~= InterfaceModeTypes.SELECTION then return end
        local pin = findOwned()
        if not pin then
            Speak(Locale.Lookup("LOC_CAI_MAP_TAC_NONE_AT_CURSOR"))
            return
        end
        local info = CAI:GetInfo()
        local calculate = info and info.CalculateMapTackMove
        if not calculate then
            Speak(Locale.Lookup("LOC_CAI_MAP_TAC_MOVE_FAILED"))
            return
        end
        local owner = Game.GetLocalPlayer()
        local config = PlayerConfigurations[owner]
        local originX, originY = pin:GetHexX(), pin:GetHexY()
        local function Active()
            return widget and mgr:GetTop() == widget and CAI.Active ~= false
                and Game.GetLocalPlayer() == owner and UI.GetInterfaceMode() == InterfaceModeTypes.SELECTION
        end

        local function Cancel()
            if Active() then
                Close()
                LuaEvents.CAICursorMoveTo(Map.GetPlot(originX, originY):GetIndex(), "jump")
            end
            return true
        end

        local function Preview(plot)
            if not Active() then return end
            local source = FindTarget(config, originX, originY)
            if not source then return Locale.Lookup("LOC_CAI_MAP_TAC_MOVE_FAILED") end
            local x, y = plot:GetX(), plot:GetY()
            if x == originX and y == originY then
                return BuildMapTacLabelWithDMT(source, owner, owner)
            end
            local target = FindTarget(config, x, y)
            local ok, moved, swapped = pcall(calculate, owner, source, target, x, y)
            if not ok then
                LogWarn("Map tack preview failed: " .. tostring(moved))
                return Locale.Lookup("LOC_CAI_MAP_TAC_MOVE_FAILED")
            end
            local label = FormatMapTackSubject(BuildMapTacLabel(source), moved)
            if not target then return label end
            local other = BuildMapTacLabel(target)
            return Locale.Lookup("LOC_CAI_MAP_TAC_SWAP", other) .. "[NEWLINE]" .. label
                .. "[NEWLINE]" .. FormatMapTackSubject(other, swapped)
        end

        local function Commit()
            if not Active() then return true end
            local x, y = cursor:GetCoords()
            if x == originX and y == originY then Close(); return true end
            local function Failed()
                Speak(Locale.Lookup("LOC_CAI_MAP_TAC_MOVE_FAILED"))
                return true
            end
            if not info.IsPlotVisible(cursor:GetPlotId()) then return Failed() end
            local source = FindTarget(config, originX, originY)
            if not source then return Failed() end
            local sourceID = source:GetID()
            local target = FindTarget(config, x, y)
            local destination = target or config:GetMapPin(x, y)
            if not destination then return Failed() end
            -- Creating a pin can invalidate the original native handle.
            if not target then source = config:GetMapPinID(sourceID) end
            local id = destination:GetID()
            local ok, publish = pcall(calculate, owner, source, target, x, y, id)
            if not ok then
                if not target then config:DeleteMapPin(id) end
                LogWarn("Map tack calculation failed: " .. tostring(publish))
                return Failed()
            end
            local other = target and ReadPin(target)
            WritePin(destination, ReadPin(source))
            if target then
                WritePin(source, other)
            else
                config:DeleteMapPin(sourceID)
            end
            transferBookmarks(config, sourceID, id, target ~= nil)
            publish()
            Network.BroadcastPlayerInfo()
            UI.PlaySound("Map_Pin_Add")
            Close()
            return true
        end

        widget = mgr:CreateWidget("CAIMapTackMove", "InterfaceMode", {
            Label = Locale.Lookup("LOC_CAI_MOVE_MAP_TAC") .. "[NEWLINE]" .. BuildMapTacLabelWithDMT(pin, owner, owner),
        })
        widget:On("destroy", function() widget = nil end)
        widget:AddInputBinding({
            Key = Keys.VK_ESCAPE, MSG = KeyEvents.KeyUp,
            Description = "LOC_CAI_KB_CANCEL_PLACEMENT", Action = Cancel,
        })
        widget.PreviewMapTack = Preview
        widget.CommitMapTack = Commit
        mgr:Push(widget)
    end

    return { Start = Start, Close = Close, IsOpen = function() return widget ~= nil end }
end
