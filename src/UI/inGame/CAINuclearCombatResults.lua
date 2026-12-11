-- UnitPanel's nuclear result collector. Ordinary combat keeps its existing path.
-- Successful launch context survives publish batches until its detonation.
CAINuclearCombatResults = {}

function CAINuclearCombatResults.New(format)
    local self = { units = {}, population = {}, improvements = {}, fallout = {},
        changes = {}, strikes = {}, combats = {}, ordinary = {}, contexts = {} }

    local function key(owner, id) return tostring(owner) .. ":" .. tostring(id) end
    local function visible(x, y, owner)
        local observer = Game.GetLocalPlayer()
        if observer < 0 then return false end
        return owner == observer or PlayersVisibility[observer]:IsVisible(x, y)
    end
    local function city(owner, id) return CityManager.GetCity(owner, id) end
    local function matches(strike, x, y)
        local weapon = GameInfo.WMDs[strike.weapon]
        return weapon ~= nil and Map.GetPlotDistance(strike.x, strike.y, x, y) <= weapon.BlastRadius
    end
    local function pendingAt(x, y)
        local found, count = nil, 0
        for _, results in ipairs(self.combats) do
            local context = self.contexts[results]
            if context ~= nil and matches(context, x, y) then found, count = results, count + 1 end
        end
        return found, count
    end
    local function ownStrikeAt(x, y)
        local results, count = pendingAt(x, y)
        return count == 1 and self.contexts[results].owner == Game.GetLocalPlayer()
    end
    local function append(parts, tag, ...)
        CAIText.AppendIfNonEmpty(parts, Locale.Lookup(tag, ...))
    end
    local function record(kind, x, y, owner, id, value, extra)
        if visible(x, y, owner) or ownStrikeAt(x, y) then
            local launch, count = pendingAt(x, y)
            self.changes[#self.changes + 1] = { kind = kind, x = x, y = y,
                owner = owner, id = id, value = value, extra = extra,
                launch = count == 1 and launch or nil, ambiguous = count > 1 }
        end
    end

    -- Retain native identity data for objects that can be destroyed before Combat.
    -- Live objects are always read again when formatting; no localized labels cached.
    function self.ObserveUnit(owner, id)
        local unit = UnitManager.GetUnit(owner, id)
        local idKey = key(owner, id)
        if unit == nil then return end -- A removal may precede another unit event.
        if not visible(unit:GetX(), unit:GetY(), owner)
            or (owner ~= Game.GetLocalPlayer()
                and not PlayersVisibility[Game.GetLocalPlayer()]:IsUnitVisible(unit)) then
            self.units[idKey] = nil
            return
        end
        self.units[idKey] = { owner = owner, id = id, x = unit:GetX(), y = unit:GetY(),
            name = unit:GetName(), unitType = unit:GetUnitType(), formation = unit:GetMilitaryFormation() }
    end

    local function unitName(owner, id)
        local unit = UnitManager.GetUnit(owner, id)
        if unit ~= nil then
            if not visible(unit:GetX(), unit:GetY(), owner) then return nil end
            if owner ~= Game.GetLocalPlayer() and not PlayersVisibility[Game.GetLocalPlayer()]:IsUnitVisible(unit) then return nil end
            return FormatOwnedUnitDisplayName(unit)
        end
        local identity = self.units[key(owner, id)]
        if identity == nil or not visible(identity.x, identity.y, owner) then return nil end
        return FormatOwnedUnitDisplayName({
            GetOwner = function() return identity.owner end,
            GetID = function() return identity.id end,
            GetName = function() return identity.name end,
            GetUnitType = function() return identity.unitType end,
            GetMilitaryFormation = function() return identity.formation end,
        })
    end

    local function componentName(data)
        local id = data ~= nil and data[CombatResultParameters.ID] or nil
        if id ~= nil and id.type == ComponentType.UNIT then return unitName(id.player, id.id) end
        return format.Name(data)
    end

    function self.ObservePlot(x, y)
        local plot = Map.GetPlot(x, y)
        if plot == nil then return end
        local index = plot:GetIndex()
        if not visible(x, y) then
            self.improvements[index], self.fallout[index] = nil, nil
            local center = CityManager.GetCityAt(x, y)
            if center ~= nil then self.population[key(center:GetOwner(), center:GetID())] = nil end
            for idKey, identity in pairs(self.units) do
                if identity.x == x and identity.y == y and identity.owner ~= Game.GetLocalPlayer() then self.units[idKey] = nil end
            end
            return
        end
        self.improvements[index] = plot:IsImprovementPillaged()
        self.fallout[index] = Game.GetFalloutManager():GetFalloutTurnsRemaining(index) > 0
        local center = CityManager.GetCityAt(x, y)
        if center ~= nil then self.population[key(center:GetOwner(), center:GetID())] = center:GetPopulation() end
        for _, unit in ipairs(Units.GetUnitsInPlotLayerID(x, y, MapLayers.ANY)) do
            self.ObserveUnit(unit:GetOwner(), unit:GetID())
        end
    end

    function self.Reset()
        self.units, self.population, self.improvements, self.fallout = {}, {}, {}, {}
        self.changes, self.strikes, self.combats, self.ordinary, self.contexts = {}, {}, {}, {}, {}
        self.falloutDirty = false
        if Game.GetLocalPlayer() < 0 then return end
        for index = 0, Map.GetPlotCount() - 1 do
            local plot = Map.GetPlotByIndex(index)
            self.ObservePlot(plot:GetX(), plot:GetY())
        end
    end

    function self.UnitDamage(owner, id, damage, previous)
        self.ObserveUnit(owner, id)
        local identity = self.units[key(owner, id)]
        if identity ~= nil and damage > previous then
            record("unitDamage", identity.x, identity.y, owner, id, damage - previous)
        end
    end

    function self.UnitKilled(owner, id, attackerOwner, attackerID)
        self.ObserveUnit(owner, id)
        local identity = self.units[key(owner, id)]
        if identity ~= nil then
            record("killed", identity.x, identity.y, owner, id, true,
                { owner = attackerOwner, id = attackerID })
        end
    end

    function self.UnitRemoved(owner, id)
        -- Keep removal distinct from death until a uniquely matched detonation
        -- affects units and the unit is still absent when the strike is formatted.
        local identity = self.units[key(owner, id)]
        if identity ~= nil then record("removed", identity.x, identity.y, owner, id, true) end
    end

    function self.Population(owner, id, population)
        local target = city(owner, id)
        if target == nil then return end
        local idKey = key(owner, id)
        local previous = self.population[idKey]
        self.population[idKey] = visible(target:GetX(), target:GetY(), owner) and population or nil
        if previous ~= nil and previous > population then
            record("population", target:GetX(), target:GetY(), owner, id, previous - population)
        end
    end

    function self.DistrictDamage(owner, id, defenseType, damage, previous)
        local district = Players[owner]:GetDistricts():FindID(id)
        if district ~= nil and damage > previous then
            -- Qualify a local city/district as a participant without damage speech.
            record("affected", district:GetX(), district:GetY(), owner, id, true)
        end
    end

    function self.Improvement(x, y, improvement, owner, resource, pillaged)
        local plot = Map.GetPlot(x, y)
        if plot == nil then return end
        local index, previous = plot:GetIndex(), self.improvements[plot:GetIndex()]
        if visible(x, y) then self.improvements[index] = pillaged
        else self.improvements[index] = nil end
        if previous == false and pillaged then record("improvement", x, y, owner, index, true, improvement) end
    end

    function self.DistrictPillaged(owner, id, cityID, x, y, districtType, completion, pillaged)
        local info = GameInfo.Districts[districtType]
        if pillaged and info ~= nil and not info.CityCenter then record("district", x, y, owner, id, true, districtType) end
    end

    function self.Detonated(x, y, owner, weapon)
        self.strikes[#self.strikes + 1] = { x = x, y = y, owner = owner, weapon = weapon, detonated = true }
        if CAILogging.ShouldLog("message") then
            LogMessage("NuclearTrace detonation owner=" .. tostring(owner) .. " weapon=" .. tostring(weapon))
        end
    end

    function self.Combat(results)
        if format.IsNuclear(results) then
            self.combats[#self.combats + 1] = results
            local location = results[CombatResultParameters.LOCATION]
            local attacker = results[CombatResultParameters.ATTACKER]
            local id = attacker ~= nil and attacker[CombatResultParameters.ID] or nil
            if location ~= nil then
                local context = { x = location.x, y = location.y, weapon = results[CombatResultParameters.WMD_TYPE],
                    owner = id ~= nil and id.player or -1, cities = {}, fallout = {} }
                self.contexts[results] = context
                local observer = Game.GetLocalPlayer()
                if observer >= 0 then
                    local target = CityManager.GetCityAt(location.x, location.y)
                    if target ~= nil and PlayersVisibility[observer]:IsRevealed(location.x, location.y) then
                        context.targetCity = { owner = target:GetOwner(), id = target:GetID() }
                    end
                    local weapon, center = GameInfo.WMDs[context.weapon], Map.GetPlot(context.x, context.y)
                    if weapon ~= nil and center ~= nil then
                        local frontier, seen = { center }, { [center:GetIndex()] = true }
                        for distance = 0, weapon.BlastRadius do
                            local nextRing = {}
                            for _, plot in ipairs(frontier) do
                                local x, y, index = plot:GetX(), plot:GetY(), plot:GetIndex()
                                if visible(x, y) or (context.owner == observer and PlayersVisibility[observer]:IsRevealed(x, y)) then
                                    context.fallout[index] = Game.GetFalloutManager():GetFalloutTurnsRemaining(index) > 0
                                    self.fallout[index] = context.fallout[index]
                                end
                                if distance < weapon.BlastRadius then
                                    for direction = 0, 5 do
                                        local adjacent = Map.GetAdjacentPlot(x, y, direction)
                                        if adjacent ~= nil and not seen[adjacent:GetIndex()] then
                                            seen[adjacent:GetIndex()] = true
                                            nextRing[#nextRing + 1] = adjacent
                                        end
                                    end
                                end
                            end
                            frontier = nextRing
                        end
                    end
                    -- Snapshot known city populations for the loss announcement.
                    for _, player in ipairs(PlayerManager.GetAlive()) do
                        for _, district in player:GetDistricts():Members() do
                            local x, y = district:GetX(), district:GetY()
                            local info = GameInfo.Districts[district:GetType()]
                            if info.CityCenter and matches(context, x, y)
                                and (visible(x, y) or (context.owner == observer and PlayersVisibility[observer]:IsRevealed(x, y))) then
                                local targetCity = district:GetCity()
                                context.cities[#context.cities + 1] = { owner = targetCity:GetOwner(), id = targetCity:GetID(),
                                    x = x, y = y, population = targetCity:GetPopulation() }
                                self.population[key(targetCity:GetOwner(), targetCity:GetID())] = targetCity:GetPopulation()
                            end
                        end
                    end
                end
            end
            if CAILogging.ShouldLog("message") then
                LogMessage("NuclearTrace combat weapon=" .. tostring(results[CombatResultParameters.WMD_TYPE])
                    .. " status=" .. tostring(results[CombatResultParameters.WMD_STATUS])
                    .. " members=" .. tostring(results[CombatResultParameters.DAMAGE_MEMBER_COUNT]))
            end
            return true
        end
        local location = results ~= nil and results[CombatResultParameters.LOCATION] or nil
        if location ~= nil then self.ordinary[#self.ordinary + 1] = results end
        return false
    end

    local function failed(status)
        return status == WMDStatus.WMD_FAIL_NOT_CAPABLE or status == WMDStatus.WMD_FAIL_NO_ATTACKER
            or status == WMDStatus.WMD_FAIL_ATTACKER_LOW_HEALTH
    end

    local function belongs(change, strike)
        if not matches(strike, change.x, change.y) then return false end
        if change.ambiguous or (change.launch ~= nil and change.launch ~= strike.results) then return false end
        local count = 0
        for _, other in ipairs(self.strikes) do
            if matches(other, change.x, change.y) then count = count + 1 end
        end
        if count ~= 1 then return false end -- Overlapping strikes cannot claim each other's effects.
        for _, results in ipairs(self.ordinary) do
            local location = results[CombatResultParameters.LOCATION]
            if location.x == change.x and location.y == change.y then return false end
            for _, parameter in ipairs({ CombatResultParameters.ATTACKER, CombatResultParameters.DEFENDER,
                CombatResultParameters.INTERCEPTOR, CombatResultParameters.ANTI_AIR }) do
                local data = results[parameter]
                local id = data ~= nil and data[CombatResultParameters.ID] or nil
                if id ~= nil and id.type == ComponentType.UNIT and id.player == change.owner and id.id == change.id
                    and (change.kind == "unitDamage" or change.kind == "killed" or change.kind == "removed") then return false end
            end
        end
        return true
    end

    local function targetName(strike, results)
        local plot = Map.GetPlot(strike.x, strike.y)
        local observer = Game.GetLocalPlayer()
        if plot == nil or observer < 0 or not PlayersVisibility[observer]:IsRevealed(strike.x, strike.y) then
            return Locale.Lookup("LOC_CAI_PLOT_UNEXPLORED")
        end
        local center = CityManager.GetCityAt(strike.x, strike.y)
        local context = results ~= nil and self.contexts[results] or nil
        if center == nil and context ~= nil and context.targetCity ~= nil then
            center = city(context.targetCity.owner, context.targetCity.id)
        end
        if center ~= nil then return Locale.Lookup(center:GetName()) end
        if not visible(strike.x, strike.y) then return Locale.Lookup("LOC_CAI_PLOT_UNEXPLORED") end
        local defender = results ~= nil and results[CombatResultParameters.DEFENDER] or nil
        local name = componentName(defender)
        if name ~= nil then return name end
        local candidates = {}
        for idKey, identity in pairs(self.units) do
            if identity.x == strike.x and identity.y == strike.y then candidates[#candidates + 1] = idKey end
        end
        table.sort(candidates)
        for _, idKey in ipairs(candidates) do
            local identity = self.units[idKey]
            name = unitName(identity.owner, identity.id)
            if name ~= nil then return name end
        end
        local district = GameInfo.Districts[plot:GetDistrictType()]
        local improvement = GameInfo.Improvements[plot:GetImprovementType()]
        local info = district or improvement
        if info ~= nil then return FormatOwnedName(GetPlayerOwnershipPrefix(plot:GetOwner()), Locale.Lookup(info.Name)) end
        local terrain = GameInfo.Terrains[plot:GetTerrainType()]
        return terrain ~= nil and Locale.Lookup(terrain.Name) or Locale.Lookup("LOC_CAI_NUCLEAR_TARGET_PLOT")
    end

    local function build(strike, results)
        local parts, weapon = {}, GameInfo.WMDs[strike.weapon]
        local function appendGrouped(tag, labels)
            local names, counts = {}, {}
            for _, name in pairs(labels) do
                if counts[name] == nil then names[#names + 1], counts[name] = name, 0 end
                counts[name] = counts[name] + 1
            end
            table.sort(names, function(left, right) return Locale.Compare(left, right) < 0 end)
            -- Match RevealAnnouncements.AggregateLabels: prefix repeats only.
            for index, name in ipairs(names) do
                if counts[name] > 1 then names[index] = tostring(counts[name]) .. " " .. name end
            end
            if #names > 0 then append(parts, tag, table.concat(names, ", ")) end
        end
        local attacker = results ~= nil and results[CombatResultParameters.ATTACKER] or nil
        local attackerName = componentName(attacker)
        local weaponName = weapon ~= nil and Locale.Lookup(weapon.Name) or Locale.Lookup("LOC_CAI_NUCLEAR_WEAPON")
        local launcher = attackerName ~= nil and Locale.Lookup("LOC_CAI_NUCLEAR_LAUNCHER", attackerName, weaponName)
            or FormatOwnedName(GetPlayerOwnershipPrefix(strike.owner), weaponName)
        append(parts, "LOC_CAI_NUCLEAR_INTRO", launcher, targetName(strike, results))
        local attackerID = attacker ~= nil and attacker[CombatResultParameters.ID] or nil
        local handled, killed = {}, {}
        if attackerID ~= nil then handled["unitDamage" .. key(attackerID.player, attackerID.id)] = true end
        local defender = results ~= nil and results[CombatResultParameters.DEFENDER] or nil
        local defenderID = defender ~= nil and defender[CombatResultParameters.ID] or nil
        local defenderName = componentName(defender)
        if defenderName ~= nil and defenderID.type == ComponentType.UNIT then
            handled["unitDamage" .. key(defenderID.player, defenderID.id)] = true
        end
        -- Resolved defense participants retain exactly the ordinary combat wording.
        if results ~= nil then
            for _, entry in ipairs({
                { CombatResultParameters.INTERCEPTOR, "LOC_CAI_COMBAT_RESULT_INTERCEPTED_BY_DAMAGE", "LOC_CAI_COMBAT_RESULT_INTERCEPTED_BY" },
                { CombatResultParameters.ANTI_AIR, "LOC_CAI_COMBAT_RESULT_ANTI_AIR_FROM_DAMAGE", "LOC_CAI_COMBAT_RESULT_ANTI_AIR_FROM" },
            }) do
                local data = results[entry[1]]
                local name = componentName(data)
                if name ~= nil and not format.SameComponent(data, results[CombatResultParameters.DEFENDER]) then
                    CAIText.AppendIfNonEmpty(parts, format.Support(name, 0, entry[2], entry[3]))
                end
            end
            if attackerName ~= nil and attackerID.type == ComponentType.UNIT and format.Killed(attacker) then
                killed["unitDamage" .. key(attackerID.player, attackerID.id)] = attackerName
            end
            if defenderName ~= nil then
                -- A nuclear blast never captures the city, even at zero health.
                if defenderID.type == ComponentType.UNIT and format.Killed(defender) then
                    killed["unitDamage" .. key(defenderID.player, defenderID.id)] = defenderName
                end
            end
        end
        if not strike.detonated and results ~= nil and failed(results[CombatResultParameters.WMD_STATUS]) then
            appendGrouped("LOC_CAI_NUCLEAR_KILLED_UNITS", killed)
            append(parts, "LOC_CAI_NUCLEAR_FAILED")
            return CAIText.JoinLines(parts, "[NEWLINE]")
        end
        local effects, improvements, districts, fallout = {}, {}, {}, {}
        for _, change in ipairs(self.changes) do
            if belongs(change, strike) then
                local kind = change.kind
                if kind == "improvement" or kind == "district" or kind == "fallout" then
                    local collection = kind == "improvement" and improvements or kind == "district" and districts or fallout
                    collection[key(change.owner, change.id)] = kind == "fallout" and true or change.extra
                elseif kind ~= "affected" and (kind ~= "removed" or (weapon ~= nil and weapon.AffectUnits
                    and UnitManager.GetUnit(change.owner, change.id) == nil)) then
                    local idKey = kind .. key(change.owner, change.id)
                    if kind == "killed" or kind == "removed" then idKey = "unitDamage" .. key(change.owner, change.id) end
                    local effect = effects[idKey]
                    if effect == nil then effect = { owner = change.owner, id = change.id, kind = kind }; effects[idKey] = effect end
                    if kind == "killed" or kind == "removed" then effect.killed = true
                    else effect.damage = (effect.damage or 0) + change.value end
                end
            end
        end
        local ordered = {}
        for idKey in pairs(effects) do ordered[#ordered + 1] = idKey end
        table.sort(ordered)
        for _, idKey in ipairs(ordered) do
            local effect = effects[idKey]
            if handled[idKey] then
                -- Native component damage and change events describe the same hit.
                if effect.killed and not killed[idKey] then
                    local name = unitName(effect.owner, effect.id)
                    if name ~= nil then killed[idKey] = name end
                end
            elseif effect.kind == "unitDamage" or effect.kind == "killed" or effect.kind == "removed" then
                local name = unitName(effect.owner, effect.id)
                if name ~= nil then
                    if effect.killed then killed[idKey] = name end
                end
            elseif effect.kind == "population" then
                local target = city(effect.owner, effect.id)
                if target ~= nil then append(parts, "LOC_CAI_NUCLEAR_POPULATION", Locale.Lookup(target:GetName()), effect.damage, target:GetPopulation()) end
            end
        end
        appendGrouped("LOC_CAI_NUCLEAR_KILLED_UNITS", killed)
        local function count(collection) local total = 0; for _ in pairs(collection) do total = total + 1 end; return total end
        for _, entry in ipairs({ { districts, GameInfo.Districts, "LOC_CAI_NUCLEAR_DISTRICTS" },
            { improvements, GameInfo.Improvements, "LOC_CAI_NUCLEAR_IMPROVEMENTS" } }) do
            local labels = {}
            for _, typeID in pairs(entry[1]) do
                local info = entry[2][typeID]
                if info ~= nil then
                    labels[#labels + 1] = Locale.Lookup(info.Name)
                elseif CAILogging.ShouldLog("message") then
                    LogMessage("NuclearTrace missing pillaged object type=" .. tostring(typeID))
                end
            end
            appendGrouped(entry[3], labels)
        end
        local total = count(fallout)
        if total > 0 then append(parts, "LOC_CAI_NUCLEAR_FALLOUT", total) end
        return CAIText.JoinLines(parts, "[NEWLINE]")
    end

    local function strikeDifferences(strike, results)
        local context = results ~= nil and self.contexts[results] or nil
        if context == nil then return end
        local function changed(kind, owner, id)
            for _, change in ipairs(self.changes) do
                if change.kind == kind and change.owner == owner and change.id == id
                    and (change.launch == nil or change.launch == results) then return true end
            end
            return false
        end
        for _, before in ipairs(context.cities) do
            local target = city(before.owner, before.id)
            if target ~= nil then
                local population = target:GetPopulation()
                if population < before.population and not changed("population", before.owner, before.id) then
                    record("population", before.x, before.y, before.owner, before.id, before.population - population)
                end
                if CAILogging.ShouldLog("message") then
                    LogMessage("NuclearTrace city owner=" .. before.owner .. " id=" .. before.id
                        .. " population=" .. before.population .. "->" .. population)
                end
            end
        end
        local newlyContaminated = 0
        for index, contaminatedBefore in pairs(context.fallout) do
            local plot = Map.GetPlotByIndex(index)
            if not contaminatedBefore and Game.GetFalloutManager():GetFalloutTurnsRemaining(index) > 0 then
                newlyContaminated = newlyContaminated + 1
                if not changed("fallout", plot:GetOwner(), index) then
                    record("fallout", plot:GetX(), plot:GetY(), plot:GetOwner(), index, true)
                end
            end
        end
        if CAILogging.ShouldLog("message") then
            LogMessage("NuclearTrace fallout newlyContaminated=" .. newlyContaminated)
        end
    end

    function self.Flush()
        if (#self.strikes > 0 or #self.combats > 0) and CAILogging.ShouldLog("message") then
            LogMessage("NuclearTrace publish detonations=" .. #self.strikes .. " combats=" .. #self.combats
                .. " changes=" .. #self.changes)
        end
        -- Fallout has no documented per-plot event payload. Compare observed state
        -- only when it changes, preserving unknown/previously hidden tiles as unknown.
        if self.falloutDirty then
            for index = 0, Map.GetPlotCount() - 1 do
                local plot = Map.GetPlotByIndex(index)
                local x, y = plot:GetX(), plot:GetY()
                if visible(x, y) then
                    local contaminated = Game.GetFalloutManager():GetFalloutTurnsRemaining(index) > 0
                    if self.fallout[index] == false and contaminated then record("fallout", x, y, plot:GetOwner(), index, true) end
                    self.fallout[index] = contaminated
                else self.fallout[index] = nil end
            end
            self.falloutDirty = false
        end
        local used = {}
        for _, strike in ipairs(self.strikes) do
            local candidate, matchCount = nil, 0
            for index, results in ipairs(self.combats) do
                local location = results[CombatResultParameters.LOCATION]
                local weaponType = results[CombatResultParameters.WMD_TYPE]
                local attacker = results[CombatResultParameters.ATTACKER]
                local id = attacker ~= nil and attacker[CombatResultParameters.ID] or nil
                if location ~= nil and location.x == strike.x and location.y == strike.y
                    and (weaponType == strike.weapon or weaponType == nil or weaponType == -1)
                    and (id == nil or id.player == strike.owner) then
                    candidate, matchCount = index, matchCount + 1
                    used[index] = true -- Ambiguous payloads must not replay as separate strikes.
                end
            end
            local results = matchCount == 1 and self.combats[candidate] or nil
            if results ~= nil then used[candidate] = true end
            strike.results = results
            strikeDifferences(strike, results)
            local localEffect = strike.owner == Game.GetLocalPlayer()
            for _, change in ipairs(self.changes) do
                if change.owner == Game.GetLocalPlayer() and belongs(change, strike) then localEffect = true end
            end
            if localEffect or (results ~= nil and format.Visible(results))
                or (CAISettings.GetBool("AnnounceUnownedCombatResults") and visible(strike.x, strike.y)) then
                LuaEvents.CAIAppendToMessageBuffer(build(strike, results), "combat", { x = strike.x, y = strike.y })
            end
        end
        local pending, keep = {}, {}
        for index, results in ipairs(self.combats) do
            if not used[index] then
                local status = results[CombatResultParameters.WMD_STATUS]
                local location = results[CombatResultParameters.LOCATION]
                if failed(status) and location ~= nil and format.Visible(results) then
                    local attacker = results[CombatResultParameters.ATTACKER]
                    local id = attacker ~= nil and attacker[CombatResultParameters.ID] or nil
                    local strike = { x = location.x, y = location.y, owner = id ~= nil and id.player or -1,
                        weapon = results[CombatResultParameters.WMD_TYPE] }
                    local text = build(strike, results)
                    LuaEvents.CAIAppendToMessageBuffer(text, "combat", location)
                elseif not failed(status) then
                    -- Combat is published before the animated detonation. Do not
                    -- announce success early or discard its launcher/city baseline.
                    pending[#pending + 1], keep[results] = results, true
                end
            end
        end
        -- Retain only changes tied to a still-pending launch, not unrelated batches.
        local changes = {}
        for _, change in ipairs(self.changes) do
            if change.launch ~= nil and keep[change.launch] then changes[#changes + 1] = change end
        end
        for results in pairs(self.contexts) do if not keep[results] then self.contexts[results] = nil end end
        for idKey, identity in pairs(self.units) do
            if #pending == 0 and UnitManager.GetUnit(identity.owner, identity.id) == nil then self.units[idKey] = nil end
        end
        self.changes, self.strikes, self.combats = changes, {}, pending
        if #pending == 0 then self.ordinary = {} end
    end

    function self.ClearPending()
        if #self.combats > 0 and CAILogging.ShouldLog("message") then
            LogMessage("NuclearTrace clearing unmatched launches at turn end: " .. #self.combats)
        end
        self.combats, self.contexts, self.changes, self.ordinary = {}, {}, {}, {}
    end

    Events.LoadScreenClose.Add(self.Reset)
    Events.LocalPlayerChanged.Add(self.Reset)
    Events.LocalPlayerTurnEnd.Add(self.ClearPending)
    Events.UnitAddedToMap.Add(self.ObserveUnit)
    Events.UnitMoved.Add(self.ObserveUnit)
    Events.UnitCommandStarted.Add(self.ObserveUnit)
    Events.UnitDamageChanged.Add(self.UnitDamage)
    Events.UnitKilledInCombat.Add(self.UnitKilled)
    Events.UnitRemovedFromMap.Add(self.UnitRemoved)
    Events.CityPopulationChanged.Add(self.Population)
    Events.DistrictDamageChanged.Add(self.DistrictDamage)
    Events.ImprovementChanged.Add(self.Improvement)
    Events.DistrictPillaged.Add(self.DistrictPillaged)
    Events.PlotVisibilityChanged.Add(self.ObservePlot)
    Events.WMDFalloutChanged.Add(function() self.falloutDirty = true end)
    Events.WMDDetonated.Add(self.Detonated)
    Events.GameCoreEventPublishComplete.Add(self.Flush)
    return self
end
