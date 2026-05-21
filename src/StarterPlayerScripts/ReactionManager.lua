local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ActionsData = require(ReplicatedStorage:WaitForChild("Data"):WaitForChild("ActionsData"))
local TurnManager = require(script.Parent:WaitForChild("TurnManager"))

local ReactionManager = {
    ReactionTriggered = Instance.new("BindableEvent")
}

-- Centralized function to evaluate if any units have a reaction to a specific event
function ReactionManager.CheckTrigger(triggerType, context)
    if triggerType == "OnPass" then
        local movingUnit = context.MovingUnit
        local targetPos = context.Position
        
        -- 1. Check Player's reactions (e.g. against an enemy moving)
        local pStats = TurnManager.GetPlayerStats()
        local playerChar = game.Players.LocalPlayer.Character
        
        -- We only evaluate if the moving unit is NOT the player
        if pStats and movingUnit ~= playerChar then
            for _, actionName in ipairs(pStats.EquippedActions) do
                local actionData = ActionsData[actionName]
                
                if actionData and actionData.ReactionTrigger == "OnPass" then
                    local root = playerChar and playerChar:FindFirstChild("HumanoidRootPart")
                    if root then
                        local dist = (root.Position - targetPos).Magnitude
                        
                        -- If the moving unit steps into the reaction's threat range
                        if dist <= (actionData.Range or 15) then
                            print("[ReactionManager] 'OnPass' Triggered! Action:", actionName)
                            ReactionManager.ReactionTriggered:Fire({
                                ActionName = actionName,
                                Caster = playerChar,
                                CasterStats = pStats,
                                Target = movingUnit,
                                ActionData = actionData
                            })
                            return true -- Tell the caller that a reaction interrupted the action!
                        end
                    end
                end
            end
        end
        
        -- TODO: Loop through TurnManager.ActiveUnits.Enemies when implemented
    end
    
    return false
end

return ReactionManager