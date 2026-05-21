local ClassData = {
    -- ==========================================
    -- MAIN STARTER (Yields Basic Stats + Bonus Stats)
    -- ==========================================
    ["Guard"] = {
        Category = "MainStarter",
        MaxUpgrade = 5,
        -- Basic Stats are ONLY found in Main Starters and act as the character's base foundation
        BasicStats = { 
            HP = 240, 
            MP = 50, 
            PhysicalPower = 25, 
            MagicPower = 20, 
            Defense = 30, 
            MagicDefense = 30, 
            Speed = 4, 
            Endurance = 40, 
            Luck = 2 
        },
        -- Bonus Stats are gained at Level 1, and again every time the class is upgraded
        BonusStats = { 
            HP = 90, 
            Defense = 15,
            MagicDefense = 15, 
        },
        Passives = {
            [1] = "All alied inside 40 studs take 5% less damage",
            [2] = "All alied inside 40 studs take 10% less damage.",
            [3] = "All alied inside 40 studs take 15% less damage",
            [4] = "All alied inside 40 studs take 25% less damage",
            [5] = "All alied inside 40 studs take 40% less damage"
        },
        EquipmentProficiency = { "One-Handed Sword", "Shield" },
        ActionCards = {"Quick Bash", "Double Slash", "Guard Pose", "Rush Dash", "Inspiration"} -- Exactly 5 cards
    },
    
    -- ==========================================
    -- MAIN CLASS (Yields Bonus Stats only)
    -- ==========================================
    ["Justiciar"] = {
        Category = "MainClass",
        MaxUpgrade = 5,
        BonusStats = { 
            HP = 20, 
            PhysicalPower = 5, 
            Defense = 2 
        },
        Passives = {
            [1] = "On gaining shield, gain 1 [Immune]. On taking hinder, remove 1 [Immune] instead",
            [2] = "On gaining shield, gain 2 [Immune]. On taking hinder, remove 1 [Immune] instead",
            [3] = "On gaining shield, gain 4 [Immune]. On taking hinder, remove 1 [Immune] instead",
            [4] = "On gaining shield, gain 6 [Immune]. On taking hinder, remove 1 [Immune] instead",
            [5] = "On gaining shield, gain 8 [Immune]. On taking hinder, remove 1 [Immune] instead"
        },
        EquipmentProficiency = { "One-Handed Sword", "Two-Handed Sword" },
        ActionCards = {"Power Strike", "Cleave", "War Cry", "Tackle", "Endure"} -- Exactly 5 cards
    },

    -- ==========================================
    -- SUB CLASS (Max 3 Upgrades, Synergy with Main Class)
    -- ==========================================
    ["Knight"] = {
        Category = "SubClass",
        MaxUpgrade = 3,
        BonusStats = { 
            HP = 40, 
            PhysicalPower = 15 
        },
        Passives = {
            [1] = "Deal +10% damage to enemy directly front.",
            [2] = { RequiredMainClass = "Guard", Effect = "All alied inside 40 studs take 40% less damage and deal 10% extra damage" }, -- Synergy unlocks at upgrade 2
            [3] = "Deal +15% damage to enemy directly front." -- Final upgrade at 3
        },
        EquipmentProficiency = { "One-Handed Sword", "Shield" },
        ActionCards = {"Double Slash", "Charging Strike", "Maim"} -- Exactly 3 cards
    }
}

return ClassData