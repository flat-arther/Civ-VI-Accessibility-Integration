local function none() return -1 end
local function no() return false end
local function yes() return true end
local function zero() return 0 end
local plot = {
    GetIndex = zero, GetX = zero, GetY = zero, GetOwner = none,
    IsNationalPark = yes, GetNationalParkName = function() return "River National Park" end,
    IsRoute = yes, GetRouteType = zero, GetImprovementType = none,
    IsNaturalWonder = no, IsCity = no, IsInternalOnlyDistrict = no,
    GetDistrictType = none, GetResourceType = none,
}
Map = { GetPlotByIndex = function() return plot end }
GameInfo = {
    Routes = { [0] = { Name = "Road" } },
    Improvements = {
        [0] = { Name = "Outpost", BarbarianCamp = true, ImprovementType = "IMPROVEMENT_BARBARIAN_CAMP" },
        [1] = { Name = "Village", Goody = true, ImprovementType = "IMPROVEMENT_GOODY_HUT" },
    },
}
PlayersVisibility = { [0] = { IsVisible = yes, IsRevealed = yes } }
PlayerTypes = { OBSERVER = -1 }
GetWorldBuilderRevealGate = no
CAIWorldScanner = { RegisterCategoryDefinition = function() end }
dofile("src/UI/inGame/WorldScanner/WorldScannerCategoryUtils.lua")
dofile("src/UI/inGame/WorldScanner/WorldScannerCategory_improvements.lua")
DirectionTypes = {
    DIRECTION_NORTHEAST = 10, DIRECTION_EAST = 1, DIRECTION_SOUTHEAST = 11,
    DIRECTION_SOUTHWEST = -10, DIRECTION_WEST = -1, DIRECTION_NORTHWEST = -11,
}
dofile("src/UI/inGame/WorldScanner/WorldScannerZoneUtils.lua")
local plots = { [0] = plot }
for i = 1, 4 do
    local function index() return i end
    plots[i] = setmetatable({ GetIndex = index, GetX = index, IsRoute = no }, { __index = plot })
end
plots[4].GetNationalParkName = function() return "Hill National Park" end
Map.GetPlotByIndex = function(i) return plots[i] end
Map.GetAdjacentPlot = function(x, _, direction) return plots[x + direction] end
Map.GetPlotDistance = function(x, _, other) return math.abs(x - other) end
Locale = { Lookup = function(key, value) return value or key end }
local items, context = {}, { ObserverID = 0, SortOriginX = 3, SortOriginY = 0 }
local function collectItem(item) items[#items + 1] = item; items[item.Id] = item end
local category = CAIWorldScannerCategory_Improvements
category.BeginExtract()
for i = 0, 4 do category.PlotExtract(i, plots[i], context, collectItem) end
category.EndExtract(context, collectItem)
local park = items["nationalPark:0"]
assert(#items == 3 and items["route:0"] and items["nationalPark:4"])
assert(park.LabelKey == "River National Park" and park.SubCategoryId == "neutral")
assert(#park.ZonePlotIndices == 4 and park.GroupId == "nationalPark")
local resolve = CAIWorldScannerZoneUtils.ResolveItemTarget
assert(resolve(park, context, true) == 3)
plots[3].IsNationalPark = no
assert(resolve(park, context, true) == 2 and #park.ZonePlotIndices == 3)
plot.IsNationalPark = no

include = function() end
Events = {}
dofile("src/UI/inGame/PlayerStateManager_CAI.lua")
Game = { GetLocalPlayer = zero }
Map.GetPlot = Map.GetPlotByIndex
PlayerManager = { GetAlive = function() return {} end }
Cities = { GetCityInPlot = function() end }
CAIText = { AppendIfNonEmpty = function(list, value) list[#list + 1] = value end }
local file = assert(io.open("src/UI/inGame/RevealAnnouncements_CAI.lua"))
local source = file:read("*a")
file:close()
local collect, removed, endTurn, startTurn = assert(load(source .. [[

return CollectRevealPayload, OnImprovementRemovedFromMap, OnLocalPlayerTurnEnd, ResyncTurnStartSnapshots
]]))()
local state = RevealAnnouncements_CAI.GetStateForPlayer(0)
state.firstRevealPlots[0] = true
state.nowVisiblePlots[0] = true
plot.GetImprovementType = zero
local payload = collect(0, state)
assert(#payload.RevealSections == 1 and payload.RevealSections[1] == "Outpost")
state.firstRevealPlots = {}
assert(#collect(0, state).RevealSections == 0)
plot.GetImprovementType = none
assert(#collect(0, state).GoneSections == 1)
state.firstRevealPlots[0] = true
plot.GetImprovementType = function() return 1 end
assert(#collect(0, state).RevealSections == 0)
state.firstRevealPlots = {}
for kind = 0, 1 do
    for _, visible in ipairs({ true, false }) do
        plot.GetImprovementType = function() return kind end
        collect(0, state)
        state.nowVisiblePlots = {}
        plot.GetImprovementType = none
        PlayersVisibility[0].IsVisible = visible and yes or no
        removed(0, 0, -1)
        PlayersVisibility[0].IsVisible = yes
        state.nowVisiblePlots[0] = true
        assert(#collect(0, state).GoneSections == (visible and 0 or 1))
        assert(#collect(0, state).GoneSections == 0)
    end
end

-- End the turn before the movement debounce expires.
LogMessage = function() end
state.initialized = true
for _, enabled in ipairs({ true, false }) do
    local lines = {}
    LuaEvents = { CAIAppendToMessageBuffer = function(line, category)
        assert(category == "reveal")
        lines[#lines + 1] = line
    end }
    CAISettings = { GetBool = function(key)
        return key == "AnnounceVisibilityChangesTurnStart"
            or (key == "AnnounceVisibilityChangesWhileMoving" and enabled)
    end }
    state.firstRevealPlots[0] = true
    state.nowVisiblePlots[0] = true
    state.lastEventTime = 1
    endTurn()
    assert(#lines == (enabled and 1 or 0), "Turn end must respect movement speech")
    assert(state.lastEventTime == nil and not next(state.firstRevealPlots) and not next(state.nowVisiblePlots))
    startTurn()
    assert(#lines == (enabled and 1 or 0), "Movement discoveries leaked into turn start")
end
print("Map improvement checks passed")
