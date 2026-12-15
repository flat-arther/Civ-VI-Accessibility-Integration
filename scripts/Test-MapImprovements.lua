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
PlayerStateManager = { Init = function() end }
PlayerManager = { GetAlive = function() return {} end }
Cities = { GetCityInPlot = function() end }
CAIText = { AppendIfNonEmpty = function(list, value) list[#list + 1] = value end }
local file = assert(io.open("src/UI/inGame/RevealAnnouncements_CAI.lua"))
local source = file:read("*a")
file:close()
local collect = assert(load(source .. "\nreturn CollectRevealPayload"))()
local state = {
    firstRevealPlots = { [0] = true }, nowVisiblePlots = { [0] = true },
    previousVisibleUnits = {}, specialImprovementKinds = {},
}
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
print("Map improvement checks passed")
