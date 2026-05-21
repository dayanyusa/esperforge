local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

-- Load our Data Modules
local DataFolder = ReplicatedStorage:WaitForChild("Data")
local Weapons = require(DataFolder:WaitForChild("WeaponsData"))
local Actions = require(DataFolder:WaitForChild("ActionsData"))
local UnitStats = require(ReplicatedStorage:WaitForChild("UnitStats"))

-- Load UIManager (We will need to add Action hooks to it later)
local UIManager = require(script.Parent:WaitForChild("UIManager"))
local TurnManager = require(script.Parent:WaitForChild("TurnManager"))
local ReactionManager = require(script.Parent:WaitForChild("ReactionManager"))
local DamageCalculator = require(script.Parent:WaitForChild("DamageCalculator"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Game States
local inSession = false
local isActionMode = false
local pendingTarget = nil

local currentAction = nil -- Stores the specific action or weapon being used

local function showFloatingText(targetPart, text, color)
    if not targetPart then return end

    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.new(0, 100, 0, 50)
    -- Add a slight random offset so multiple numbers don't overlap perfectly
    billboard.StudsOffset = Vector3.new(math.random(-15, 15) / 10, 2, math.random(-15, 15) / 10)
    billboard.AlwaysOnTop = true
    billboard.Adornee = targetPart
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = tostring(text)
    label.TextColor3 = color or Color3.fromRGB(255, 80, 80)
    label.TextScaled = true
    label.Font = Enum.Font.GothamBlack
    label.TextStrokeTransparency = 0
    label.Parent = billboard
    
    billboard.Parent = targetPart

    -- Animate it floating up and fading out
    local tweenInfo = TweenInfo.new(1, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
    local moveTween = TweenService:Create(billboard, tweenInfo, { StudsOffset = billboard.StudsOffset + Vector3.new(0, 4, 0) })
    local fadeTween = TweenService:Create(label, tweenInfo, { TextTransparency = 1, TextStrokeTransparency = 1 })
    
    moveTween:Play()
    fadeTween:Play()
    Debris:AddItem(billboard, 1.1) -- Clean up after animation finishes
end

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
                Target = "1 unit",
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

-- Extracted generic execution logic so both manual actions and automatic Reactions can use it
local function executeEffects(executingAction, executingTarget, pStats, char, actionLevel)
    task.spawn(function()
        local targetHumanoid = executingTarget:FindFirstChildOfClass("Humanoid")
        local myHumanoid = char and char:FindFirstChild("Humanoid")
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        local targetRoot = executingTarget:FindFirstChild("HumanoidRootPart") or executingTarget.PrimaryPart or executingTarget:FindFirstChildWhichIsA("BasePart", true)
        
        if not executingAction.Effects then return end

        for _, effectData in ipairs(executingAction.Effects) do
            local targetUnit = (effectData.Target == "self") and char or executingTarget
            local targetStats = (effectData.Target == "self") and pStats or TurnManager.GetEnemyStats(targetUnit)
            local effectTargetHumanoid = targetUnit:FindFirstChildOfClass("Humanoid")

            if effectData.Type == "MoveToTarget" then
                if targetUnit ~= char and myHumanoid and myRoot and targetRoot then
                    local stopDist = effectData.StopDistance or 4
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
                if effectTargetHumanoid then
                    -- Extract base action damage without stats scaling it yet, DamageCalculator will handle it!
                    local baseDamageStr = TurnManager.CalculateScaling(effectData.Value, actionLevel)
                    local baseDamageVal = tonumber((string.gsub(baseDamageStr, "%%", ""))) or 10
                    
                    local damageType = (effectData.ScalingStat == "MagicPower") and "Magic" or "Physical"
                    local tStats = targetStats or { Defense = 0, MagicDefense = 0, ActiveEffects = {} }
                    
                    local finalDamage = DamageCalculator.Calculate(pStats, tStats, baseDamageVal, damageType)
                    
                    effectTargetHumanoid:TakeDamage(finalDamage)
                    
                    local targetPart = targetUnit.PrimaryPart or targetUnit:FindFirstChildWhichIsA("BasePart", true)
                    showFloatingText(targetPart, finalDamage, Color3.fromRGB(255, 60, 60))
                    
                    local healthBar = targetUnit:FindFirstChild("HealthBar", true)
                    if healthBar then
                        local fill = healthBar:FindFirstChild("Fill", true)
                        if fill then fill.Size = UDim2.new(math.clamp(effectTargetHumanoid.Health / effectTargetHumanoid.MaxHealth, 0, 1), 0, 1, 0) end
                    end
                    print(string.format("[ActionManager] Dealt %d final damage to %s", finalDamage, targetUnit.Name))
                end

            elseif effectData.Type == "ApplyBuff" or effectData.Type == "ApplyDebuff" then
                if targetStats then
                    local statVal = effectData.ScalingStat and targetStats[effectData.ScalingStat] or nil
                    local effectValStr = TurnManager.CalculateScaling(effectData.Value, actionLevel, statVal)
                    local effectVal = tonumber((string.gsub(effectValStr, "%%", ""))) or 0
                    
                    local newEffect = {
                        Type = effectData.Type, Stat = effectData.Stat, Value = effectVal,
                        Modifier = effectData.Modifier, Duration = effectData.Duration, SourceAction = executingAction.Name,
                        TickOffCheck = effectData.TickOffCheck, Caster = char, TargetUnit = targetUnit, SpeedRange = pStats.Speed * 3
                    }
                    table.insert(targetStats.ActiveEffects, newEffect)
                    print(string.format("[ActionManager] Applied %s to %s: %s %s for %d turns", effectData.Type, targetUnit.Name, effectData.Stat, effectValStr, effectData.Duration))
                end

            elseif effectData.Type == "ApplyStatus" then
                if targetStats then
                    table.insert(targetStats.ActiveEffects, {Type = "Status", Status = effectData.Status, Duration = effectData.Duration, ChannelType = effectData.ChannelType, SourceAction = executingAction.Name})
                end
                if effectData.OnApply then effectData.OnApply(char) end
                print(string.format("[ActionManager] Applied Status to %s: [%s] for %d turns", targetUnit.Name, effectData.Status, effectData.Duration))

            elseif effectData.Type == "RestoreResource" then
                if targetStats and effectData.Resource == "Cost" then
                    local amount = tonumber((TurnManager.CalculateScaling(effectData.Value, actionLevel))) or 0
                    targetStats.CurrentCost = math.clamp(targetStats.CurrentCost + amount, 0, targetStats.CostRegenLimit)
                    UIManager.UpdatePlayerStatsUI()
                end
            end
        end
    end)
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
        
        if actionData.ReactionTrigger then
            UIManager.ShowWarning("This is a Reaction and triggers automatically!")
            UIManager.SetActionModeActive(false)
            return
        end
        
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
        if currentAction.Target == "self" then
            pendingTarget = player.Character -- Auto-target self
        end
        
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
            
            -- Check and break any active Channeling of the same Type
            if currentAction.Type then
                local brokenSources = {}
                local remainingEffects = {}
                for _, effect in ipairs(pStats.ActiveEffects) do
                    if effect.Status == "Channeling" and effect.ChannelType == currentAction.Type then
                        brokenSources[effect.SourceAction] = true
                        print("[ActionManager] Broke Channeling stance for:", effect.SourceAction)
                    else
                        table.insert(remainingEffects, effect)
                    end
                end
                -- Purge any buffs associated with the broken Channeling action
                local finalEffects = {}
                for _, effect in ipairs(remainingEffects) do
                    if not effect.SourceAction or not brokenSources[effect.SourceAction] then
                        table.insert(finalEffects, effect)
                    end
                end
                pStats.ActiveEffects = finalEffects
            end
            
            local executingAction = currentAction
            local executingTarget = pendingTarget
            local actionLevel = level
            
            cancelActionMode()
            UIManager.SetActionModeActive(false)
            UIManager.UpdatePlayerStatsUI()
            
            print("[ActionManager] Executing", executingAction.Name, "on", executingTarget.Name)
            
            executeEffects(executingAction, executingTarget, pStats, player.Character, actionLevel)
        else
            UIManager.ShowWarning("Please select a target first!")
        end
    elseif inSession and not isActionMode then
        UIManager.ShowWarning("Please select an action first!")
    end 
end)

-- Listen for automatic reactions!
ReactionManager.ReactionTriggered.Event:Connect(function(triggerData)
    print("[ActionManager] Automatically Executing Reaction:", triggerData.ActionName)
    local level = triggerData.CasterStats.ActionLevels and triggerData.CasterStats.ActionLevels[triggerData.ActionName] or 0
    executeEffects(triggerData.ActionData, triggerData.Target, triggerData.CasterStats, triggerData.Caster, level)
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
            
            if not canAct or currentAction.Target == "self" then return end
            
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