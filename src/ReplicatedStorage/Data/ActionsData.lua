local Actions = {
    ["Quick Bash"] = {
        Name = "Quick Bash",
        Cost = 15, -- e.g., costs 1 Action Point (AP)
        Type = "Other",
        ScalingStat = "PhysicalPower",
        Damage = "40-80%",
        Target = "1 unit",
        Effect = "Reaction: On pass, deal {Damage} physical, inflict [Stun]",
        Range = 15 -- 0 can act as a flag to use the Weapon's range instead
    },
    
    ["Double Slash"] = {
        Name = "Double Slash",
        Cost = 20,
        Type = "Offensive",
        ScalingStat = "PhysicalPower",
        Damage = "50-110%",
        Target = "1 unit",
        Effect = "Deals {Damage} physical.",
        Range = 10
    },
    
    ["Guard Pose"] = {
        Name = "Guard Pose",
        Cost = 30,
        Type = "Defensive",
        ScalingStat = nil,
        LessDamage = "10-40%",
        Target = "self",
        Effect = "Take {LessDamage} less damage until next turn, gain [Taunt]. Channel.",
        Range = 0
    },

    ["Rush Dash"] = {
        Name = "Rush Dash",
        Cost = 25,
        Type = "Defensive",
        ScalingStat = nil,
        LessDamage = "10-40%",
        Target = "self",
        Effect = "Take {LessDamage} less damage until next turn, gain [Taunt]. Channel.",
        Range = 15
    },
    
    ["Inspiration"] = {
        Name = "Inspiration",
        Cost = "5-40", -- E.g., The cost drops from 40 AP to 15 AP as you upgrade it!
        Type = "Support", -- 'Support' might fit better here!
        ScalingStat = nil,
        Target = "self",
        GrantedCost = "5-40",
        Effect = "Give {GrantedCost} Cost to other unit",
        Range = 15
    },

    ["Charging Strike"] = {
        Name = "Charging Strike",
        Cost = 20,
        Type = "Movement",
        ScalingStat = "PhysicalPower",
        Target = "1 unit",
        Damage = "65-110%",
        Effect = "Move, deal {Damage} physical on the first contact",
        Range = 20
    },

    ["Maim"] = {
        Name = "Maim",
        Cost = 20,
        Type = "Offensive",
        ScalingStat = nil,
        Target = "1 unit",
        ReduceDefense = "10-30%",
        Effect = "Reduce defense by {ReduceDefense}, until they move outside your speed range",
        Range = 15
    },
}

return Actions