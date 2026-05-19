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
    OffenseEvent = Instance.new("BindableEvent"),
    OtherEvent = Instance.new("BindableEvent"),
    ActionConfirmEvent = Instance.new("BindableEvent"),
    ActionCancelEvent = Instance.new("BindableEvent"),
}

local ActionCardTemplate = ReplicatedStorage:WaitForChild("ActionCardTemplate")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local mainMenuGUI = playerGui:WaitForChild("MainMenuGUI")
local playTestGUI = playerGui:WaitForChild("PlayTestGUI")
local moveGUI = playerGui:WaitForChild("MoveGUI")
local offenseGUI = playerGui:WaitForChild("OffenseGUI")
local otherGUI = playerGui:WaitForChild("OtherGUI")

local startButton = mainMenuGUI:WaitForChild("StartButton")
local moveButton = playTestGUI:WaitForChild("MoveButton")
local nextTurnButton = playTestGUI:WaitForChild("NextTurnButton")
local offenseButton = playTestGUI:WaitForChild("OffenseButton")
local otherButton = playTestGUI:WaitForChild("OtherButton")

local confirmButton = moveGUI:WaitForChild("ConfirmButton")
local cancelButton = moveGUI:WaitForChild("CancelButton")
local warningLabel = moveGUI:WaitForChild("WarningLabel")
local playTestWarning = playTestGUI:FindFirstChild("WarningLabel")
local offenseWarning = offenseGUI:FindFirstChild("WarningLabel")
local otherWarning = otherGUI:FindFirstChild("WarningLabel")

local offenseConfirmButton = offenseGUI:WaitForChild("ConfirmButton")
local offenseCancelButton = offenseGUI:WaitForChild("CancelButton")
local otherConfirmButton = otherGUI:WaitForChild("ConfirmButton")
local otherCancelButton = otherGUI:WaitForChild("CancelButton")

local moveContainer = moveGUI:WaitForChild("MoveContainer")
local offenseContainer = offenseGUI:WaitForChild("OffenseContainer")
local otherContainer = otherGUI:WaitForChild("OtherContainer")

local originalMoveButtonColor

function UIManager.Init()
    mainMenuGUI.Enabled = false
    playTestGUI.Enabled = false
    moveGUI.Enabled = false
    offenseGUI.Enabled = false
    otherGUI.Enabled = false
    warningLabel.Visible = false
    warningLabel.TextColor3 = Color3.fromRGB(255, 0, 0)
    if playTestWarning then
        playTestWarning.Visible = false
        playTestWarning.TextColor3 = Color3.fromRGB(255, 0, 0)
    end
    if offenseWarning then
        offenseWarning.Visible = false
        offenseWarning.TextColor3 = Color3.fromRGB(255, 0, 0)
    end
    if otherWarning then
        otherWarning.Visible = false
        otherWarning.TextColor3 = Color3.fromRGB(255, 0, 0)
    end
    
    originalMoveButtonColor = moveButton.BackgroundColor3

    startButton.MouseButton1Click:Connect(function()
        UIManager.StartEvent:Fire()
    end)

    moveButton.MouseButton1Click:Connect(function()
        UIManager.MoveEvent:Fire()
    end)

    confirmButton.MouseButton1Click:Connect(function()
        UIManager.ConfirmEvent:Fire()
    end)

    cancelButton.MouseButton1Click:Connect(function()
        UIManager.CancelEvent:Fire()
    end)

    nextTurnButton.MouseButton1Click:Connect(function()
        UIManager.NextTurnEvent:Fire()
    end)

    offenseButton.MouseButton1Click:Connect(function()
        UIManager.OffenseEvent:Fire()
    end)

    otherButton.MouseButton1Click:Connect(function()
        UIManager.OtherEvent:Fire()
    end)

    offenseConfirmButton.MouseButton1Click:Connect(function()
        UIManager.ActionConfirmEvent:Fire()
    end)

    offenseCancelButton.MouseButton1Click:Connect(function()
        UIManager.ActionCancelEvent:Fire()
    end)

    otherConfirmButton.MouseButton1Click:Connect(function()
        UIManager.ActionConfirmEvent:Fire()
    end)

    otherCancelButton.MouseButton1Click:Connect(function()
        UIManager.ActionCancelEvent:Fire()
    end)
end

function UIManager.SetMainMenuVisible(isVisible)
    mainMenuGUI.Enabled = isVisible
end

function UIManager.StartSession()
    mainMenuGUI.Enabled = false
    playTestGUI.Enabled = true
end

function UIManager.SetMoveGUIVisible(isVisible)
    playTestGUI.Enabled = not isVisible
    moveGUI.Enabled = isVisible
    
    -- Guarantee warnings are cleared off the screen when swapping menus
    warningLabel.Visible = false
    if playTestWarning then playTestWarning.Visible = false end
    if offenseWarning then offenseWarning.Visible = false end
    if otherWarning then otherWarning.Visible = false end
end

function UIManager.SetOffenseGUIVisible(isVisible)
    playTestGUI.Enabled = not isVisible
    offenseGUI.Enabled = isVisible
    
    warningLabel.Visible = false
    if playTestWarning then playTestWarning.Visible = false end
    if offenseWarning then offenseWarning.Visible = false end
    if otherWarning then otherWarning.Visible = false end
    
    if not isVisible then
        for _, child in ipairs(offenseGUI:GetChildren()) do
            if child.Name == "CardTemplate" then child.Visible = false end
        end
        -- Clear visual selection outline when closing menu
        for _, child in ipairs(offenseContainer:GetChildren()) do
            local outline = child:FindFirstChild("SelectionOutline")
            if outline then outline:Destroy() end
        end
    end
end

function UIManager.SetOtherGUIVisible(isVisible)
    playTestGUI.Enabled = not isVisible
    otherGUI.Enabled = isVisible
    
    warningLabel.Visible = false
    if playTestWarning then playTestWarning.Visible = false end
    if offenseWarning then offenseWarning.Visible = false end
    if otherWarning then otherWarning.Visible = false end
    
    if not isVisible then
        for _, child in ipairs(otherGUI:GetChildren()) do
            if child.Name == "CardTemplate" then child.Visible = false end
        end
        -- Clear visual selection outline when closing menu
        for _, child in ipairs(otherContainer:GetChildren()) do
            local outline = child:FindFirstChild("SelectionOutline")
            if outline then outline:Destroy() end
        end
    end
end

function UIManager.ShowWarning(message)
    warningLabel.Text = message
    warningLabel.Visible = true
    if playTestWarning then
        playTestWarning.Text = message
        playTestWarning.Visible = true
    end
    if offenseWarning then
        offenseWarning.Text = message
        offenseWarning.Visible = true
    end
    if otherWarning then
        otherWarning.Text = message
        otherWarning.Visible = true
    end
    
    task.delay(3, function()
        if warningLabel.Text == message then
            warningLabel.Visible = false
            if playTestWarning then playTestWarning.Visible = false end
            if offenseWarning then offenseWarning.Visible = false end
            if otherWarning then otherWarning.Visible = false end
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

    clearContainer(offenseContainer)
    clearContainer(otherContainer)
    clearContainer(moveContainer)

    -- Also clear the dynamically re-parented CardTemplates
    for _, child in ipairs(offenseGUI:GetChildren()) do
        if child.Name == "CardTemplate" then child:Destroy() end
    end
    for _, child in ipairs(otherGUI:GetChildren()) do
        if child.Name == "CardTemplate" then child:Destroy() end
    end

    local pStats = TurnManager.GetPlayerStats()
    if not pStats then return end

    for _, actionName in ipairs(pStats.EquippedActions) do
        local actionData = ActionsData[actionName]
        if actionData then
            local card = ActionCardTemplate:Clone()
            local cardTemplate = card:FindFirstChild("CardTemplate")
            
            if cardTemplate then
                cardTemplate.Visible = false -- Hidden by default
                cardTemplate.ZIndex = 100 -- Prevents it from rendering behind the container backgrounds!
                
                if cardTemplate:FindFirstChild("NameLabel") then
                    cardTemplate.NameLabel.Text = actionData.Name
                    cardTemplate.CostLabel.Text = "Cost: " .. tostring(actionData.Cost)
                    cardTemplate.EffectLabel.Text = actionData.Effect
                end
                
                -- Reparent it directly to the root GUI so its position is absolute and identical for every card
                if actionData.Type == "Offensive" then
                    cardTemplate.Parent = offenseGUI
                else
                    cardTemplate.Parent = otherGUI
                end
            else
                -- Fallback if they didn't put a CardTemplate inside
                if card:FindFirstChild("NameLabel") then
                    card.NameLabel.Text = actionData.Name
                    card.CostLabel.Text = "Cost: " .. tostring(actionData.Cost)
                    card.EffectLabel.Text = actionData.Effect
                end
            end
            
            if actionData.Type == "Offensive" then
                card.Parent = offenseContainer
            else
                card.Parent = otherContainer
            end
            
            -- Ensure we attach the click event to the main card, not the hidden popup
            local buttonToClick = card:IsA("GuiButton") and card or card:FindFirstChildWhichIsA("GuiButton")
            if not buttonToClick then buttonToClick = card end
            
            if buttonToClick:IsA("GuiButton") then
                buttonToClick.MouseButton1Click:Connect(function()
                    -- 0. Clear previous visual selections
                    for _, c in ipairs(offenseContainer:GetChildren()) do
                        local outline = c:FindFirstChild("SelectionOutline")
                        if outline then outline:Destroy() end
                    end
                    for _, c in ipairs(otherContainer:GetChildren()) do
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
                    for _, child in ipairs(offenseGUI:GetChildren()) do
                        if child.Name == "CardTemplate" then child.Visible = false end
                    end
                    for _, child in ipairs(otherGUI:GetChildren()) do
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

return UIManager