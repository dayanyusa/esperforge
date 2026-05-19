local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UnitStats = require(ReplicatedStorage:WaitForChild("UnitStats"))

local TurnManager = {
    ActiveUnits = {}
}

function TurnManager.StartSession()
    -- Deep copy the baseline stats to be dynamic for this battle
    TurnManager.ActiveUnits.Player = {
        HP = UnitStats.Player.HP,
        MP = UnitStats.Player.MP,
        CurrentCost = UnitStats.Player.Endurance * 2,
        CostRegenLimit = 100,
        Endurance = UnitStats.Player.Endurance,
        PhysicalPower = UnitStats.Player.PhysicalPower,
        MagicPower = UnitStats.Player.MagicPower,
        Defense = UnitStats.Player.Defense,
        MagicDefense = UnitStats.Player.MagicDefense,
        Speed = UnitStats.Player.Speed,
        Luck = UnitStats.Player.Luck,
        EquippedWeapon = UnitStats.Player.EquippedWeapon,
        EquippedActions = table.clone(UnitStats.Player.EquippedActions)
    }
    print("[TurnManager] Session Started! Player Cost:", TurnManager.ActiveUnits.Player.CurrentCost)
end

function TurnManager.AdvanceTurn()
    local pStats = TurnManager.ActiveUnits.Player
    if pStats then
        if pStats.CurrentCost < pStats.CostRegenLimit then
            pStats.CurrentCost += pStats.Endurance
        end
        print("[TurnManager] Next Turn! Player Cost regenerated to:", pStats.CurrentCost)
    end
end

function TurnManager.GetPlayerStats()
    return TurnManager.ActiveUnits.Player
end

return TurnManager