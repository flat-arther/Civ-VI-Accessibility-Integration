local function noop() end
local function emptyRows() return noop end
local function four() return 4 end
include = noop
Events = { LocalPlayerTurnBegin = { Add = noop } }
Game = { GetLocalPlayer = function() return -1 end }
GameInfo = {
    ModifierArguments = emptyRows, UnitAbilityModifiers = emptyRows, UnitPromotionModifiers = emptyRows,
    Units = {}, Terrains = {},
    Routes = {
        ancient = { MovementCost = 1, SupportsBridges = false },
        industrial = { MovementCost = 0.75, SupportsBridges = true },
        modern = { MovementCost = 0.5, SupportsBridges = true },
    },
}
local unit = {
    GetAbility = function() return { GetAbilities = noop } end,
    GetExperience = function() return { GetPromotions = noop } end,
    GetFormationUnitCount = function() return 1 end,
    GetMovementMovesRemaining = four, GetMaxMoves = four, GetType = four,
}
local plots
Map = { GetPlotByIndex = function(id) return plots[id] end }
dofile("src/UI/inGame/MovementCost_CAI.lua")

local function plot(route, city, pillaged)
    return {
        IsCity = function() return city == true end,
        IsRoute = function() return route ~= nil end,
        IsRoutePillaged = function() return pillaged == true end,
        GetRouteType = function() return route or -1 end,
        IsWater = function() return false end,
        IsRiverCrossingToPlot = function(self) return self.river end,
        GetMovementCost = function() return 2 end,
        GetTerrainType = four, GetFeatureType = function() return -1 end,
    }
end

local function check(label, expected, river, ...)
    plots = { ... }
    local path = { hasPath = true, plots = {}, turns = {} }
    for i, tile in ipairs(plots) do
        tile.river = river
        tile.GetIndex = function() return i end
        path.plots[i], path.turns[i] = i, 1
    end
    local cost = MovementCost_CAI.Calculate(unit, path)
    assert(cost.total == expected and cost.remaining == 4 - expected,
        label .. ": cost " .. cost.total .. ", remaining " .. cost.remaining)
end

local city, road = plot(nil, true), plot("modern")
check("enter city", 0.5, false, road, city)
check("leave city", 0.5, false, city, road)
check("through city", 1.25, false, road, city, plot("industrial"))
check("bridge", 0.5, true, road, city)
check("no bridge", 4, true, city, plot("ancient"))
check("explicit city route", 0.75, false, road, plot("industrial", true))
check("pillaged city route", 2, false, plot("modern", true, true), road)
check("pillaged road", 2, false, plot("modern", false, true), city)
check("no connecting road", 2, false, plot(), city)
check("ordinary road end", 2, false, road, plot())
print("Movement cost tests passed")
