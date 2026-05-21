local EnemyData = {
    ["TargetPractice"] = {
        Name = "Target Practice",
        Stats = {
            HP = 1000,
            MaxHP = 1000,
            MP = 0,
            MaxMP = 0,
            PhysicalPower = 10,
            MagicPower = 0,
            Defense = 5, -- Giving it 5 base defense so you can see Layer 4 math in action!
            MagicDefense = 0,
            Speed = 2,
            Endurance = 0,
            Luck = 0
        },
        EquippedActions = {}, -- For future Enemy AI integration
    }
}

return EnemyData