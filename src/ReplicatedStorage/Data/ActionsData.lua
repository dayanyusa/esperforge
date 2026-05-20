local Actions = {
    ["Quick Bash"] = {
        Name = "Quick Bash",
        Cost = 15,
        Type = "Other",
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
        Description = "Take {DamageReduction} less damage until next turn, gain [Taunt]. Channel.",
        Range = 0,
        Effects = {
            { Type = "ApplyBuff", Stat = "DamageReduction", Value = "10-40%", Duration = 1, Target = "self" },
            { Type = "ApplyStatus", Status = "Taunt", Duration = 1, Target = "self" },
            { Type = "ApplyStatus", Status = "Channeling", Duration = 1, Target = "self" }
        }
    },

    ["Rush Dash"] = {
        Name = "Rush Dash",
        Cost = 25,
        Type = "Defensive",
        Description = "Take {DamageReduction} less damage until next turn, gain [Taunt]. Channel.",
        Range = 15,
        Effects = {
            { Type = "ApplyBuff", Stat = "DamageReduction", Value = "10-40%", Duration = 1, Target = "self" },
            { Type = "ApplyStatus", Status = "Taunt", Duration = 1, Target = "self" },
            { Type = "ApplyStatus", Status = "Channeling", Duration = 1, Target = "self" }
        }
    },
    
    ["Inspiration"] = {
        Name = "Inspiration",
        Cost = "40-15", -- The cost drops from 40 AP to 15 AP as you upgrade it!
        Type = "Support",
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
        Description = "Reduce defense by {DefenseReduction}, until they move outside your speed range",
        Range = 15,
        Effects = {
            { Type = "ApplyDebuff", Stat = "Defense", Modifier = "Percent", Value = "10-30%", Duration = -1, Target = "target" } -- Duration -1 is a special case
        }
    },
}

-- We need to add placeholders for the new effect variables so the UI can display them.
-- This is a workaround for the string replacement system to find the values inside the Effects table.
Actions["Guard Pose"].DamageReduction = Actions["Guard Pose"].Effects[1].Value
Actions["Rush Dash"].DamageReduction = Actions["Rush Dash"].Effects[1].Value
Actions["Inspiration"].CostRestore = Actions["Inspiration"].Effects[1].Value
Actions["Charging Strike"].Damage = Actions["Charging Strike"].Effects[2].Value
Actions["Maim"].DefenseReduction = Actions["Maim"].Effects[1].Value
Actions["Quick Bash"].Damage = Actions["Quick Bash"].Effects[1].Value
Actions["Double Slash"].Damage = Actions["Double Slash"].Effects[1].Value

return Actions