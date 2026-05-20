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
local TurnManager = require(script.Parent:WaitForChild("TurnManager"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Game States
local inSession = false
local isActionMode = false
local pendingTarget = nil

local currentAction = nil -- Stores the specific action or weapon being used

local function enterActionMode(actionName)
    if inSession then
        isActionMode = true
        if actionName == "Basic Attack" then
            local pStats = TurnManager.GetPlayerStats()
            local wpnRange = Weapons[pStats.EquippedWeapon] and Weapons[pStats.EquippedWeapon].Range or 10
            currentAction = {
                Name = "Basic Attack",
                Type = "Offensive",
                Cost = 15,
                Description = "Deals {Damage} physical.",
                Effects = { { Type = "DealDamage", ScalingStat = "PhysicalPower", Value = "100%", Target = "target" } },
                Range = wpnRange
            }
        else
            currentAction = Actions[actionName]
        end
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
        cancelActionMode()
    end
end)

UIManager.ActionSelectedEvent.Event:Connect(function(actionName)
    if inSession then
        local actionData = Actions[actionName]
        if not actionData then return end
        
        local pStats = TurnManager.GetPlayerStats()
        if actionData.Type == "Offensive" and pStats.UsedOffensive then
            UIManager.ShowWarning("Offensive action already used!")
            UIManager.SetActionModeActive(false)
            return
        elseif actionData.Type == "Movement" and pStats.UsedMovement then
            UIManager.ShowWarning("Movement action already used!")
            UIManager.SetActionModeActive(false)
            return
        elseif actionData.Type ~= "Offensive" and actionData.Type ~= "Movement" and pStats.UsedOther then
            UIManager.ShowWarning("Other action already used!")
            UIManager.SetActionModeActive(false) -- Reset UI immediately
            return
        end
        
        UIManager.SetActionModeActive(true)
        enterActionMode(actionName)
    end
end)

UIManager.AttackEvent.Event:Connect(function()
    if inSession then
        local pStats = TurnManager.GetPlayerStats()
        if pStats.UsedOffensive then
            UIManager.ShowWarning("Offensive action already used!")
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
            local pStats = TurnManager.GetPlayerStats()
            local level = pStats.ActionLevels and pStats.ActionLevels[currentAction.Name] or 0
            
            -- Calculate Cost
            local rawCost = currentAction.MPCost or currentAction.Cost
            local scaledCostStr = TurnManager.CalculateScaling(rawCost, level)
            local actualCost = tonumber((string.gsub(scaledCostStr, "%%", ""))) or 0
            
            -- Check if player can afford it
            if currentAction.MPCost then
                if pStats.MP < actualCost then
                    UIManager.ShowWarning("Not enough MP!")
                    return
                end
                pStats.MP -= actualCost
            else
                if pStats.CurrentCost < actualCost then
                    UIManager.ShowWarning("Not enough Cost!")
                    return
                end
                pStats.CurrentCost -= actualCost
            end
            
            if currentAction.Type == "Offensive" then
                pStats.UsedOffensive = true
            elseif currentAction.Type == "Movement" then
                pStats.UsedMovement = true
                UIManager.SetMoveButtonEnabled(false) -- Prevent standard move as well
            else
                pStats.UsedOther = true
            end
            
            local executingAction = currentAction
            local executingTarget = pendingTarget
            local actionLevel = level
            
            cancelActionMode()
            UIManager.SetActionModeActive(false)
            UIManager.UpdatePlayerStatsUI()
            
            print("[ActionManager] Executing", executingAction.Name, "on", executingTarget.Name)
            
            -- Spawn a task to handle physical execution so it doesn't freeze the UI
            task.spawn(function()
                local targetHumanoid = executingTarget:FindFirstChildOfClass("Humanoid")
                local char = player.Character
                local myHumanoid = char and char:FindFirstChild("Humanoid")
                local myRoot = char and char:FindFirstChild("HumanoidRootPart")
                local targetRoot = executingTarget:FindFirstChild("HumanoidRootPart") or executingTarget.PrimaryPart or executingTarget:FindFirstChildWhichIsA("BasePart", true)
                
                if not executingAction.Effects then return end

                for _, effectData in ipairs(executingAction.Effects) do
                    local targetUnit = (effectData.Target == "self") and char or executingTarget
                    local targetStats = (effectData.Target == "self") and pStats or nil -- TODO: Get enemy stats
                    local targetHumanoid = targetUnit:FindFirstChildOfClass("Humanoid")

                    if effectData.Type == "MoveToTarget" then
                        if targetUnit ~= char and myHumanoid and myRoot and targetRoot then
                            local stopDist = effectData.StopDistance or 4
                            
                            -- Flatten the positions to purely X and Z axes to avoid math that points underground/into the air
                            local myFlatPos = Vector3.new(myRoot.Position.X, 0, myRoot.Position.Z)
                            local targetFlatPos = Vector3.new(targetRoot.Position.X, 0, targetRoot.Position.Z)
                            
                            local distance = (myFlatPos - targetFlatPos).Magnitude
                            if distance > stopDist then
                                local direction = (myFlatPos - targetFlatPos).Unit
                                local destinationFlat = targetFlatPos + (direction * stopDist)
                                local destination = Vector3.new(destinationFlat.X, myRoot.Position.Y, destinationFlat.Z)
                                
                                myHumanoid:MoveTo(destination)
                                myHumanoid.MoveToFinished:Wait()
                            end
                        end

                    elseif effectData.Type == "DealDamage" then
                        if targetHumanoid then
                            local statVal = effectData.ScalingStat and pStats[effectData.ScalingStat] or nil
                            local damageValStr = TurnManager.CalculateScaling(effectData.Value, actionLevel, statVal)
                            local damageVal = tonumber((string.gsub(damageValStr, "%%", ""))) or 10
                            
                            targetHumanoid:TakeDamage(damageVal)
                            
                            local healthBar = targetUnit:FindFirstChild("HealthBar", true)
                            if healthBar then
                                local fill = healthBar:FindFirstChild("Fill", true)
                                if fill then fill.Size = UDim2.new(math.clamp(targetHumanoid.Health / targetHumanoid.MaxHealth, 0, 1), 0, 1, 0) end
                            end
                            print(string.format("[ActionManager] Dealt %d damage to %s", damageVal, targetUnit.Name))
                        end

                    elseif effectData.Type == "ApplyBuff" or effectData.Type == "ApplyDebuff" then
                        if targetStats then -- Only works on player for now
                            local statVal = effectData.ScalingStat and targetStats[effectData.ScalingStat] or nil
                            local effectValStr = TurnManager.CalculateScaling(effectData.Value, actionLevel, statVal)
                            local effectVal = tonumber((string.gsub(effectValStr, "%%", ""))) or 0
                            
                            local newEffect = {
                                Stat = effectData.Stat,
                                Value = effectVal,
                                Modifier = effectData.Modifier, -- e.g. "Percent" or "Flat"
                                Duration = effectData.Duration
                            }
                            table.insert(targetStats.ActiveEffects, newEffect)
                            print(string.format("[ActionManager] Applied %s to %s: %s %s for %d turns", effectData.Type, targetUnit.Name, effectData.Stat, effectValStr, effectData.Duration))
                        end

                    elseif effectData.Type == "ApplyStatus" then
                        -- Similar to buffs, but just a named status
                        print(string.format("[ActionManager] Applied Status to %s: [%s] for %d turns", targetUnit.Name, effectData.Status, effectData.Duration))

                    elseif effectData.Type == "RestoreResource" then
                        if targetStats and effectData.Resource == "Cost" then
                            local valStr = TurnManager.CalculateScaling(effectData.Value, actionLevel)
                            local amount = tonumber(valStr) or 0
                            targetStats.CurrentCost = math.clamp(targetStats.CurrentCost + amount, 0, targetStats.CostRegenLimit)
                            UIManager.UpdatePlayerStatsUI()
                            print(string.format("[ActionManager] Restored %d %s to %s", amount, effectData.Resource, targetUnit.Name))
                        end
                    end
                end
            end)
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
        local pStats = TurnManager.GetPlayerStats()
        if inSession and isActionMode and pStats and currentAction then
            local canAct = false
            if currentAction.Type == "Offensive" and not pStats.UsedOffensive then canAct = true
            elseif currentAction.Type == "Movement" and not pStats.UsedMovement then canAct = true
            elseif currentAction.Type ~= "Offensive" and currentAction.Type ~= "Movement" and not pStats.UsedOther then canAct = true
            end
            
            if not canAct then return end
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
                    local targetHumanoid = targetModel and targetModel:FindFirstChildOfClass("Humanoid")
                    
                    if targetModel then
                        local isLivingHumanoid = targetHumanoid and targetHumanoid.Health > 0
                        local isTargetPractice = targetModel.Name == "TargetPractice"
                        
                        if isLivingHumanoid or isTargetPractice then
                            local targetRoot = targetModel:FindFirstChild("HumanoidRootPart") or targetModel.PrimaryPart or targetModel:FindFirstChildWhichIsA("BasePart", true)
                            local distance = targetRoot and (rootPart.Position - targetRoot.Position).Magnitude or math.huge
                            
                            local maxRange = currentAction.Range or 10
                            if distance <= maxRange then
                                pendingTarget = targetModel
                                print("[ActionManager] Target selected:", targetModel.Name)
                            else
                                UIManager.ShowWarning("Target is out of range!")
                            end
                        end
                    end
                end
            end
        end
    end
end)