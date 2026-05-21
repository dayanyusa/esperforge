local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UnitStats = require(ReplicatedStorage:WaitForChild("UnitStats"))
local ClassData = require(ReplicatedStorage:WaitForChild("Data"):WaitForChild("ClassData"))
local EnemyData = require(ReplicatedStorage:WaitForChild("Data"):WaitForChild("EnemyData"))

local TurnManager = {
    ActiveUnits = {
        Player = nil,
        Enemies = {}
    }
}

function TurnManager.StartSession()
    local calculatedStats = {
        HP = 0, MP = 0, PhysicalPower = 0, MagicPower = 0,
        Defense = 0, MagicDefense = 0, Speed = 0, Endurance = 0, Luck = 0
    }
    
    -- 1. Find Main Starter and apply Basic Stats
    local hasStarter = false
    local starterClass = UnitStats.Player.StarterClass
    local starterData = ClassData[starterClass]
    if starterData and starterData.BasicStats then
        for stat, val in pairs(starterData.BasicStats) do
            calculatedStats[stat] = val
        end
        hasStarter = true
    end
    
    -- Fallback to default UnitStats if no Main Starter is found
    if not hasStarter then
        for stat, _ in pairs(calculatedStats) do
            calculatedStats[stat] = UnitStats.Player[stat] or 0
        end
    end
    
    -- 2. Apply Bonus Stats for all active classes multiplied by their level
    for className, classLevel in pairs(UnitStats.Player.ClassLevels) do
        local cData = ClassData[className]
        if cData and cData.BonusStats then
            for stat, val in pairs(cData.BonusStats) do
                calculatedStats[stat] = (calculatedStats[stat] or 0) + (val * classLevel)
            end
        end
    end

    -- Deep copy the baseline stats to be dynamic for this battle
    TurnManager.ActiveUnits.Player = {
        HP = calculatedStats.HP,
        MaxHP = calculatedStats.HP,
        MP = calculatedStats.MP,
        MaxMP = calculatedStats.MP,
        CurrentCost = calculatedStats.Endurance * 2,
        CostRegenLimit = 100,
        Endurance = calculatedStats.Endurance,
        PhysicalPower = calculatedStats.PhysicalPower,
        MagicPower = calculatedStats.MagicPower,
        Defense = calculatedStats.Defense,
        MagicDefense = calculatedStats.MagicDefense,
        Speed = calculatedStats.Speed,
        Luck = calculatedStats.Luck,
        
        UsedOffensive = false,
        UsedMovement = false,
        UsedOther = false,
        ActiveEffects = {},
        EquippedWeapon = UnitStats.Player.EquippedWeapon,
        EquippedActions = table.clone(UnitStats.Player.EquippedActions),
        ActionLevels = table.clone(UnitStats.Player.ActionLevels)
    }
    
    -- Dynamically calculate proficiencies based on the classes the player has unlocked
    local equipProf = {}
    local actionProf = {}
    
    for className, classLevel in pairs(UnitStats.Player.ClassLevels) do
        local cData = ClassData[className]
        if cData then
            -- Calculate Equipment Proficiency (1 per class level, Max 5)
            if cData.EquipmentProficiency then
                for _, equipName in ipairs(cData.EquipmentProficiency) do
                    equipProf[equipName] = math.min((equipProf[equipName] or 0) + classLevel, 5)
                end
            end
            
            -- Calculate Action Proficiency (Gain 1 per class level that provides it, Max 5)
            if cData.ActionCards then
                for _, actionName in ipairs(cData.ActionCards) do
                    actionProf[actionName] = math.min((actionProf[actionName] or 0) + classLevel, 5)
                end
            end
        end
    end
    
    TurnManager.ActiveUnits.Player.EquipmentProficiencies = equipProf
    TurnManager.ActiveUnits.Player.ActionProficiencies = actionProf
    
    -- 3. Register Enemies currently on the Map
    TurnManager.ActiveUnits.Enemies = {}
    local mapRedrock = workspace:FindFirstChild("MapRedrock")
    if mapRedrock then
        local mapAsset = mapRedrock:FindFirstChild("MapAsset")
        if mapAsset then
            for _, child in ipairs(mapAsset:GetChildren()) do
                if EnemyData[child.Name] then
                    local eData = EnemyData[child.Name]
                    TurnManager.ActiveUnits.Enemies[child] = {
                        Model = child,
                        Name = eData.Name,
                        HP = eData.Stats.HP,
                        MaxHP = eData.Stats.MaxHP,
                        MP = eData.Stats.MP,
                        MaxMP = eData.Stats.MaxMP,
                        PhysicalPower = eData.Stats.PhysicalPower,
                        MagicPower = eData.Stats.MagicPower,
                        Defense = eData.Stats.Defense,
                        MagicDefense = eData.Stats.MagicDefense,
                        Speed = eData.Stats.Speed,
                        Luck = eData.Stats.Luck,
                        ActiveEffects = {},
                        EquippedActions = table.clone(eData.EquippedActions or {})
                    }
                    print("[TurnManager] Registered Enemy:", child.Name)
                end
            end
        end
    end
    
    print("[TurnManager] Session Started! Player Cost:", TurnManager.ActiveUnits.Player.CurrentCost)
end

function TurnManager.AdvanceTurn()
    local pStats = TurnManager.ActiveUnits.Player
    if pStats then
        -- 1. Check for Hard CC (Stun) first
        local isStunned = false
        local unfilteredEffects = {}
        for _, effect in ipairs(pStats.ActiveEffects) do
            if effect.Status == "Stun" then
                isStunned = true
            else
                table.insert(unfilteredEffects, effect)
            end
        end
        
        pStats.ActiveEffects = unfilteredEffects
        
        if isStunned then
            print("[TurnManager] Player is Stunned! Turn skipped.")
            pStats.UsedOffensive = true
            pStats.UsedMovement = true
            pStats.UsedOther = true
            return -- Abort standard regen and turn setup
        end
        
        if pStats.CurrentCost < pStats.CostRegenLimit then
            pStats.CurrentCost += pStats.Endurance
        end
        pStats.UsedOffensive = false
        pStats.UsedMovement = false
        pStats.UsedOther = false

        -- 2. Process active effects, decrementing duration
        local remainingEffects = {}
        for _, effect in ipairs(pStats.ActiveEffects) do
            if effect.Duration > 0 then
                effect.Duration -= 1
                
                -- Evaluate Special Edge Cases (like Maim) on expiration
                if effect.Duration == 0 and effect.TickOffCheck then
                    if effect.TickOffCheck(effect) then
                        effect.Duration = 1 -- Condition met, refresh duration!
                    end
                end
                
                if effect.Duration > 0 then
                    table.insert(remainingEffects, effect)
                end
            end
        end
        pStats.ActiveEffects = remainingEffects

        -- 3. Process enemy active effects
        for enemyModel, eStats in pairs(TurnManager.ActiveUnits.Enemies) do
            local remainingEnemyEffects = {}
            for _, effect in ipairs(eStats.ActiveEffects) do
                if effect.Duration > 0 then
                    effect.Duration -= 1
                    
                    if effect.Duration == 0 and effect.TickOffCheck then
                        if effect.TickOffCheck(effect) then
                            effect.Duration = 1
                        end
                    end
                    
                    if effect.Duration > 0 then
                        table.insert(remainingEnemyEffects, effect)
                    end
                end
            end
            eStats.ActiveEffects = remainingEnemyEffects
        end

        print("[TurnManager] Next Turn! Player Cost regenerated to:", pStats.CurrentCost)
    end
end

function TurnManager.GetPlayerStats()
    return TurnManager.ActiveUnits.Player
end

function TurnManager.GetEnemyStats(enemyModel)
    return TurnManager.ActiveUnits.Enemies[enemyModel]
end

function TurnManager.CalculateScaling(baseString, level, statValue)
    -- Extract the min and max from a string like "75-140" or "75-140%"
    local minStr, maxStr = string.match(tostring(baseString), "^(%d+)%-(%d+)%%?$")
    if not minStr or not maxStr then
        return tostring(baseString) -- Return as-is if it's not a range format
    end
    
    level = math.clamp(level, 0, 100)
    local min = tonumber(minStr)
    local max = tonumber(maxStr)
    local totalGrowth = max - min
    
    -- 50% of the growth comes from normal levels, 50% comes from milestone jumps every 10 levels
    local regularGrowth = (totalGrowth * 0.5) / 100
    local milestoneGrowth = (totalGrowth * 0.5) / 10
    
    local milestonesPassed = math.floor(level / 10)
    
    local currentVal = min + (level * regularGrowth) + (milestonesPassed * milestoneGrowth)
    
    if statValue then
        -- Return the calculated raw value based on the stat
        local finalStat = math.floor((currentVal / 100) * statValue)
        return tostring(finalStat)
    else
        -- Check if original string had a '%' to append it back, otherwise return flat integer
        local hasPercent = string.find(tostring(baseString), "%%")
        if hasPercent then
            currentVal = math.floor(currentVal * 10 + 0.5) / 10
            return tostring(currentVal) .. "%"
        else
            return tostring(math.floor(currentVal))
        end
    end
end

return TurnManager