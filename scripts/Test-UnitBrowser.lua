-- Exercises the extracted browser with the production widgets and record helpers.
local harness = dofile("scripts/test-support/WidgetHarness.lua")
local mgr = harness.CreateManager({ inGameHelpers_CAI = true, hexCoordUtils_CAI = true, MapTacks = true })
Locale.Lookup = function(tag, ...)
    if tag == "LOC_CAI_UNIT_FLAG_NAME_PATTERN" then return table.concat({ ... }, " ") end
    if tag == "LOC_CAI_UNIT_FLAG_LEVIED_SHORT" then return "Levied " .. (...) .. " turns" end
    if tag == "LOC_UNITFLAG_LEVY_ACTIVE" then
        local origin, turns = ...
        return "Levied from " .. origin .. " (" .. turns .. " [ICON_Turn] turns remaining)"
    end
    if tag == "LOC_CAI_WORLDTRACKER_TURNS_REMAINING" then return (...) .. " turns remaining" end
    return tag
end
local assertions = 0
local function check(value, message)
    assertions = assertions + 1
    assert(value, message)
end

local playerID, selected, cursorX = 0, nil, 0
local followSort, wrap = false, false
local roster = {}
local cursor = { GetCoords = function() return cursorX, 0 end }
CAI.Cursor = cursor
Game = { GetLocalPlayer = function() return playerID end }
GameConfiguration = { GetRuleSet = function() return "RULESET_STANDARD" end }
MilitaryFormationTypes = { CORPS_FORMATION = 1, ARMY_FORMATION = 2 }
ActivityTypes = { ACTIVITY_AWAKE = 0, ACTIVITY_HEAL = 1, ACTIVITY_SLEEP = 2, ACTIVITY_HOLD = 3 }
UnitManager = { GetActivityType = function() return ActivityTypes.ACTIVITY_AWAKE end,
    GetQueuedDestination = function() return nil end }
GameInfo = { Units = {
    [0] = { UnitType = "UNIT_WARRIOR", Name = "Warrior", Domain = "DOMAIN_LAND" },
    [1] = { UnitType = "UNIT_BUILDER", Name = "Builder", Domain = "DOMAIN_LAND" },
} }
Map = {
    GetPlotDistance = function(x, _, targetX) return math.abs(x - targetX) end,
    GetPlot = function(x) return { GetIndex = function() return x end } end,
}
CAIHexCoordUtils = { directionString = function(x, _, targetX) return targetX < x and "west" or "east" end }
local chosenWithBrowserOpen
UI = {
    GetHeadSelectedUnit = function() return selected end,
    SelectUnit = function(unit)
        chosenWithBrowserOpen = mgr:GetWidgetById("CAIUnitPanelUnitList") ~= nil
        selected = unit
        cursorX = unit:GetX()
    end,
    PlaySound = function() end,
}
CAISettings.GetBool = function(key)
    if key == "UnitCyclingFollowPanelSort" then return followSort end
    if key == "WrapUnitCycling" then return wrap end
    return false
end
local function player(owner)
    return { GetUnits = function()
        return {
            Members = function() return ipairs(roster[owner]) end,
            FindID = function(_, id)
                for _, unit in ipairs(roster[owner]) do if unit.id == id then return unit end end
            end,
        }
    end }
end
Players = { [0] = player(0), [1] = player(1) }
local function unit(id, owner, kind, x, name)
    local u = { id = id, owner = owner, kind = kind, x = x, name = name, damage = 0, ready = true, enemies = 0 }
    function u:GetID() return self.id end
    function u:GetOwner() return self.owner end
    function u:GetUnitType() return self.kind end
    function u:GetX() return self.x end
    function u:GetY() return 0 end
    function u:GetName() return self.name end
    function u:GetMilitaryFormation() return 0 end
    function u:GetCombat() return self.kind == 0 and 20 or 0 end
    function u:GetRangedCombat() return 0 end
    function u:GetBombardCombat() return 0 end
    function u:GetReligiousStrength() return 0 end
    function u:GetAntiAirCombat() return 0 end
    function u:GetRange() return 0 end
    function u:GetMaxDamage() return 100 end
    function u:GetDamage() return self.damage end
    function u:GetMovementMovesRemaining() return 2 end
    function u:GetMaxMoves() return 2 end
    function u:GetGreatPerson() return nil end
    function u:GetBuildCharges() return self.kind == 1 and 3 or 0 end
    function u:GetDisasterCharges() return 0 end
    function u:GetSpreadCharges() return 0 end
    function u:GetReligiousHealCharges() return 0 end
    function u:GetActionCharges() return 0 end
    function u:GetExperience() return nil end
    function u:IsReadyToMove() return self.ready end
    function u:IsEmbarked() return false end
    function u:IsAutomated() return false end
    function u:GetFortifyTurns() return 0 end
    return u
end
local a = unit(1, 0, 0, 5, "Alpha")
local b = unit(2, 0, 1, 1, "Builder")
local c = unit(3, 0, 0, 8, "Charlie")
local other = unit(1, 1, 0, 3, "Other player")
roster[0], roster[1] = { a, b, c }, { other }
selected = a
harness.Run("src/UI/inGame/inGameHelpers_CAI.lua")
harness.Run("src/UI/inGame/CAIUnitBrowser.lua")
local browser = CAIUnitBrowser.Create({
    Manager = mgr, Cursor = cursor, GetSelectedUnit = UI.GetHeadSelectedUnit,
    GetParkCharges = function() return 0 end,
    GetSummary = function(record) return { ResolveUnitRecord(record):GetName(), "live summary" } end,
    GetActivitySortRank = function(u) return u:IsReadyToMove() and 1 or 9 end,
    CountAdjacentEnemies = function(u) return u and u.enemies or 0 end,
})
check(CAIUnitList == nil, "browser state is private, not a context global")
local base = mgr:CreateWidget("test-world", "Panel", {})
base:AddChild(mgr:CreateWidget("test-world-selection", "Button", { Label = "world" }))
mgr:Push(base)
local function widget(suffix) return mgr:GetWidgetById("CAIUnitPanelUnitList" .. (suffix or ""), true) end
local function row(index) return widget("_Table").Children[index + 1].Row end
local function nameCell(u)
    return assert(mgr:FindByFocusKey(widget(), "CAIUnitPanelUnitList_Table:row:unit:list:" .. u.owner .. ":" .. u.id .. ":name"))
end
local function key(value, options)
    options = options or {}
    if value == Keys.VK_RETURN then
        mgr:HandleInput(harness.Key(value, {
            Message = KeyEvents.KeyDown, Control = options.Control, Shift = options.Shift,
        }))
    end
    mgr:HandleInput(harness.Key(value, options))
end
local function switchToList() widget("_Switch"):Activate() end
browser.Open()
check(widget("_Table"):GetColumnCount() == 16, "includes levy column")
check(row(1).UnitID == b.id and row(2).UnitID == a.id and row(3).UnitID == c.id, "initial distance order")
check(mgr:GetFocusedWidget() == nameCell(a), "opening focuses the selected unit")
browser.Open()
check(#mgr.Stack == 2, "repeated opening leaves a single browser root")
check(nameCell(a):GetLabel() == "Alpha", "name getter uses live unit data")
a.name = "Renamed"
check(nameCell(a):GetLabel() == "Renamed", "name is not cached")
a.name = "Alpha"
local turns = 12
local flagEnv = setmetatable({
    include = function() end,
    CAIModSupport = { IsCivRoyaleScenarioActive = function() end, IsPiratesScenarioActive = function() end },
    GameConfiguration = { GetValue = function() end },
    GetLevyTurnsRemaining = function(u) return u == a and turns or u.timer or -1 end,
    FormatOwnedUnitDisplayName = function(u) return u:GetName() end,
}, { __index = _G })
assert(loadfile("src/UI/inGame/UnitFlagManager_CAI.lua", "t", flagEnv))()
function a:GetOriginalOwner() return 2 end
PlayerConfigurations = { [2] = { GetPlayerName = function() return "Kabul" end } }
local compact = "Alpha, Levied 12 turns"
local detailed = "Alpha, Levied from Kabul (12 turns remaining)"
local grid = widget("_Table")
local levy = grid.Columns[grid:GetColumnCount()]
check(levy.key == "levied" and nameCell(a):GetLabel() == "Alpha", "levy is last and name stays plain")
check(levy.getCell(row(2)) == "12 turns remaining" and levy.getCell(row(1)) == "LOC_NO", "levy and permanent cells")
c.timer = 2
grid:CycleSort("levied")
check(row(1).UnitID == c.id and row(2).UnitID == a.id and row(3).UnitID == b.id, "first sort uses fewest turns")
grid:CycleSort("levied")
check(row(1).UnitID == a.id and row(2).UnitID == c.id and row(3).UnitID == b.id, "reverse leaves permanent units last")
c.timer = nil
check(FormatUnitNameWithLevy(a, a.name, true) == detailed, "native origin and countdown without repeated icon")
local flags = CAI:GetInfo().UnitFlagInfo
a.GetExperience = function() return { GetLevel = function() return 2 end } end
check(flags.name(a) == compact and flags.promotion(a):match(" 2$"), "compact flag retains promotion level")
a.GetExperience = function() end
turns = 0
grid:CycleSort("levied")
grid:CycleSort("levied")
check(row(1).UnitID == a.id and levy.getCell(row(1)) == "0 turns remaining", "zero stays active before permanent units")
grid:CycleSort("distance")
grid:CycleSort("distance")
turns = 12
local healthColumn = widget("_Table").Columns[widget("_Table"):GetColumnIndex("health")]
a.damage = 25
check(healthColumn.getCell({ PlayerID = 0, UnitID = a.id }) == "75", "health cell reads live damage")
a.damage = 0
local capture = mgr:GetFocusedWidget().FocusKey
browser.OnUnitStateChanged(0)
check(mgr:GetFocusedWidget().FocusKey == capture, "table refresh retains logical focus")
switchToList()
check(not widget("_List"):IsHidden() and widget("_Table"):IsHidden(), "list/table visibility")
check(mgr:GetFocusedWidget().UnitListRecord.UnitID == a.id, "view switch preserves selected row")
check(mgr:GetFocusedWidget():GetTooltip() == "east[NEWLINE]live summary", "list tooltip omits duplicate name")
check(mgr:GetFocusedWidget():GetLabel() == compact, "list marks levy once")
turns = -1
check(mgr:GetFocusedWidget():GetLabel() == "Alpha", "expired levy disappears")
widget("_Filter"):Commit(2)
check(#widget("_List").Children == 2, "military filter hides builder")
widget("_Filter"):Commit(1)
check(#widget("_List").Children == 3, "all filter restores builder")
-- List sort options start with Natural, then ascending/descending for each column.
widget("_Sort"):Commit(3)
check(widget("_List").Children[1].UnitListRecord.UnitID == c.id, "descending name sort")
switchToList()
check(row(1).UnitID == c.id, "list sort carries into table")
mgr:SetFocus(nameCell(b))
local jumped
LuaEvents.CAICursorMoveTo.Add(function(plotID) jumped = plotID end)
key(Keys.VK_RETURN, { Control = true })
check(jumped == b.x and widget() ~= nil and selected == a, "Ctrl+Enter jumps without selection or closing")
key(Keys.VK_RETURN)
check(widget() == nil and selected == b and chosenWithBrowserOpen == false, "Enter closes before selecting")
browser.Open()
check(row(1).UnitID == c.id, "reopening remembers sort")
local pedia
LuaEvents.OpenCivilopedia.Add(function(unitType) pedia = unitType end)
mgr:SetFocus(nameCell(c))
key(Keys.VK_RETURN, { Shift = true })
check(widget() == nil and pedia == "UNIT_WARRIOR", "table Civilopedia resolves live type and closes")
browser.Open()
switchToList()
mgr:SetFocus(widget("_List").Children[1])
key(Keys.VK_RETURN, { Shift = true })
check(widget() == nil, "list Civilopedia closes")
browser.Open()
check(not widget("_Table"):IsHidden(), "reopening uses table view as before")
key(Keys.VK_ESCAPE)
check(widget() == nil and mgr:GetTop() == base, "Escape restores parent screen")

-- A stale row reference must not select a different or destroyed unit.
browser.Open()
local removedRecord = { PlayerID = 0, UnitID = c.id }
table.remove(roster[0], 3)
widget("_Table"):Emit("row_activate", removedRecord)
check(widget() ~= nil and selected == b, "activation re-resolves a vanished unit")
roster[0][3] = c
browser.Close()

-- Cycling uses the same remembered sort but deliberately ignores the browser filter.
browser.Open()
switchToList()
widget("_Filter"):Commit(2)
browser.Close()
followSort = true
selected = c
browser.Cycle(1, false)
check(selected == b, "cycling follows descending name sort and ignores military filter")
browser.Cycle(1, false)
check(selected == a, "cycling continues through the same ordered pool")
browser.Cycle(1, false)
check(selected == a and harness.Speech[#harness.Speech] == "LOC_CAI_NO_MORE_UNITS", "nonwrapping boundary keeps selection")
wrap = true
browser.Cycle(1, false)
check(selected == c, "wrapping returns to the other end")
-- Distance cycling anchors its origin even though UI.SelectUnit moves the cursor.
followSort, wrap, selected, cursorX = false, false, nil, 0
browser.Cycle(1, false)
check(selected == b, "distance cycling begins nearest cursor")
browser.Cycle(1, false)
check(selected == a, "distance cycling advances to second unit")
browser.Cycle(1, false)
check(selected == c, "distance anchor prevents alternating between two units")
a.ready, selected, cursorX = false, nil, 0
browser.Cycle(1, true)
browser.Cycle(1, true)
check(selected == c, "ready-only cycling excludes units not awaiting orders")
a.ready = true

-- Re-resolve removed units, preserve focus across rebuilds, and close an empty browser.
browser.Open()
widget("_Filter"):Commit(1)
mgr:SetFocus(nameCell(a))
table.remove(roster[0], 1)
browser.OnUnitsChanged(0)
check(widget("_Table"):GetRowCount() == 2, "unit removal rebuilds live records")
check(mgr:GetFocusedWidget() ~= nil and mgr:GetFocusedWidget().Parent ~= nil, "removed focus falls back to a live row")
roster[0] = {}
browser.OnUnitsChanged(0)
check(widget() == nil and harness.Speech[#harness.Speech] == "LOC_CAI_UNIT_NO_UNITS", "last removal closes with empty message")
browser.Open()
check(widget() == nil, "empty roster cannot push a browser")
playerID, selected = 1, other
browser.Open()
check(widget("_Table"):GetRowCount() == 1 and row(1).PlayerID == 1, "reopening uses the current local player")
check(mgr:GetFocusedWidget() == nameCell(other), "owner is part of the focus identity")
browser.Close()
playerID = -1
browser.Open()
check(widget() == nil, "no local player does not create a browser")

-- The entire remaining UnitPanel chunk must still compile after extraction.
local file = assert(io.open("src/UI/inGame/UnitPanel_CAI.lua", "rb"))
local source = file:read("a"); file:close()
for _, kind in ipairs({ "table", "number", "string", "boolean", "ifunction" }) do
    source = source:gsub("([%w_]+)%s*:" .. kind .. "(%s*[,)=;])", "%1%2")
end
local chunk, message = load(source, "@UnitPanel_CAI syntax")
check(chunk ~= nil, "UnitPanel syntax: " .. tostring(message))

-- Exercise the two contexts with the real stack and delayed native mode events.
local function section(text, first, last)
    local start = assert(text:find(first, 1, true))
    return text:sub(start, assert(text:find(last, start, true)) - 1)
end
turns = 12
local selectedName = assert(load(section(source, "local function GetUnitInfoName", "local function GetUnitTypeDetail")
    .. "return GetUnitInfoName", "@selected name", "t", flagEnv))()
check(selectedName(nil, a) == detailed, "selection includes levy origin")
PlayerConfigurations[2] = nil
check(selectedName(nil, a) == compact, "missing origin keeps countdown")
local brsFile = assert(io.open("src/UI/inGame/ReportScreen_BetterReportsScreen_CAI.lua", "rb"))
local brs = brsFile:read("a"); brsFile:close()
local function stubColumn(key) return { key = key } end
local listLabel, columnsForFilter = assert(load(section(brs, "local function IsMilitaryFilter", "-- Compute the nearest")
    .. section(brs, "local function UnitListItemLabel", "local function GetUnitColumns")
    .. "return UnitListItemLabel, ColumnsForFilter", "@BRS unit names", "t",
    setmetatable({ TextColumn = stubColumn, NumberColumn = stubColumn }, { __index = _G })))()
for _, filter in ipairs({ "all", "military", "naval", "air", "support", "civilian", "great_person", "religious", "spy", "trader" }) do
    local filtered = columnsForFilter(filter)
    check(filtered[#filtered].key == "levied", "levy is last in BRS " .. filter)
end
local columns = columnsForFilter("all")
local brsLevy = columns[#columns]
roster[a.owner] = { a }
local record = { PlayerID = a.owner, UnitID = a.id }
local nameColumn = columns[1]
check(listLabel(record) == compact and nameColumn.getCell(record) == "Alpha", "BRS keeps countdown in list only")
check(brsLevy.getCell(record) == "12 turns remaining"
    and brsLevy.sortKey(record) == -12, "BRS shares sortable levy column")
check(nameColumn.sortKey(record) == "Alpha", "BRS sorts by plain name")
turns = -1
local worldFile = assert(io.open("src/UI/inGame/WorldInput_CAI.lua", "rb"))
local world = worldFile:read("a"); worldFile:close()
local mode, mapFocus = 0, 0
local function root(id)
    return mgr:CreateWidget(id, "List", { GetLabel = function() return id end })
end
mgr:RemoveFromStack(base:GetId())
local map = root("map")
map:On("focus_enter", function() mapFocus = mapFocus + 1 end)
mgr:Push(map, 99)
local env = setmetatable({
    mgr = mgr, m_caiGameViewWidget = map, UNIT_ACTION_LIST_ID = "actions",
    UI = { GetInterfaceMode = function() return mode end },
    InterfaceModeTypes = { MOVE_TO = 1 },
    interfaceModes = {
        GetData = function(id) return id > 0 end,
        Build = function(id) return root("mode" .. id) end,
    },
    CAICursor = { InvalidateCityScope = function() end, EnsureCityScopePosition = function() end },
    GetSelectedUnit = function() end, GetUnitInfoName = function() return "unit" end,
    CreateBuildImprovementsSubMenu = function() end, GetUnitActionEntries = function() return {} end,
    AddSyntheticPromoteActionIfNeeded = function() end,
}, { __index = _G })
local open, run, update, changed = assert(load(
    section(source, "local function RunUnitListAction", "local function CreateUnitActionMenuItem") ..
    section(source, "local g_unitActionSuspendToken", "local function OpenUnitActionList") ..
    section(world, "local function GetInterfaceWidgetData", "local function OnCityScopeStateChanged") ..
    [[LuaEvents.CAISelectionActionDispatched.Add(OnSelectionActionDispatched)
    return function() UnitActionList = BuildUnitActionList({}); mgr:Push(UnitActionList, 100) end,
        RunUnitListAction, FinishSelectionAction, OnInterfaceChanged]], "unit action lifecycle", "t", env))()
for _, id in ipairs({ 1, 2 }) do
    open()
    run(function() mode = id end)
    run(function() error("duplicate action") end)
    update()
    check(mgr:GetTop() == env.UnitActionList, "wait for a live mode's pending widget")
    changed(0, id)
    check(not env.UnitActionList and mgr:GetTop():GetId() == "mode" .. id, "close beneath new mode")
    check(mapFocus == id, "no intermediate map focus")
    mgr:RemoveFromStack("mode" .. id)
    mode, env.m_caiCurrentInterfaceWidget = 0, nil
end
open()
run(function() mgr:Push(root("popup")) end)
check(not env.UnitActionList and mgr:GetTop():GetId() == "popup", "immediate popup keeps focus")
mgr:RemoveFromStack("popup")
open()
run(function() end)
update()
check(mgr:GetTop() == map and mapFocus == 5, "ordinary action restores normal map focus")
open()
run(function() end)
env.CloseUnitActionList()
open()
update()
check(mgr:GetTop() == env.UnitActionList, "stale completion cannot close a reopened list")
env.CloseUnitActionList()

local cityFile = assert(io.open("src/UI/inGame/CityPanel_CAI.lua", "rb"))
local city = cityFile:read("a"); cityFile:close()
env.UI.GetHeadSelectedCity = function() return {} end
env.GetCityInfoData = function(c) return {}, c end
env.GetCityInfoName = function() return "Bursa" end
env.GetCityRangeStrikeActions = function() return {} end
env.GetCityWMDStrikeActions = function() return {} end
env.GetOrderedCityActionIds = function() return { 1 } end
env.GetActionNameWithBindingText = function() return "Manage city" end
env.GetActionDescriptionIfDistinct = function() return "" end
local calls = 0
env.CityActionMap = { { IsEnabled = function() return true end,
    helper = function() calls = calls + 1; mode = 3 end } }
assert(load(section(city, "local CITY_ACTION_LIST_ID", "function BuildCityActionData") ..
    section(city, "local function MakeCityActionMenuItem", "function OpenCityActionList"),
    "city action lifecycle", "t", env))()
local before = mapFocus
local list = env.BuildCityActionList()
env.CityActionList = list
mgr:Push(list, 100)
list.Children[1]:Emit("activate")
list.Children[1]:Emit("activate")
update()
check(calls == 1 and mgr:GetTop() == list, "Manage city awaits its widget once")
changed(0, 3)
check(not env.CityActionList and mgr:GetTop():GetId() == "mode3", "city management takes focus")
check(mapFocus == before, "no map focus before city management")
print("Unit browser: " .. assertions .. " assertions passed")
