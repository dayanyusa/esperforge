local Actions = {
    ["Quick Bash"] = {
        Name = "Quick Bash",
        Cost = 15,
        Type = "Other",
        Target = "1 unit",
        ReactionTrigger = "OnPass", -- Tells the ActionManager this cannot be cast manually
        Description = "Reaction: On pass, deal {Damage} physical, inflict [Stun]",
        Range = 15,
        Effects = {
            { Type = "DealDamage", ScalingStat = "PhysicalPower", Value = "40-80%", Target = "target" },
            { Type = "ApplyStatus", Status = "Stun", Duration = 1, Target = "target" }
        }
    },
    
    ["Double Slash"] = {
        Name = "Double Slash",
        Cost = 20,
        Type = "Offensive",
        Target = "1 unit",
        Description = "Deals {Damage} physical.",
        Range = 10,
        Effects = {
            { Type = "DealDamage", ScalingStat = "PhysicalPower", Value = "50-110%", Target = "target" }
        }
    },
    
    ["Guard Pose"] = {
        Name = "Guard Pose",
        Cost = 30,
        Type = "Defensive",
        Target = "self",
        Description = "Take {DamageReduction} less damage until next turn, gain [Taunt]. Channel.",
        Range = 0,
        Effects = {
            { Type = "ApplyBuff", Stat = "DamageReduction", Value = "10-40%", Duration = 1, Target = "self" },
            { 
                Type = "ApplyStatus", Status = "Taunt", Duration = 1, Target = "self",
                OnApply = function(caster)
                    -- Hardcoded Taunt logic: Caster gains buff. Map-wide debuff to enemies: deal -40% damage to others, +20% damage to caster.
                    print("[ActionsData] Taunt activated! Enemies deal -40% damage to others, +20% damage to", caster.Name)
                end
            },
            { Type = "ApplyStatus", Status = "Channeling", ChannelType = "Defensive", Duration = 1, Target = "self" }
        }
    },

    ["Rush Dash"] = {
        Name = "Rush Dash",
        Cost = 25,
        Type = "Movement",
        Target = "1 unit",
        Description = "Move to Range, deal {Damage} physical, gain [Taunt].",
        Range = 15,
        Effects = {
            { Type = "MoveToTarget", StopDistance = 4, Target = "target" },
            { Type = "DealDamage", ScalingStat = "PhysicalPower", Value = "10-50%", Target = "target" },
            { 
                Type = "ApplyStatus", Status = "Taunt", Duration = 1, Target = "self",
                OnApply = function(caster)
                    -- Hardcoded Taunt logic: Caster gains buff. Map-wide debuff to enemies: deal -40% damage to others, +20% damage to caster.
                    print("[ActionsData] Taunt activated! Enemies deal -40% damage to others, +20% damage to", caster.Name)
                end
            },
        }
    },
    
    ["Inspiration"] = {
        Name = "Inspiration",
        Cost = "40-15", -- The cost drops from 40 AP to 15 AP as you upgrade it!
        Type = "Support",
        Target = "1 unit",
        Description = "Give {CostRestore} Cost to other unit",
        Range = 15,
        Effects = {
            { Type = "RestoreResource", Resource = "Cost", Value = "5-40", Target = "target" }
        }
    },

    ["Charging Strike"] = {
        Name = "Charging Strike",
        Cost = 20,
        Type = "Movement",
        Target = "1 unit",
        Description = "Move, deal {Damage} physical on the first contact",
        Range = 20,
        Effects = {
            { Type = "MoveToTarget", StopDistance = 4, Target = "target" },
            { Type = "DealDamage", ScalingStat = "PhysicalPower", Value = "65-110%", Target = "target" }
        }
    },

    ["Maim"] = {
        Name = "Maim",
        Cost = 20,
        Type = "Offensive",
        Target = "1 unit",
        Description = "Reduce defense by {DefenseReduction}, until they move outside your speed range",
        Range = 15,
        Effects = {
            { 
                Type = "ApplyDebuff", Stat = "Defense", Modifier = "Percent", Value = "10-30%", Duration = 1, Target = "target",
                TickOffCheck = function(effect)
                    if effect.Caster and effect.TargetUnit then
                        local cRoot = effect.Caster:FindFirstChild("HumanoidRootPart")
                        local tRoot = effect.TargetUnit:FindFirstChild("HumanoidRootPart")
                        if cRoot and tRoot then
                            local dist = (cRoot.Position - tRoot.Position).Magnitude
                            if dist <= (effect.SpeedRange or 15) then
                                return true -- Refresh duration! They are still in range.
                            end
                        end
                    end
                    return false -- Target escaped, let it expire.
                end
            }
        }
    },
}

-- We need to add placeholders for the new effect variables so the UI can display them.
-- This is a workaround for the string replacement system to find the values inside the Effects table.
Actions["Guard Pose"].DamageReduction = Actions["Guard Pose"].Effects[1].Value
Actions["Rush Dash"].Damage = Actions["Rush Dash"].Effects[2].Value
Actions["Inspiration"].CostRestore = Actions["Inspiration"].Effects[1].Value
Actions["Charging Strike"].Damage = Actions["Charging Strike"].Effects[2].Value
Actions["Maim"].DefenseReduction = Actions["Maim"].Effects[1].Value
Actions["Quick Bash"].Damage = Actions["Quick Bash"].Effects[1].Value
Actions["Double Slash"].Damage = Actions["Double Slash"].Effects[1].Value

return Actions