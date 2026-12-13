-- Pass actor/target identifiers to the UI without calling UI APIs from gameplay.
local CAI = ExposedMembers.CAI
local rewards = { Sequence = 0, Records = {} }
CAI.PillageRewards = rewards

local function OnPillage(playerID, unitID, improvementType, buildingType, districtType, plotIndex)
    local unit = Players[playerID]:GetUnits():FindID(unitID)
    local plot = Map.GetPlotByIndex(plotIndex)
    if plot == nil then
        print("CAI pillage rewards: missing target plot " .. tostring(plotIndex))
        return
    end
    rewards.Sequence = rewards.Sequence + 1
    rewards.Records[#rewards.Records + 1] = {
        sequence = rewards.Sequence, turn = Game.GetCurrentGameTurn(),
        playerID = playerID, unitID = unitID, improvementType = improvementType,
        buildingType = buildingType, districtType = districtType,
        ownerID = improvementType >= 0 and plot:GetImprovementOwner() or plot:GetOwner(),
        x = plot:GetX(), y = plot:GetY(),
        sourceX = unit ~= nil and unit:GetX() or plot:GetX(),
        sourceY = unit ~= nil and unit:GetY() or plot:GetY(),
    }
    if #rewards.Records > 64 then table.remove(rewards.Records, 1) end
end

GameEvents.OnPillage.Add(OnPillage)
