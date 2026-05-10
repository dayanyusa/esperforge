local Players = game:GetService("Players")

local UIManager = {
    -- Dummy functions we can hook into from other scripts
    OnStartClicked = function() end,
    OnMoveClicked = function() end,
    OnNextTurnClicked = function() end,
}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local mainMenuGUI = playerGui:WaitForChild("MainMenuGUI")
local playTestGUI = playerGui:WaitForChild("PlayTestGUI")
local startButton = mainMenuGUI:WaitForChild("StartButton")
local moveButton = playTestGUI:WaitForChild("MoveButton")
local nextTurnButton = playTestGUI:WaitForChild("NextTurnButton")

function UIManager.Init()
    mainMenuGUI.Enabled = false
    playTestGUI.Enabled = false

    startButton.MouseButton1Click:Connect(function()
            UIManager.OnStartClicked()
    end)

    moveButton.MouseButton1Click:Connect(function()
        UIManager.OnMoveClicked()
    end)

    nextTurnButton.MouseButton1Click:Connect(function()
        UIManager.OnNextTurnClicked()
    end)
end

function UIManager.SetMainMenuVisible(isVisible)
    mainMenuGUI.Enabled = isVisible
end

function UIManager.StartSession()
    mainMenuGUI.Enabled = false
    playTestGUI.Enabled = true
end

function UIManager.SetMoveButtonLocked(isLocked)
    moveButton.Interactable = not isLocked
end

return UIManager