local Actions = {
    ["Basic Attack"] = {
        Name = "Basic Attack",
        Cost = 1, -- e.g., costs 1 Action Point (AP)
        Type = "Offensive",
        Effect = "Deals standard damage based on the currently equipped weapon.",
        Range = 0 -- 0 can act as a flag to use the Weapon's range instead
    },
    
    ["Fireball"] = {
        Name = "Fireball",
        Cost = 2,
        Type = "Offensive",
        Effect = "Hurls a ball of fire dealing 15 magical damage.",
        Range = 30
    },
    
    ["Heal"] = {
        Name = "Heal",
        Cost = 1,
        Type = "Support",
        Effect = "Restores 20 health points to an ally.",
        Range = 15
    }
}

return Actions