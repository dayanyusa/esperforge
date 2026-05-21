local DamageCalculator = {}

function DamageCalculator.Calculate(attackerStats, targetStats, actionPowerPercentage, damageType)
    -- Get Base Stats
    local casterStat = 0
    local targetDefStat = 0
    
    if damageType == "Physical" then 
        casterStat = attackerStats.PhysicalPower or 0
        targetDefStat = targetStats.Defense or 0
    elseif damageType == "Magic" then 
        casterStat = attackerStats.MagicPower or 0
        targetDefStat = targetStats.MagicDefense or 0
    end
    
    -- Calculate the base damage by taking the action's percentage of the caster's core stat
    local baseDamage = casterStat * (actionPowerPercentage / 100)
    
    -- ====================================================
    -- LAYER 1: Pure Damage
    -- ====================================================
    local damageBuffBonus = 0
    if attackerStats.ActiveEffects then
        for _, effect in ipairs(attackerStats.ActiveEffects) do
            if effect.Stat == "DamageBuff" and (effect.DamageType == nil or effect.DamageType == "All" or effect.DamageType == damageType) then
                if effect.Modifier == "Percent" then
                    damageBuffBonus += baseDamage * (effect.Value / 100)
                else
                    damageBuffBonus += effect.Value
                end
            end
        end
    end
    local pureDamage = baseDamage + damageBuffBonus

    -- ====================================================
    -- LAYER 2: Pure Defense (Damage Reduction on Target)
    -- ====================================================
    local pureDefense = 0
    if targetStats.ActiveEffects then
        for _, effect in ipairs(targetStats.ActiveEffects) do
            if effect.Stat == "DamageReduction" and (effect.DamageType == nil or effect.DamageType == "All" or effect.DamageType == damageType) then
                -- Damage Reduction is typically a percentage of incoming damage
                if effect.Modifier == "Percent" or not effect.Modifier then
                    pureDefense += pureDamage * (effect.Value / 100)
                else
                    pureDefense += effect.Value
                end
            end
        end
    end

    -- ====================================================
    -- LAYER 3: True Damage
    -- ====================================================
    local trueDamage = pureDamage - pureDefense
    if trueDamage < 0 then trueDamage = 0 end

    -- ====================================================
    -- LAYER 4: Final Damage
    -- ====================================================
    local finalDamage = trueDamage - targetDefStat
    if finalDamage < 1 then finalDamage = 1 end -- Ensure attacks deal at least 1 damage

    return math.floor(finalDamage)
end

return DamageCalculator