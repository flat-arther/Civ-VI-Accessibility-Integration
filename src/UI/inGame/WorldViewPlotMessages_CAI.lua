include("caiUtils")
include("CAIModSupport")
include("inGameHelpers_CAI")
include("WorldViewPlotMessages")

-- Observe arrival, not AddMessage: vanilla's animation queue can delay display
-- until well after the actor event. Either stream can arrive first.
local actions, messages = {}, {}
local LIFETIME, SETTLE = 1.0, 0.2
local bridge = CAI:GetPillageRewards()
local lastSequence = bridge ~= nil and bridge.Sequence or 0
local elapsed = 0
local blockedUntil = 0

-- Native ordering/text variants cannot be reproduced by the mocked engine.
-- Keep the raw event and final line together in Lua.log for live reports.
local function Trace(stage, ...)
    if not CAILogging.ShouldLog("message") then return end
    local fields = {}
    for i = 1, select("#", ...) do fields[i] = tostring(select(i, ...)) end
    LogMessage("RewardTrace " .. stage .. ": " .. table.concat(fields, "; "))
end

local foreignDescriptions = {
    LOC_GOODYHUT_MILITARY_GRANT_UNIT_DESCRIPTION = "LOC_CAI_REWARD_RECON",
    LOC_GOODYHUT_MILITARY_GRANT_UPGRADE_DESCRIPTION = "LOC_CAI_REWARD_UPGRADE",
    LOC_GOODYHUT_MILITARY_GRANT_EXPERIENCE_DESCRIPTION = "LOC_CAI_REWARD_EXPERIENCE",
    LOC_GOODYHUT_MILITARY_HEAL_DESCRIPTION = "LOC_CAI_REWARD_HEALED",
    LOC_GOODYHUT_SURVIVORS_GRANT_UNIT_DESCRIPTION = "LOC_CAI_REWARD_GRANTED_UNITS",
}
local neutralDescriptions = {
    LOC_GOODYHUT_CULTURE_RELIC_DESCRIPTION = true,
    LOC_GOODYHUT_MILITARY_RESOURCES_DESCRIPTION = true,
    LOC_GOODYHUT_SCIENCE_ONE_TECH_DESCRIPTION = true,
    LOC_GOODYHUT_SURVIVORS_ADD_POP_DESCRIPTION = true,
}

local function EscapePattern(text)
    return (text:gsub("(%W)", "%%%1"))
end

-- Compare complete localized templates, including plural forms. Captures retain
-- vanilla's displayed amount/name; no yield calculation or English parsing.
-- Lookup returns an empty string when a template has more placeholders than
-- arguments. Strategic resources take three: amount, icon and resource name.
local function MatchDescription(description, text)
    if description == nil or description == "" then return false end
    for _, count in ipairs({ 732, 1 }) do
        local template = Locale.Lookup(description, count, "CAIREWARDUNITTOKEN", "CAIREWARDNAMETOKEN")
        if template ~= description and template ~= "" then
            local pattern = EscapePattern(template)
            local fields = {}
            pattern = pattern:gsub("CAIREWARDUNITTOKEN", "\001")
            pattern = pattern:gsub("CAIREWARDNAMETOKEN", "\003")
            pattern = pattern:gsub(tostring(count), "\002")
            pattern = pattern:gsub("[\001\002\003]", function(token)
                fields[#fields + 1] = token == "\001" and "unit" or token == "\002" and "count" or "name"
                return "(.+)"
            end)
            local captures = { text:match("^" .. pattern .. "$") }
            if #captures > 0 then
                local values = {}
                for i, field in ipairs(fields) do values[field] = captures[i] end
                return true, values
            end
        end
    end
    return false
end

local function IsYieldText(text)
    for _, yield in ipairs({ "GOLD", "FAITH", "SCIENCE", "CULTURE", "PRODUCTION" }) do
        if MatchDescription("LOC_WORLD_" .. yield .. "_INCREASE_FLOATER", text) then return true end
    end
    return false
end

local function IsCampAction(kind)
    return kind == "camp" or kind == "clan_disperse"
end

local function MatchExperience(text)
    for _, tag in ipairs({ "LOC_WORLD_UNIT_EXPERIENCE_INCREASE_FLOATER", "LOC_WORLD_UNIT_EXPERIENCE_INCREASE_LEVEL_FLOATER" }) do
        local matched, values = MatchDescription(tag, text)
        if matched and values.count ~= nil then
            local numeric = values.count:gsub("\194\160", " "):gsub("\226\128\175", " ")
            if numeric:match("^%+?[0-9][0-9,%. \t]*$") then
                return true, values.count, tag == "LOC_WORLD_UNIT_EXPERIENCE_INCREASE_LEVEL_FLOATER"
            end
        end
    end
    return false
end

local function Accepts(action, message)
    if not action.plots[Map.GetPlotIndex(message.x, message.y)] then return false end
    if math.abs(action.time - message.time) > LIFETIME then return false end
    if action.description ~= nil and MatchDescription(action.description, message.text) then return true end
    if action.kind ~= "clan_raid" and MatchDescription("LOC_WORLD_UNIT_DAMAGE_DECREASE_FLOATER", message.text) then return true end
    if action.kind == "camp" and MatchExperience(message.text) then return true end
    return IsYieldText(message.text)
end

local function RecordAction(playerID, unitID, kind, source, x, y, targetX, targetY, description, target)
    Trace("actor", source, kind, playerID, unitID, x, y, targetX, targetY, description)
    if playerID < 0 or unitID < 0 then return end -- Native may have no unit component.
    if Game.GetLocalPlayer() == PlayerTypes.NONE then return end
    local now = GetMonotonicTime()
    if now < blockedUntil then return end
    local plotIndex = Map.GetPlotIndex(x, y)
    local unit = UnitManager.GetUnit(playerID, unitID)
    local identified = playerID == Game.GetLocalPlayer()
        or (unit ~= nil and PlayersVisibility[Game.GetLocalPlayer()]:IsUnitVisible(unit))
    for _, action in ipairs(actions) do
        -- Distinct signals coalesce; repeated signals from one producer stay
        -- separate so rapid independent actions cannot silently merge.
        if now - action.time <= SETTLE and action.playerID == playerID
            and action.unitID == unitID and action.plots[plotIndex] and not action.sources[source] then
            action.sources[source] = true
            action.identified = action.identified and identified
            if targetX ~= nil then action.plots[Map.GetPlotIndex(targetX, targetY)] = true end
            if description ~= nil then action.description = description end
            if target ~= nil then
                action.target = target
                action.targetIdentified = PlayersVisibility[Game.GetLocalPlayer()]:IsVisible(target.x, target.y)
            end
            if kind ~= "pillage" and not IsCampAction(action.kind) then action.kind = kind end
            return
        end
    end
    local action = { playerID = playerID, unitID = unitID, kind = kind,
        time = now, sources = { [source] = true }, plots = { [plotIndex] = true },
        description = description, identified = identified, target = target,
        targetIdentified = target ~= nil and PlayersVisibility[Game.GetLocalPlayer()]:IsVisible(target.x, target.y) }
    if targetX ~= nil then action.plots[Map.GetPlotIndex(targetX, targetY)] = true end
    actions[#actions + 1] = action
    if #actions > 64 then
        actions, messages = {}, {}
        blockedUntil = now + LIFETIME
        LogWarn("WorldViewPlotMessages: reward event burst exceeded matching capacity")
    end
end

local function RecordUnitAction(playerID, unitID, kind, source, description)
    local unit = UnitManager.GetUnit(playerID, unitID)
    if unit == nil then
        LogWarn("WorldViewPlotMessages: reward actor unit is no longer available")
        return
    end
    RecordAction(playerID, unitID, kind, source, unit:GetX(), unit:GetY(), nil, nil, description)
end

local function OnGoodyReward(playerID, unitID, rewardTypeHash, subTypeHash)
    Trace("goody", playerID, unitID, rewardTypeHash, subTypeHash)
    for row in GameInfo.GoodyHutSubTypes() do
        if DB.MakeHash(row.SubTypeGoodyHut) == subTypeHash then
            RecordUnitAction(playerID, unitID, "village", "goody", row.Description)
            return
        end
    end
    LogMessage("WorldViewPlotMessages: unknown village reward subtype " .. tostring(subTypeHash))
end

local function OnImprovementActivated(x, y, playerID, unitID, improvementType, improvementOwner, activationType, activationValue)
    Trace("activation", x, y, playerID, unitID, improvementType, improvementOwner, activationType, activationValue)
    local improvement = GameInfo.Improvements[improvementType]
    if improvement ~= nil and improvement.ImprovementType == "IMPROVEMENT_BARBARIAN_CAMP" then
        local kind = CAIModSupport.IsBarbarianClansActive() and "clan_disperse" or "camp"
        RecordAction(playerID, unitID, kind, "activation", x, y)
    end
end

local function OnCommandStarted(playerID, unitID, commandHash, data1, data2)
    Trace("command", playerID, unitID, commandHash, data1, data2)
    if not CAIModSupport.IsBarbarianClansActive() then return end
    local command = GameInfo.UnitCommands["UNITCOMMAND_TREAT_WITH_CLAN_RAID"]
    if command ~= nil and command.Hash == commandHash then
        -- Native emits this success notification only for the local owner.
        RecordUnitAction(playerID, unitID, "clan_raid", "command")
    end
end

local function CanSeeMessage(x, y, visibility, targetID)
    local playerID = Game.GetLocalPlayer()
    if playerID == PlayerTypes.NONE then return false end
    if targetID ~= PlayerTypes.NONE and targetID ~= playerID then return false end
    local vis = PlayersVisibility[playerID]
    if visibility == RevealedState.VISIBLE and not vis:IsVisible(x, y) then return false end
    if visibility == RevealedState.REVEALED and not vis:IsRevealed(x, y) then return false end
    return true
end

local function OnWorldText(messageType, delay, x, y, text, visibility, targetID)
    Trace("text", GetMonotonicTime(), messageType, delay, x, y, text, visibility, targetID)
    if text == "" or GetMonotonicTime() < blockedUntil then return end
    if messageType == EventSubTypes.DAMAGE
        and not MatchDescription("LOC_WORLD_UNIT_DAMAGE_DECREASE_FLOATER", text) then return end
    if not CanSeeMessage(x, y, visibility, targetID) then return end
    messages[#messages + 1] = { x = x, y = y, text = text, visibility = visibility,
        targetID = targetID, time = GetMonotonicTime() }
    if #messages > 64 then
        actions, messages = {}, {}
        blockedUntil = GetMonotonicTime() + LIFETIME
        LogWarn("WorldViewPlotMessages: world text burst exceeded matching capacity")
    end
end

local function IsKnownOwner(playerID)
    return playerID == Game.GetLocalPlayer() or Players[Game.GetLocalPlayer()]:GetDiplomacy():HasMet(playerID)
end

local function GetOwnerName(playerID)
    local config = PlayerConfigurations[playerID]
    if config ~= nil and IsKnownOwner(playerID) then
        return Locale.Lookup(config:GetCivilizationShortDescription())
    end
    return Locale.Lookup("LOC_DIPLOPANEL_UNMET_PLAYER")
end

local function GetActor(action)
    local localID = Game.GetLocalPlayer()
    local unit = UnitManager.GetUnit(action.playerID, action.unitID)
    if IsKnownOwner(action.playerID) and action.identified and unit ~= nil
        and (action.playerID == localID or PlayersVisibility[localID]:IsUnitVisible(unit)) then
        return FormatOwnedUnitDisplayName(unit)
    end
    return GetOwnerName(action.playerID)
end

local function GetPillageTarget(action)
    local target = action.target
    if target == nil or not action.targetIdentified
        or not PlayersVisibility[Game.GetLocalPlayer()]:IsVisible(target.x, target.y) then return nil end
    -- A building can be pillaged before its district. Use the original event
    -- types rather than whichever improvement/district survives at this plot.
    local info
    if target.buildingType >= 0 then info = GameInfo.Buildings[target.buildingType]
    elseif target.districtType >= 0 then info = GameInfo.Districts[target.districtType]
    elseif target.improvementType >= 0 then info = GameInfo.Improvements[target.improvementType] end
    if info == nil then
        LogMessage("WorldViewPlotMessages: pillage event has no recognized target type")
        return nil
    end
    local prefix
    if target.ownerID >= 0 then
        prefix = IsKnownOwner(target.ownerID) and GetPlayerOwnershipPrefix(target.ownerID)
            or Locale.Lookup("LOC_DIPLOPANEL_UNMET_PLAYER")
    end
    return FormatOwnedName(prefix, Locale.Lookup(info.Name))
end

local function Announce(action, message)
    if not CanSeeMessage(message.x, message.y, message.visibility, message.targetID) then return end
    -- Revealed-only text does not authorize disclosing an unseen actor.
    if action.playerID ~= Game.GetLocalPlayer()
        and not PlayersVisibility[Game.GetLocalPlayer()]:IsVisible(message.x, message.y) then return end
    local reward = message.text
    local foreignKey = foreignDescriptions[action.description]
    if action.playerID ~= Game.GetLocalPlayer() and foreignKey ~= nil then
        local matched, values = MatchDescription(action.description, message.text)
        if matched and foreignKey == "LOC_CAI_REWARD_GRANTED_UNITS" then
            reward = Locale.Lookup(foreignKey, values.count, values.unit)
        elseif matched then
            reward = Locale.Lookup(foreignKey)
        end
    elseif action.playerID ~= Game.GetLocalPlayer() and action.description ~= nil
        and MatchDescription(action.description, message.text)
        and not neutralDescriptions[action.description] and not IsYieldText(message.text) then
        -- Unknown mod descriptions may address the local player in any language.
        return
    end
    local experience, amount, promotion = MatchExperience(message.text)
    if action.kind == "camp" and experience then
        reward = Locale.Lookup(promotion and "LOC_CAI_REWARD_XP_PROMOTION" or "LOC_CAI_REWARD_XP", amount)
    else
        local healed, values = MatchDescription("LOC_WORLD_UNIT_DAMAGE_DECREASE_FLOATER", message.text)
        if healed then reward = Locale.Lookup("LOC_CAI_REWARD_HEALTH", values.count) end
    end
    local target = action.kind == "pillage" and GetPillageTarget(action) or nil
    local line
    if target ~= nil then
        line = Locale.Lookup("LOC_CAI_REWARD_PILLAGE_TARGET", GetActor(action), target, reward)
    else
        line = Locale.Lookup("LOC_CAI_REWARD_" .. string.upper(action.kind), GetActor(action), reward)
    end
    Trace("announce", action.kind, action.playerID, action.unitID, line)
    LuaEvents.CAIAppendToMessageBuffer(line, "notification", { x = message.x, y = message.y })
end

local function ReadPillageEvents()
    local state = CAI:GetPillageRewards()
    if state == nil then return end -- Gameplay may not be initialized yet.
    if state.Sequence == lastSequence then return end
    if state.Sequence - lastSequence > 64 then
        actions, messages = {}, {}
        blockedUntil = GetMonotonicTime() + LIFETIME
        LogWarn("WorldViewPlotMessages: missed pillage records; discarding pending matches")
    end
    for _, record in ipairs(state.Records) do
        if record.sequence > lastSequence and record.turn == Game.GetCurrentGameTurn() then
            local info = GameInfo.Improvements[record.improvementType]
            local kind = info ~= nil and info.ImprovementType == "IMPROVEMENT_BARBARIAN_CAMP" and "camp" or "pillage"
            if kind == "camp" and CAIModSupport.IsBarbarianClansActive() then kind = "clan_disperse" end
            RecordAction(record.playerID, record.unitID, kind, "pillage", record.sourceX,
                record.sourceY, record.x, record.y, nil, record)
        end
    end
    lastSequence = state.Sequence
end

local function Update(delta)
    elapsed = elapsed + delta
    if elapsed < 0.05 then return end
    elapsed = 0
    ReadPillageEvents()
    local now = GetMonotonicTime()
    local i = 1
    while i <= #messages do
        local message = messages[i]
        -- Wait out the entire matching window before committing an attribution.
        if now - message.time >= LIFETIME then
            local candidate, count = nil, 0
            for _, action in ipairs(actions) do
                if Accepts(action, message) then candidate, count = action, count + 1 end
            end
            Trace("match", message.x, message.y, message.text, count)
            if count == 1 then Announce(candidate, message) end
            table.remove(messages, i)
        else
            i = i + 1
        end
    end
    for j = #actions, 1, -1 do
        -- Dropping one candidate must never turn an ambiguous pair into a match.
        if now - actions[j].time > LIFETIME * 2 then table.remove(actions, j) end
    end
end

local function Reset()
    actions, messages = {}, {}
    blockedUntil = 0
    local state = CAI:GetPillageRewards()
    lastSequence = state ~= nil and state.Sequence or 0
end

Events.WorldTextMessage.Add(OnWorldText)
Events.GoodyHutReward.Add(OnGoodyReward)
Events.ImprovementActivated.Add(OnImprovementActivated)
Events.UnitCommandStarted.Add(OnCommandStarted)
Events.UnitEnteredBarbarianCamp.Add(function(playerID, unitID)
    Trace("camp-entry", playerID, unitID)
end)
Events.LocalPlayerChanged.Add(Reset)
Events.TurnBegin.Add(Reset)
ContextPtr:SetUpdate(Update)
Trace("ready", Locale.Lookup("LOC_CAI_REWARD_CAMP", "ACTOR", "REWARD"))
