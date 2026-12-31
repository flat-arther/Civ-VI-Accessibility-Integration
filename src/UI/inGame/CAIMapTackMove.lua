-- A CAI-only interface mode. Keep native selection active while exploring.
CAIMapTackMove = {}

local function ReadPin(pin)
    return {
        id = pin:GetID(), x = pin:GetHexX(), y = pin:GetHexY(),
        name = pin:GetName(), icon = pin:GetIconName(), visibility = pin:GetVisibility(),
    }
end

local function Matches(pin, saved)
    if not pin or not saved then return not pin and not saved end
    return pin:GetID() == saved.id and pin:GetHexX() == saved.x and pin:GetHexY() == saved.y
        and pin:GetName() == saved.name and pin:GetIconName() == saved.icon
        and pin:GetVisibility() == saved.visibility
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
        local original = ReadPin(pin)
        local last
        local function Active()
            return widget and mgr:GetTop() == widget and CAI.Active ~= false
                and Game.GetLocalPlayer() == owner and UI.GetInterfaceMode() == InterfaceModeTypes.SELECTION
        end

        local function Cancel()
            if Active() then
                Close()
                LuaEvents.CAICursorMoveTo(Map.GetPlot(original.x, original.y):GetIndex(), "jump")
            end
            return true
        end

        local function Preview(plot)
            last = nil
            if not Active() then return end
            local source = config:GetMapPinID(original.id)
            if not Matches(source, original) then return Locale.Lookup("LOC_CAI_MAP_TAC_MOVE_FAILED") end
            local x, y = plot:GetX(), plot:GetY()
            if x == original.x and y == original.y then
                return BuildMapTacLabelWithDMT(source, owner, owner)
            end
            local target = FindTarget(config, x, y)
            local ok, moved, swapped = pcall(calculate, owner, source, target, x, y)
            if not ok then
                LogWarn("Map tack preview failed: " .. tostring(moved))
                return Locale.Lookup("LOC_CAI_MAP_TAC_MOVE_FAILED")
            end
            last = { x = x, y = y, target = target and ReadPin(target) }
            local label = FormatMapTackSubject(BuildMapTacLabel(source), moved)
            if not target then return label end
            local other = BuildMapTacLabel(target)
            return Locale.Lookup("LOC_CAI_MAP_TAC_SWAP", other) .. "[NEWLINE]" .. label
                .. "[NEWLINE]" .. FormatMapTackSubject(other, swapped)
        end

        local function Commit()
            if not Active() then return true end
            local x, y = cursor:GetCoords()
            if x == original.x and y == original.y then Close(); return true end
            local function Failed()
                Speak(Locale.Lookup("LOC_CAI_MAP_TAC_MOVE_FAILED"))
                return true
            end
            -- Never swap a newly arrived pin that wasn't in the spoken preview.
            if not last or x ~= last.x or y ~= last.y or not info.IsPlotVisible(cursor:GetPlotId())
                or not Matches(config:GetMapPinID(original.id), original)
                or not Matches(FindTarget(config, x, y), last.target) then return Failed() end

            -- GetMapPin creates a pin on empty plots. Reacquire native handles
            -- after allocation and finish all reads before deleting anything.
            local destination = config:GetMapPin(x, y)
            if not destination then return Failed() end
            local id = destination:GetID()
            local source = config:GetMapPinID(original.id)
            local target = last.target and destination
            local ok, publish = pcall(calculate, owner, source, target, x, y, id)
            if not ok then
                if not target then config:DeleteMapPin(id) end
                LogWarn("Map tack calculation failed: " .. tostring(publish))
                return Failed()
            end
            WritePin(destination, original)
            if target then
                WritePin(source, last.target)
            else
                config:DeleteMapPin(original.id)
            end
            transferBookmarks(config, original.id, id, target ~= nil)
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
