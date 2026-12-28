-- Exercise the production collector and the existing UnitPanel combat clauses.
local checks = 0
local function check(value, message) checks = checks + 1; assert(value, message) end
local function read(path) local f = assert(io.open(path, "rb")); local s = f:read("a"); f:close(); return s end
local rows = {}
for tag, value in read("src/Text/en_US/cai_text_ui.xml"):gmatch('<Row Tag="([^"]+)"[^>]*>%s*<Text>(.-)</Text>%s*</Row>') do rows[tag] = value end
Locale = { Lookup = function(tag, ...)
    local args = { ... }
    local text = rows[tag] or tag
    text = text:gsub("{(%d+)_[^{}]-: plural 1%?([^;]+); other%?([^;]+);}", function(i, one, many)
        return args[tonumber(i)] == 1 and one or many
    end)
    return (text:gsub("{(%d+)_[^{}]+}", function(i) return tostring(assert(args[tonumber(i)], tag)) end))
end }
Locale.Compare = function(left, right) return left == right and 0 or left < right and -1 or 1 end
CAIText = {
    AppendIfNonEmpty = function(t, value) if value ~= nil and value ~= "" then t[#t + 1] = value end end,
    JoinLines = function(t, separator) return table.concat(t, separator) end,
}
CAILogging = { ShouldLog = function() return false end }
local function event()
    local handlers = {}
    return { Add = function(fn) handlers[#handlers + 1] = fn end,
        fire = function(...) for _, fn in ipairs(handlers) do fn(...) end end }
end
Events = setmetatable({}, { __index = function(t, k) local e = event(); rawset(t, k, e); return e end })
dofile("docs/civ6 ide helpers/Enums/GameCore.lua")
dofile("docs/civ6 ide helpers/Enums/OtherEnums.lua")
local C = CombatResultParameters
local BARBARIANS = 63
local observer, unowned = 0, true
local units, cities, districts, plots, output = {}, {}, {}, {}, {}
local function key(owner, id) return owner .. ":" .. id end
local visibility = { IsVisible = function(_, x) return plots[x] ~= nil and not plots[x].hidden end,
    IsRevealed = function(_, x) return plots[x] ~= nil and plots[x].revealed ~= false end,
    IsUnitVisible = function(_, u) return not u.invisible end }
PlayersVisibility = { [0] = visibility, [1] = visibility }
PlayerVisibilityManager = { GetPlayerVisibility = function() return visibility end }
Game = { GetLocalPlayer = function() return observer end,
    GetFalloutManager = function() return { GetFalloutTurnsRemaining = function(_, i) return plots[i].fallout or 0 end } end }
GameInfo = { WMDs = { [0] = { Name = "Nuclear Device", BlastRadius = 1, AffectUnits = true },
    [1] = { Name = "Thermonuclear Device", BlastRadius = 2, AffectUnits = true } },
    Districts = { [0] = { Name = "City Center", CityCenter = true }, [1] = { Name = "Campus" } },
    Improvements = { [0] = { Name = "Farm" } }, Terrains = { [0] = { Name = "Grassland" } } }
MapLayers = { ANY = 0 }
Map = {
    GetPlot = function(x) return plots[x] end, GetPlotByIndex = function(i) return plots[i] end,
    GetPlotCount = function() return 6 end,
    GetAdjacentPlot = function(x, y, direction) return plots[x + (direction % 2 == 0 and 1 or -1)] end,
    GetPlotDistance = function(x, y, tx, ty) return math.abs(x - tx) end,
}
Units = { GetUnitsInPlotLayerID = function(x)
    local result = {}; for _, u in pairs(units) do if u.x == x then result[#result + 1] = u end end; return result
end }
UnitManager = { GetUnit = function(owner, id) return units[key(owner, id)] end }
CityManager = { GetCity = function(owner, id) return cities[key(owner, id)] end,
    GetCityAt = function(x) for _, c in pairs(cities) do if c.x == x then return c end end end }
Players = setmetatable({}, { __index = function(_, owner) return { IsBarbarian = function() return owner == BARBARIANS end, GetDistricts = function()
    return { FindID = function(_, id) return districts[key(owner, id)] end,
        Members = function()
            local list = {}
            for idKey, district in pairs(districts) do
                if idKey:match("^(%d+):") == tostring(owner) then list[#list + 1] = district end
            end
            return ipairs(list)
        end }
end } end })
PlayerManager = { GetAlive = function() return { Players[0], Players[1] } end }
GetPlayerOwnershipPrefix = function(owner) return owner == 0 and "Roman" or owner == 1 and "German" or nil end
FormatOwnedName = function(owner, name) return owner ~= nil and owner .. " " .. name or name end
FormatOwnedUnitDisplayName = function(u) return FormatOwnedName(GetPlayerOwnershipPrefix(u:GetOwner()), u:GetName()) end
CAISettings = { GetBool = function() return unowned end }
LuaEvents = { CAIAppendToMessageBuffer = function(text, category, location)
    output[#output + 1] = { text = text, category = category, location = location }
end }
local source = read("src/UI/inGame/UnitPanel_CAI.lua")
local first = assert(source:find("local function GetLocalPlayerVisibility()", 1, true))
local last = assert(source:find("local function GetUnitInfoCombatPreview()", first, true))
local format = assert(load(source:sub(first, last - 1) .. [[
return { IsNuclear = IsWMDCombatResult,
    Visible = function(r) return IsCombatVisibleToLocalPlayer(r, not CAISettings.GetBool("AnnounceUnownedCombatResults")) end,
    Name = ResolveCombatComponentName, Damage = BuildCombatDamageClause, DamageValue = GetCombatDamageValue,
    Support = BuildCombatSupportClause, Killed = IsCombatComponentKilled, SameComponent = AreCombatComponentIdsEqual,
    WallDamage = GetCombatWallDamageValue, SpeakWalls = ShouldSpeakCombatWallDamage, WallsDestroyed = DidCombatWallsGetDestroyed,
    IsCity = function(d) return IsCombatCityTarget(d, nil) end, Ordinary = BuildCombatResultText }
]], "UnitPanel combat functions"))()
dofile("src/UI/inGame/CAINuclearCombatResults.lua")
local collector = CAINuclearCombatResults.New(format)
local function unit(owner, id, x, name)
    local u = { owner = owner, id = id, x = x, name = name }
    function u:GetOwner() return self.owner end
    function u:GetID() return self.id end
    function u:GetX() return self.x end
    function u:GetY() return 0 end
    function u:GetName() return self.name end
    function u:GetUnitType() return 0 end
    function u:GetMilitaryFormation() return 0 end
    units[key(owner, id)] = u
    return u
end
local function setup()
    units, cities, districts, plots, output = {}, {}, {}, {}, {}
    observer, unowned = 0, true
    for i = 0, 5 do
        local p = { x = i, improvement = -1, district = -1, owner = 1, pillaged = false }
        function p:GetIndex() return self.x end
        function p:GetX() return self.x end
        function p:GetY() return 0 end
        function p:GetOwner() return self.owner end
        function p:IsOwned() return self.owner >= 0 end
        function p:GetImprovementType() return self.improvement end
        function p:GetDistrictType() return self.district end
        function p:GetTerrainType() return 0 end
        function p:IsImprovementPillaged() return self.pillaged end
        plots[i] = p
    end
    local city = { population = 12, x = 2 }
    function city:GetOwner() return 1 end
    function city:GetID() return 10 end
    function city:GetX() return self.x end
    function city:GetY() return 0 end
    function city:GetName() return "Berlin" end
    function city:GetPopulation() return self.population end
    cities["1:10"] = city
    local district = { kind = 0, x = 2 }
    function district:GetCity() return city end
    function district:GetType() return self.kind end
    function district:GetID() return 20 end
    function district:GetDamage(defense) return defense == DefenseTypes.DISTRICT_OUTER and (self.walls or 0) or (self.damage or 0) end
    function district:GetX() return self.x end
    function district:GetY() return 0 end
    function district:GetMaxDamage(defense) return defense == DefenseTypes.DISTRICT_OUTER and 100 or 200 end
    districts["1:20"] = district
    plots[2].district = 0
    plots[1].improvement, plots[3].improvement = 0, 0
    unit(0, 1, 0, "Bomber")
    unit(1, 2, 2, "Infantry")
    unit(1, 3, 3, "Machine Gun")
    unit(1, 4, 5, "Fighter")
    collector.Reset()
end
local function component(owner, id, kind, damage, final, max)
    return { [C.ID] = { player = owner, id = id, type = kind }, [C.DAMAGE_TO] = damage or 0,
        [C.FINAL_DAMAGE_TO] = final or damage or 0, [C.MAX_HIT_POINTS] = max or 100 }
end
local function combat(x, status)
    return { [C.WMD_TYPE] = 0, [C.WMD_STATUS] = status or WMDStatus.WMD_OK,
        [C.LOCATION] = { x = x, y = 0 }, [C.ATTACKER] = component(0, 1, ComponentType.UNIT) }
end
local function has(text) return #output > 0 and output[#output].text:find(text, 1, true) ~= nil end
setup()
local result = combat(2)
result[C.DEFENDER] = component(1, 20, ComponentType.DISTRICT, 200, 200, 200)
result[C.DEFENDER][C.DEFENSE_DAMAGE_TO] = 100
result[C.DEFENDER][C.FINAL_DEFENSE_DAMAGE_TO] = 100
result[C.DEFENDER][C.MAX_DEFENSE_HIT_POINTS] = 100
collector.Combat(result)
collector.DistrictDamage(1, 20, DefenseTypes.DISTRICT_GARRISON, 200, 0)
collector.DistrictDamage(1, 20, DefenseTypes.DISTRICT_OUTER, 100, 0)
collector.UnitKilled(1, 2, 0, 1)
units["1:2"] = nil
collector.UnitRemoved(1, 2)
collector.UnitDamage(1, 3, 100, 0)
collector.UnitRemoved(1, 3)
units["1:3"] = nil
cities["1:10"].population = 4
collector.Population(1, 10, 4)
collector.Improvement(1, 0, 0, 1, -1, true)
collector.Improvement(1, 0, 0, 1, -1, true)
collector.DistrictPillaged(1, 21, 10, 3, 0, 1, 100, true)
collector.DistrictPillaged(1, 21, 10, 3, 0, 1, 100, true)
plots[1].fallout, plots[2].fallout, plots[3].fallout = 10, 10, 10
Events.WMDFalloutChanged.fire()
collector.Detonated(2, 0, 0, 0)
collector.Flush()
check(#output == 1, "one summary for the whole strike")
check(has("Roman Bomber, Nuclear Device vs Berlin."), "city intro uses vs")
for _, text in ipairs({ "Killed units: German Infantry, German Machine Gun", "Berlin lost 8 population",
    "Pillaged districts: Campus", "Pillaged improvements: Farm", "3 tiles contaminated with fallout" }) do check(has(text), text) end
check(not has("captured"), "nuclear damage never captures a city")
check(not has(" remain"), "population line omits the remaining population")
local _, damageCopies = output[1].text:gsub("Berlin took 200", "")
check(damageCopies == 0 and not has("walls took") and not has("walls destroyed"), "component and district events have no damage or wall readouts")
check(output[1].category == "combat" and output[1].location.x == 2, "existing message history and location metadata")
collector.Flush(); check(#output == 1, "no replay on later publish")

setup()
collector.Detonated(1, 0, 0, 0); collector.Flush()
check(has("Roman Nuclear Device vs German Farm."), "improvement target without launcher payload")
check(not has("Pillaged "), "existing/current state is not assumed to be a new pillage")
setup()
collector.Detonated(3, 0, 0, 0); collector.Flush()
check(has("vs German Machine Gun."), "unit target")
setup()
collector.Detonated(4, 0, 0, 0); collector.Flush()
check(has("vs Grassland."), "empty plot uses terrain without coordinates")

setup()
result = combat(2, WMDStatus.WMD_FAIL_ATTACKER_LOW_HEALTH)
result[C.ATTACKER][C.DAMAGE_TO] = 80
result[C.INTERCEPTOR] = component(1, 4, ComponentType.UNIT, 80)
collector.Combat(result); collector.Flush()
check(not has("Roman Bomber took") and has("intercepted by German Fighter") and not has("for 80"), "nuclear interception names defense without unit damage amounts")
check(has("nuclear attack failed") and not has("Pillaged "), "failed strike has no blast totals")
setup()
result = combat(2)
result[C.ANTI_AIR] = component(1, 4, ComponentType.UNIT)
collector.Combat(result); collector.Detonated(2, 0, 0, 0); collector.Flush()
check(has("anti-air from German Fighter"), "zero-damage defense wording")

setup()
unowned = false
collector.Detonated(2, 0, 1, 0); collector.Flush()
check(#output == 0, "unowned setting suppresses visible foreign-only strike")
collector.Detonated(0, 0, 1, 0); collector.UnitDamage(0, 1, 30, 0); collector.Flush()
check(#output == 1 and not has("Roman Bomber took"), "own blast victim qualifies without unit damage speech")
setup()
plots[2].hidden = true; collector.ObservePlot(2, 0)
collector.Detonated(2, 0, 1, 0); collector.Flush()
check(#output == 0, "hidden foreign strike withheld")
plots[2].revealed = false
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(has("vs Unexplored.") and not has("Berlin"), "unrevealed target says unexplored")

setup()
collector.Improvement(1, 0, 0, 1, -1, true)
collector.Flush()
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(not has("Pillaged "), "earlier batch changes never attach to later strike")
setup()
collector.Improvement(3, 0, 0, 1, -1, true)
collector.Detonated(2, 0, 0, 0); collector.Detonated(4, 0, 0, 0); collector.Flush()
check(#output == 2 and not has("Pillaged ") and not output[1].text:find("Pillaged ", 1, true), "overlap does not guess effect attribution")
setup()
collector.Combat({ [C.LOCATION] = { x = 1, y = 0 } })
collector.Improvement(1, 0, 0, 1, -1, true)
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(not has("Pillaged "), "ordinary combat at a changed location prevents nuclear attribution")
setup()
collector.UnitRemoved(1, 2); collector.Flush()
check(#output == 0, "removal alone never produces a death announcement")
setup()
collector.Detonated(2, 0, 0, 0); observer = 1; collector.Reset(); collector.Flush()
check(#output == 0, "local-player change clears pending nuclear state")

setup()
local ordinary = combat(2); ordinary[C.WMD_TYPE], ordinary[C.WMD_STATUS] = nil, nil
ordinary[C.DEFENDER] = component(1, 2, ComponentType.UNIT, 30)
local text = format.Ordinary(ordinary)
check(text:find("Roman Bomber versus German Infantry.", 1, true) ~= nil, "ordinary combat intro unchanged")
check(text:find("German Infantry took 30", 1, true) ~= nil, "ordinary damage unchanged")
check(format.Ordinary(combat(2)) == nil, "ordinary formatter still excludes nuclear results")

-- A city at zero health is taken only by a unit that walks in.
local function assault(owner, advances, capital, final)
    setup()
    local city = cities["1:10"]
    function city:IsCapital() return capital == true end
    function city:IsOriginalCapital() return capital == true end
    local fight = combat(city.x)
    fight[C.WMD_TYPE], fight[C.WMD_STATUS] = nil, nil
    fight[C.ATTACKER] = component(owner, 1, ComponentType.UNIT)
    fight[C.DEFENDER] = component(1, 20, ComponentType.DISTRICT, 40, final or 230, 200)
    fight[C.ATTACKER_ADVANCES], fight[C.DEFENDER_CAPTURED] = advances, false
    local words = format.Ordinary(fight)
    check(not words:find("killed", 1, true), "a city is never killed")
    return words:find("captured", 1, true) ~= nil
end
check(not assault(0, false), "a ranged attack never captures a city")
check(assault(0, true), "a unit that walks in captures a city")
check(assault(0, true, true), "a civilization can capture a capital")
check(not assault(0, true, false, 150), "a city with health left is not captured")
check(not assault(BARBARIANS, true, true), "barbarians never capture a capital")
check(not assault(BARBARIANS, false, false), "barbarian archers never capture a city")
check(assault(BARBARIANS, true, false), "barbarians can capture another city")

setup()
plots[4].district = 1
collector.Detonated(4, 0, 0, 0); collector.Flush()
check(has("vs German Campus."), "district target")
setup()
plots[1].pillaged, plots[1].fallout = true, 8
collector.Reset()
collector.Improvement(1, 0, 0, 1, -1, true)
Events.WMDFalloutChanged.fire()
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(not has("improvement") and not has("contaminated"), "preexisting pillage and fallout excluded")
setup()
collector.UnitRemoved(1, 2) -- Still present: removal/addition/visibility churn is not a death.
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(not has("Killed units:"), "a surviving/re-added unit is not killed")
setup()
collector.UnitRemoved(1, 4); units["1:4"] = nil
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(not has("Killed units:"), "removal outside blast excluded")
setup()
collector.UnitDamage(1, 4, 30, 0)
collector.Detonated(3, 0, 0, 1); collector.Flush()
check(has("Thermonuclear Device") and not has("German Fighter took"), "thermonuclear strike omits surviving-unit damage")
setup()
result = combat(2); result[C.WMD_TYPE] = nil
collector.Combat(result); collector.Detonated(2, 0, 0, 0); collector.Flush()
check(#output == 1 and has("Nuclear Device"), "missing combat weapon type can pair uniquely with detonation")
setup()
collector.Combat(combat(2)); collector.Combat(combat(2))
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(#output == 1, "ambiguous combat payloads do not replay beside detonation")
setup()
plots[3].hidden = true; collector.ObservePlot(3, 0)
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(not has("partial results"), "hidden blast perimeter adds no unsolicited partial-results wording")
check(not has("Machine Gun"), "hidden unit identity not disclosed")
setup()
collector.Combat({ [C.LOCATION] = { x = 5, y = 0 }, [C.ATTACKER] = component(1, 2, ComponentType.UNIT, 30) })
collector.UnitDamage(1, 2, 30, 0)
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(not has("Infantry took"), "ordinary attacking participant excluded even when target is outside blast")
setup()
result = combat(2)
result[C.DEFENDER] = component(1, 10, ComponentType.CITY, 200, 200, 200)
collector.Combat(result); collector.DistrictDamage(1, 20, DefenseTypes.DISTRICT_GARRISON, 200, 0)
collector.Detonated(2, 0, 0, 0); collector.Flush()
local _, cityCopies = output[1].text:gsub("Berlin took 200", "")
check(cityCopies == 0 and not has("captured"), "CITY and city-center DISTRICT component ids produce neither damage nor capture readouts")
setup()
result = combat(3)
result[C.DEFENDER] = component(1, 3, ComponentType.UNIT, 50, 50)
collector.Combat(result); collector.UnitKilled(1, 3, 0, 1)
units["1:3"] = nil
collector.Detonated(3, 0, 0, 0); collector.Flush()
check(has("Killed units: German Machine Gun"), "death event supplements incomplete component health")
setup()
result = combat(2, WMDStatus.WMD_FAIL_ATTACKER_LOW_HEALTH)
result[C.ATTACKER][C.DAMAGE_TO], result[C.ATTACKER][C.FINAL_DAMAGE_TO] = 100, 100
collector.Combat(result); collector.Flush()
check(has("Killed units: Roman Bomber") and has("nuclear attack failed"), "destroyed launcher on failed strike")
setup()
result = combat(2, 12345)
collector.Combat(result); collector.Flush()
check(not has("failed") and not has("succeeded"), "unknown status does not invent success or failure")
setup()
result = combat(2)
collector.Combat(result); collector.Flush()
check(#output == 0, "successful launch waits for detonation instead of speaking early")
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(#output == 1 and has("Roman Bomber, Nuclear Device vs Berlin."), "later detonation retains launcher and target")
setup()
units["1:3"].invisible = true
collector.Detonated(3, 0, 0, 0); collector.Flush()
check(not has("Machine Gun"), "live invisible unit cannot fall back to an earlier visible identity")

-- Reproduce the real dump shape and the observed separate publish batches.
setup()
plots[2].hidden = true -- Revealed city, without current line of sight.
collector.ObservePlot(2, 0)
result = combat(2)
result[C.COMBAT_TYPE] = CombatTypes.AIR
result[C.DEFENDER] = component(-1, -1, 0, 0, 0, 0)
result[C.DAMAGE_MEMBER_COUNT] = 0
collector.Combat(result)
collector.Flush()
collector.Flush() -- Ordinary publish boundaries while the strike animates.
check(#output == 0, "real nuclear payload does not announce before detonation")
districts["1:20"].damage, districts["1:20"].walls = 200, 100
cities["1:10"].population = 4
collector.Detonated(2, 0, 0, 0)
collector.Flush()
check(#output == 1 and has("Roman Bomber, Nuclear Device vs Berlin."), "revealed city name survives the launch/detonation gap")
check(not has("Berlin took") and not has("Berlin walls"), "split-batch city strike has no damage or wall readouts")
check(has("Berlin lost 8 population"), "snapshot population loss survives current-visibility baseline removal")
check(not has("partial results") and not has("vs plot"), "no unsolicited partial label or generic target for a known city")
check(not has("Roman Bomber took") and not has("Roman Bomber unharmed"), "no launcher damage or unharmed clause")
collector.Flush(); check(#output == 1, "completed split-batch strike does not replay")

setup()
plots[2].hidden = true; collector.ObservePlot(2, 0)
result = combat(2)
result[C.DEFENDER] = component(-1, -1, 0, 0, 0, 0)
collector.Combat(result); collector.Flush()
districts["1:20"].damage = 200
collector.DistrictDamage(1, 20, DefenseTypes.DISTRICT_GARRISON, 200, 0)
collector.Flush() -- Damage can be published before WMDDetonated too.
check(#output == 0, "intermediate damage publish remains pending")
collector.Detonated(2, 0, 0, 0); collector.Flush()
local _, copies = output[1].text:gsub("Berlin took 200", "")
check(copies == 0, "own-strike damage events qualify participation without numeric speech")

setup()
result = combat(1) -- Farm at center, city on an adjacent blast tile.
collector.Combat(result); collector.Flush()
districts["1:20"].damage = 150
collector.Detonated(1, 0, 0, 0); collector.Flush()
check(has("vs German Farm.") and not has("Berlin took"), "city outside the blast center adds no numeric damage speech")

setup()
result = combat(2)
collector.Combat(result); collector.Flush()
Events.LocalPlayerTurnEnd.fire()
check(#collector.combats == 0 and next(collector.contexts) == nil, "turn end clears unmatched launch context")

setup()
collector.UnitDamage(1, 2, 200, 0)
collector.UnitKilled(1, 2, 0, 1); units["1:2"] = nil
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(has("Killed units: German Infantry") and not has("German Infantry took"), "lethal unit hit says killed without damage amount")

setup()
GameInfo.Districts[2] = { Name = "Harbor" }
GameInfo.Improvements[1] = { Name = "Mine" }
result = combat(2); result[C.WMD_TYPE] = 1
collector.Combat(result); collector.Flush()
collector.DistrictPillaged(1, 22, 10, 3, 0, 2, 100, true)
collector.DistrictPillaged(1, 21, 10, 1, 0, 1, 100, true)
collector.DistrictPillaged(1, 21, 10, 1, 0, 1, 100, true)
collector.DistrictPillaged(1, 23, 10, 1, 0, 1, 100, true)
collector.Improvement(3, 0, 1, 1, -1, true)
collector.Improvement(1, 0, 0, 1, -1, true)
collector.Improvement(0, 0, 0, 1, -1, true)
collector.Detonated(2, 0, 0, 1); collector.Flush()
check(has("Pillaged districts: 2 Campus, Harbor"), "district list counts distinct objects and sorts by localized name")
check(has("Pillaged improvements: 2 Farm, Mine"), "improvement list counts repeats like reveal announcements")
local _, districtListCopies = output[1].text:gsub("Pillaged districts:", "")
check(districtListCopies == 1 and not has("3 Campus") and not has("Campus, Campus") and not has("Farm, Farm"), "duplicate native event does not inflate the count or repeat list names")
check(output[1].text:find("Pillaged districts:", 1, true) < output[1].text:find("Pillaged improvements:", 1, true), "district list precedes improvement list")

setup()
collector.Improvement(3, 0, 1, 1, -1, true)
GameInfo.Improvements[1].Name = "Quarry"
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(has("Pillaged improvements: Quarry"), "pillage name is resolved live instead of cached at event time")
check(not has("Pillaged districts:"), "empty category is omitted")
GameInfo.Improvements[1].Name = "Mine"

setup()
collector.Detonated(2, 0, 0, 0); collector.DistrictDamage(1, 20, DefenseTypes.DISTRICT_GARRISON, 200, 0)
collector.DistrictDamage(1, 20, DefenseTypes.DISTRICT_OUTER, 100, 0); collector.Flush()
check(not has("Pillaged districts:") and not has("took") and not has("walls destroyed"), "district damage alone neither reads damage nor claims pillaging")

setup()
for x = 1, 3 do plots[x].hidden = true; collector.ObservePlot(x, 0) end
result = combat(2)
collector.Combat(result); collector.Flush()
for x = 1, 3 do plots[x].fallout = 10 end
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(has("3 tiles contaminated with fallout"), "own fogged strike retains revealed fallout baselines without a generic change notification")
check(#output == 1 and has("vs Berlin."), "fallout joins the retained city strike summary")
Events.WMDFalloutChanged.fire(); collector.Flush()
check(#output == 1, "late generic fallout notification does not replay the strike")

setup()
plots[1].fallout = 8
collector.Combat(combat(2)); collector.Flush()
plots[2].fallout = 10
Events.WMDFalloutChanged.fire()
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(has("1 tile contaminated with fallout") and not has("2 tiles"), "strike snapshot excludes preexisting fallout and deduplicates generic notification")

setup()
plots[3].hidden, plots[3].revealed = true, false
collector.ObservePlot(3, 0)
collector.Combat(combat(2)); collector.Flush()
plots[3].fallout = 10
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(not has("contaminated with fallout"), "unrevealed tile without a known baseline is not invented as a new contamination")

setup()
unit(1, 5, 1, "Infantry"); collector.ObserveUnit(1, 5)
result = combat(2)
result[C.DEFENDER] = component(1, 2, ComponentType.UNIT, 100, 100)
collector.Combat(result); collector.Flush()
for _, id in ipairs({ 2, 5, 3 }) do
    collector.UnitKilled(1, id, 0, 1)
    collector.UnitRemoved(1, id)
    units[key(1, id)] = nil
end
collector.UnitKilled(1, 5, 0, 1)
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(has("Killed units: 2 German Infantry, German Machine Gun"), "casualties group repeated display names like pillage and reveal lists")
local _, killedHeadings = output[1].text:gsub("Killed units:", "")
check(killedHeadings == 1 and not has("3 German Infantry"), "component, death and removal records count each unit only once")
check(not has("Infantry killed") and not has("Machine Gun killed"), "grouped casualties replace repeated killed clauses")
setup()
collector.Detonated(2, 0, 0, 0); collector.Flush()
check(not has("Killed units:"), "empty casualty heading is omitted")
setup()
plots[4].hidden = true; collector.ObservePlot(4, 0)
collector.Detonated(4, 0, 0, 0); collector.Flush()
check(has("vs Grassland.") and not has("Unexplored"), "revealed terrain remains known without current line of sight")
setup()
GameInfo.Improvements[2] = { Name = "Plantation" }
plots[1].hidden, plots[1].improvement = true, 2
collector.ObservePlot(1, 0)
collector.Combat(combat(1)); collector.Flush()
collector.Detonated(1, 0, 0, 0); collector.Flush()
check(has("vs German Plantation.") and not has("Unexplored"), "revealed plantation under fog is named after the launch/detonation gap")
setup()
plots[4].hidden, plots[4].district = true, 1
collector.ObservePlot(4, 0)
collector.Detonated(4, 0, 0, 0); collector.Flush()
check(has("vs German Campus.") and not has("Unexplored"), "revealed district remains known under fog")
setup()
plots[3].hidden = true
collector.Detonated(3, 0, 0, 0); collector.Flush()
check(not has("Machine Gun"), "revealed terrain does not expose a foreign unit without current visibility")

-- Capture the raw event without depending on any nuclear interpretation.
local dumpStart = assert(source:find("local combatPayloadDump =", 1, true))
local dumpEnd = assert(source:find("local nuclearResults =", dumpStart, true))
local payloadDump = assert(load(source:sub(dumpStart, dumpEnd - 1) .. "\nreturn combatPayloadDump"))()
local logs, logging = {}, true
CAILogging.ShouldLog = function() return logging end
LogMessage = function(line) logs[#logs + 1] = line end
local shared = { unknown = "line one\nline two", [7] = false }
local payload = { [C.ATTACKER] = { [C.ID] = { player = 0, id = 1, type = ComponentType.UNIT } },
    [C.DAMAGE_MEMBERS] = { shared, shared }, [987654321] = "unrecognized field" }
payload.self = payload
payloadDump.Write(payload)
local dumpText = table.concat(logs, "\n")
check(dumpText:find("CombatPayload #1 BEGIN Events.Combat", 1, true) ~= nil, "raw dump has event boundary and sequence")
check(dumpText:find("[" .. C.ATTACKER .. " (ATTACKER)]", 1, true) ~= nil, "known hashes retain raw numeric key and enum name")
check(dumpText:find('[987654321] = "unrecognized field" <string>', 1, true) ~= nil, "unknown fields are not filtered")
check(dumpText:find("[7] = false <boolean>", 1, true) ~= nil, "nested array content includes false values")
check(dumpText:find("line one\\nline two", 1, true) ~= nil, "multiline strings stay escaped on one log line")
check(dumpText:find("<table reference: results>", 1, true) ~= nil, "cycles are reported safely")
check(dumpText:find("END Events.Combat", 1, true) ~= nil, "dump completes despite shared nested tables")
check(payload[C.DAMAGE_MEMBERS][1] == shared and payload.self == payload, "dump leaves payload untouched")
logging = false
local previous = #logs
payloadDump.Write(setmetatable({}, { __pairs = function() error("disabled logger traversed payload") end }))
check(#logs == previous and payloadDump.sequence == 1, "disabled message logging avoids traversal and output")
local handler = source:match("local function OnCombatResolved%(results%)(.-)\nend")
check(handler:find("combatPayloadDump.Write(results)", 1, true) < handler:find("nuclearResults.Combat(results)", 1, true),
    "raw dump runs before nuclear handling")
print("Nuclear combat checks passed: " .. checks)
