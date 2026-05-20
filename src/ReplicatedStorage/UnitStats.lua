local UnitStats = {
    Player = {
        StarterClass = "Guard",
        ClassLevels = {
            ["Guard"] = 1,
            ["Justiciar"] = 1,
            ["Knight"] = 1
        },
        
        EquippedWeapon = "Iron Sword",
        
        EquippedActions = {"Quick Bash", "Double Slash", "Guard Pose", "Inspiration", "Maim", "Charging Strike"},
        ActionLevels = { ["Quick Bash"] = 5, ["Double Slash"] = 12, ["Guard Pose"] = 2 } -- Standard Upgrades
    }
}

return UnitStats