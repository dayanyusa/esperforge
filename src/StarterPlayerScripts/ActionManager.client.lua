local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Load our Data Modules
local DataFolder = ReplicatedStorage:WaitForChild("Data")
local Weapons = require(DataFolder:WaitForChild("WeaponsData"))
local Actions = require(DataFolder:WaitForChild("ActionsData"))
local UnitStats = require(ReplicatedStorage:WaitForChild("UnitStats"))

-- Load UIManager (We will need to add Action hooks to it later)
local UIManager = require(script.Parent:WaitForChild("UIManager"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Game States
local inSession = false
local isActionMode = false
local hasActedThisTurn = false
local pendingTarget = nil

local currentAction = nil -- Stores the specific action or weapon being used

local function enterActionMode(actionName)
    if inSession and not hasActedThisTurn then
        isActionMode = true
        currentAction = Actions[actionName]
        pendingTarget = nil
        print("[ActionManager] Selected Action:", actionName)
        -- TODO: Show an Action/Targeting GUI, update mouse cursor, show attack radius
    end
end

local function cancelActionMode()
    isActionMode = false
    currentAction = nil
    pendingTarget = nil
    -- TODO: Hide Action GUI, clear target highlights
end

-- Hook into Session Start to activate the manager
UIManager.StartEvent.Event:Connect(function()
    inSession = true
end)

UIManager.NextTurnEvent.Event:Connect(function()
    if inSession then
        hasActedThisTurn = false
        cancelActionMode()
    end
end)

UIManager.ActionSelectedEvent.Event:Connect(function(actionName)
    if inSession then
        if hasActedThisTurn then
            UIManager.ShowWarning("You have already acted this turn!")
            UIManager.SetActionModeActive(false) -- Reset UI immediately
            return
        end
        UIManager.SetActionModeActive(true)
        enterActionMode(actionName)
    end
end)

UIManager.AttackEvent.Event:Connect(function()
    if inSession then
        if hasActedThisTurn then
            UIManager.ShowWarning("You have already acted this turn!")
            return
        end
        UIManager.SetActionModeActive(true)
        enterActionMode("Basic Attack")
    end
end)

UIManager.ActionCancelEvent.Event:Connect(function()
    if inSession then
        cancelActionMode()
        UIManager.SetActionModeActive(false)
    end
end)

UIManager.ActionConfirmEvent.Event:Connect(function()
    if inSession and isActionMode and currentAction then
        if pendingTarget then
            print("[ActionManager] Executed", currentAction.Name, "on", pendingTarget.Name)
            -- TODO: Calculate cost, apply damage/effects
            hasActedThisTurn = true
            cancelActionMode()
            UIManager.SetActionModeActive(false)
        else
            UIManager.ShowWarning("Please select a target first!")
        end
    elseif inSession and not isActionMode then
        UIManager.ShowWarning("Please select an action first!")
    end
end)

-- Targeting and Execution Logic
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        if inSession and isActionMode and not hasActedThisTurn and currentAction then
            local character = player.Character
            local rootPart = character and character:FindFirstChild("HumanoidRootPart")
            
            if rootPart then
                local mousePos = UserInputService:GetMouseLocation()
                local ray = camera:ViewportPointToRay(mousePos.X, mousePos.Y)
                
                local raycastParams = RaycastParams.new()
                raycastParams.FilterDescendantsInstances = {character}
                raycastParams.FilterType = Enum.RaycastFilterType.Exclude
                
                local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, raycastParams)
                
                if result and result.Instance then
                    local targetModel = result.Instance:FindFirstAncestorOfClass("Model")
                    local targetHumanoid = targetModel and targetModel:FindFirstChild("Humanoid")
                    
                    if targetModel then
                        local isLivingHumanoid = targetHumanoid and targetHumanoid.Health > 0
                        local isTargetPractice = targetModel.Name == "TargetPractice"
                        
                        if isLivingHumanoid or isTargetPractice then
                            -- We clicked on a valid living target or practice dummy!
                            -- TODO: Calculate distance to ensure they are within currentAction.Range
                            pendingTarget = targetModel
                            print("[ActionManager] Target selected:", targetModel.Name)
                        end
                    end
                end
            end
        end
    end
end)