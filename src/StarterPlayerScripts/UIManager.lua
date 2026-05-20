local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TurnManager = require(script.Parent:WaitForChild("TurnManager"))
local ActionsData = require(ReplicatedStorage:WaitForChild("Data"):WaitForChild("ActionsData"))

local UIManager = {
    StartEvent = Instance.new("BindableEvent"),
    MoveEvent = Instance.new("BindableEvent"),
    ConfirmEvent = Instance.new("BindableEvent"),
    CancelEvent = Instance.new("BindableEvent"),
    NextTurnEvent = Instance.new("BindableEvent"),
    ActionSelectedEvent = Instance.new("BindableEvent"),
    AttackEvent = Instance.new("BindableEvent"),
    ActionConfirmEvent = Instance.new("BindableEvent"),
    ActionCancelEvent = Instance.new("BindableEvent"),
}

UIManager.isMoveMode = false
UIManager.isActionMode = false

local ActionCardTemplate = ReplicatedStorage:WaitForChild("ActionCardTemplate")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local mainMenuGUI = playerGui:WaitForChild("MainMenuGUI")
local playTestGUI = playerGui:WaitForChild("PlayTestGUI")

local startButton = mainMenuGUI:WaitForChild("StartButton")
local moveButton = playTestGUI:WaitForChild("MoveButton")
local attackButton = playTestGUI:WaitForChild("AttackButton")
local cancelButton = playTestGUI:WaitForChild("CancelButton")
local nextTurnButton = playTestGUI:WaitForChild("NextTurnButton")
local playTestWarning = playTestGUI:FindFirstChild("WarningLabel")

local actionCardContainer = playTestGUI:WaitForChild("ActionCardContainer")
local statsContainer = playTestGUI:FindFirstChild("StatsContainer")

local originalMoveButtonColor
local originalNextTurnButtonColor

function UIManager.Init()
    mainMenuGUI.Enabled = false
    playTestGUI.Enabled = false
    cancelButton.Visible = false
    
    if playTestWarning then
        playTestWarning.Visible = false
        playTestWarning.TextColor3 = Color3.fromRGB(255, 0, 0)
    end
    
    originalMoveButtonColor = moveButton.BackgroundColor3
    originalNextTurnButtonColor = nextTurnButton.BackgroundColor3

    startButton.MouseButton1Click:Connect(function()
        UIManager.StartEvent:Fire()
    end)

    moveButton.MouseButton1Click:Connect(function()
        if UIManager.isMoveMode then
            UIManager.ConfirmEvent:Fire()
        else
            UIManager.MoveEvent:Fire()
        end
    end)

    cancelButton.MouseButton1Click:Connect(function()
        if UIManager.isMoveMode then
            UIManager.CancelEvent:Fire()
        end
        if UIManager.isActionMode then
            UIManager.ActionCancelEvent:Fire()
        end
    end)

    nextTurnButton.MouseButton1Click:Connect(function()
        UIManager.NextTurnEvent:Fire()
    end)

    attackButton.MouseButton1Click:Connect(function()
        if UIManager.isActionMode then
            UIManager.ActionConfirmEvent:Fire()
        else
            UIManager.AttackEvent:Fire()
        end
    end)
end

function UIManager.SetMainMenuVisible(isVisible)
    mainMenuGUI.Enabled = isVisible
end

function UIManager.StartSession()
    mainMenuGUI.Enabled = false
    playTestGUI.Enabled = true
end

function UIManager.UpdateUIState()
    if UIManager.isMoveMode then
        moveButton.Text = "Confirm"
        cancelButton.Visible = true
    else
        moveButton.Text = "Move"
    end
    
    if UIManager.isActionMode then
        attackButton.Text = "Confirm"
        cancelButton.Visible = true
    else
        attackButton.Text = "Attack"
    end
    
    if not UIManager.isMoveMode and not UIManager.isActionMode then
        cancelButton.Visible = false
        nextTurnButton.Interactable = true
        nextTurnButton.BackgroundColor3 = originalNextTurnButtonColor
        
        for _, child in ipairs(actionCardContainer:GetChildren()) do
            local outline = child:FindFirstChild("SelectionOutline")
            if outline then outline:Destroy() end
        end
        
        for _, child in ipairs(playTestGUI:GetChildren()) do
            if child.Name == "CardTemplate" then child.Visible = false end
        end
    else
        nextTurnButton.Interactable = false
        nextTurnButton.BackgroundColor3 = Color3.fromRGB(120, 120, 120) -- Grayed out disabled color
    end
end

function UIManager.SetMoveModeActive(isActive)
    if isActive and UIManager.isActionMode then
        UIManager.ActionCancelEvent:Fire() -- Exclusively allow one mode at a time
    end
    UIManager.isMoveMode = isActive
    UIManager.UpdateUIState()
    
    if playTestWarning then playTestWarning.Visible = false end
end

function UIManager.SetActionModeActive(isActive)
    if isActive and UIManager.isMoveMode then
        UIManager.CancelEvent:Fire() -- Exclusively allow one mode at a time
    end
    UIManager.isActionMode = isActive
    UIManager.UpdateUIState()
    
    if playTestWarning then playTestWarning.Visible = false end
end

function UIManager.ShowWarning(message)
    if playTestWarning then
        playTestWarning.Text = message
        playTestWarning.Visible = true
    end
    
    task.delay(3, function()
        if playTestWarning and playTestWarning.Text == message then
            playTestWarning.Visible = false
        end
    end)
end

function UIManager.SetMoveButtonEnabled(isEnabled)
    moveButton.Interactable = isEnabled
    if isEnabled then
        moveButton.BackgroundColor3 = originalMoveButtonColor
    else
        moveButton.BackgroundColor3 = Color3.fromRGB(120, 120, 120) -- Grayed out disabled color
    end
end

function UIManager.PopulateActions()
    local function clearContainer(container)
        for _, child in ipairs(container:GetChildren()) do
            if not child:IsA("UIListLayout") and not child:IsA("UIGridLayout") then
                child:Destroy()
            end
        end
    end

    clearContainer(actionCardContainer)
    
    local gridLayout = actionCardContainer:FindFirstChild("UIGridLayout") or Instance.new("UIGridLayout")
    gridLayout.CellPadding = UDim2.new(0, 0, 0, 0)
    gridLayout.CellSize = UDim2.new(0.13, 0, 1, 0)
    gridLayout.Parent = actionCardContainer

    -- Also clear the dynamically re-parented CardTemplates
    for _, child in ipairs(playTestGUI:GetChildren()) do
        if child.Name == "CardTemplate" then child:Destroy() end
    end

    local pStats = TurnManager.GetPlayerStats()
    if not pStats then return end

    for _, actionName in ipairs(pStats.EquippedActions) do
        local actionData = ActionsData[actionName]
        if actionData then
            local card = ActionCardTemplate:Clone()
            local cardTemplate = card:FindFirstChild("CardTemplate")
            local level = pStats.ActionLevels and pStats.ActionLevels[actionName] or 0
            local displayName = actionData.Name .. " +" .. tostring(level)
            
            local rawCost = actionData.MPCost or actionData.Cost
            local scaledCost = rawCost
            if pStats.ActionLevels then
                scaledCost = TurnManager.CalculateScaling(rawCost, level)
            end
            
            if actionData.Type == "Offensive" then
                card.BackgroundColor3 = Color3.fromRGB(255, 100, 100) -- Red
            elseif actionData.Type == "Movement" then
                card.BackgroundColor3 = Color3.fromRGB(100, 100, 255) -- Blue
            else
                card.BackgroundColor3 = Color3.fromRGB(255, 255, 100) -- Yellow for Defensive/Support/Other
            end
            
            -- Display the action name on the main card instead of the default "Button" text
            if card:IsA("TextButton") or card:IsA("TextLabel") then
                card.Text = actionData.Name
            end
            
            if cardTemplate then
                cardTemplate.Visible = false -- Hidden by default
                cardTemplate.ZIndex = 100 -- Prevents it from rendering behind the container backgrounds!
                
                if cardTemplate:FindFirstChild("NameLabel") then
                    cardTemplate.NameLabel.Text = displayName
                    if actionData.MPCost then
                        cardTemplate.CostLabel.Text = "MP Cost: " .. tostring(scaledCost)
                    else
                        cardTemplate.CostLabel.Text = "Cost: " .. tostring(scaledCost)
                    end
                    cardTemplate.EffectLabel.Text = string.gsub(actionData.Description or "", "{(%w+)}", function(key)
                        local rawValue = actionData[key] or "{" .. key .. "}"
                        if pStats.ActionLevels then
                            local statValue = actionData.ScalingStat and pStats[actionData.ScalingStat] or nil
                            return TurnManager.CalculateScaling(rawValue, level, statValue)
                        end
                        return tostring(rawValue)
                    end)
                end
                
                -- Reparent it directly to the root GUI so its position is absolute and identical for every card
                cardTemplate.Parent = playTestGUI
            else
                -- Fallback if they didn't put a CardTemplate inside
                if card:FindFirstChild("NameLabel") then
                    card.NameLabel.Text = displayName
                    if actionData.MPCost then
                        card.CostLabel.Text = "MP Cost: " .. tostring(scaledCost)
                    else
                        card.CostLabel.Text = "Cost: " .. tostring(scaledCost)
                    end
                    card.EffectLabel.Text = string.gsub(actionData.Description or "", "{(%w+)}", function(key)
                        local rawValue = actionData[key] or "{" .. key .. "}"
                        if pStats.ActionLevels then
                            local statValue = actionData.ScalingStat and pStats[actionData.ScalingStat] or nil
                            return TurnManager.CalculateScaling(rawValue, level, statValue)
                        end
                        return tostring(rawValue)
                    end)
                end
            end
            
            card.Parent = actionCardContainer
            
            -- Ensure we attach the click event to the main card, not the hidden popup
            local buttonToClick = card:IsA("GuiButton") and card or card:FindFirstChildWhichIsA("GuiButton")
            if not buttonToClick then buttonToClick = card end
            
            if buttonToClick:IsA("GuiButton") then
                buttonToClick.MouseButton1Click:Connect(function()
                    -- 0. Clear previous visual selections
                    for _, c in ipairs(actionCardContainer:GetChildren()) do
                        local outline = c:FindFirstChild("SelectionOutline")
                        if outline then outline:Destroy() end
                    end
                    
                    -- Add a visual golden outline to the currently clicked card
                    local stroke = Instance.new("UIStroke")
                    stroke.Name = "SelectionOutline"
                    stroke.Color = Color3.fromRGB(255, 215, 0) -- Gold highlight
                    stroke.Thickness = 3
                    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                    stroke.Parent = card

                    -- 1. Hide all active CardTemplates so they don't overlap
                    for _, child in ipairs(playTestGUI:GetChildren()) do
                        if child.Name == "CardTemplate" then child.Visible = false end
                    end
                    
                    -- 2. Reveal the specific details for the clicked action
                    if cardTemplate then
                        cardTemplate.Visible = true
                    end
                    
                    UIManager.ActionSelectedEvent:Fire(actionName)
                end)
            end
        end
    end
end

function UIManager.UpdatePlayerStatsUI()
    if not statsContainer then return end
    
    local pStats = TurnManager.GetPlayerStats()
    if not pStats then return end
    
    local function updateBar(barName, current, max)
        local bar = statsContainer:FindFirstChild(barName)
        if bar then
            local fill = bar:FindFirstChild("Fill")
            local label = bar:FindFirstChild("ValueLabel")
            if fill then
                fill.Size = UDim2.new(math.clamp(current / max, 0, 1), 0, 1, 0)
            end
            if label then
                label.Text = tostring(math.floor(current)) .. " / " .. tostring(math.floor(max))
            end
        end
    end
    
    updateBar("HPBar", pStats.HP, pStats.MaxHP)
    updateBar("MPBar", pStats.MP, pStats.MaxMP)
    updateBar("CostBar", pStats.CurrentCost, pStats.CostRegenLimit)
end

return UIManager