local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Load our UnitStats
local UnitStats = require(ReplicatedStorage:WaitForChild("UnitStats"))

-- Load UIManager
local UIManager = require(script.Parent:WaitForChild("UIManager"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local startPlate = workspace:WaitForChild("StartPlate")

-- Game States
local inSession = false
local isMoveMode = false
local hasMovedThisTurn = false

local PlayerModule = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
local controls = PlayerModule:GetControls()

-- Visual Range Indicator Setup
local rangeIndicator = Instance.new("Part")
rangeIndicator.Name = "MoveRangeIndicator"
rangeIndicator.Shape = Enum.PartType.Cylinder
rangeIndicator.Size = Vector3.new(0.2, UnitStats.Player.Movement * 2, UnitStats.Player.Movement * 2)
rangeIndicator.Anchored = true
rangeIndicator.CanCollide = false
rangeIndicator.CanQuery = false
rangeIndicator.CastShadow = false
rangeIndicator.Material = Enum.Material.ForceField
rangeIndicator.Color = Color3.fromRGB(0, 170, 255)

-- Helper Function to avoid duplicated distance math
local function getDistanceXZ(pos1, pos2)
    return (Vector3.new(pos1.X, 0, pos1.Z) - Vector3.new(pos2.X, 0, pos2.Z)).Magnitude
end

-- Initialize UI
UIManager.Init()

-- 1. Main Menu / Start Plate Logic
RunService.RenderStepped:Connect(function()
    if inSession then return end
    
    local character = player.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    if rootPart then
        -- Convert player position to the plate's local 3D space
        local relativePos = startPlate.CFrame:PointToObjectSpace(rootPart.Position)
        local halfSize = startPlate.Size / 2
        
        -- Check if the player is physically within the X/Z bounds of the plate (and just above it on the Y axis)
        local isOnPlate = math.abs(relativePos.X) <= halfSize.X 
            and math.abs(relativePos.Z) <= halfSize.Z 
            and relativePos.Y >= -halfSize.Y 
            and relativePos.Y <= halfSize.Y + 6 -- Up to 6 studs above to account for character legs
            
        UIManager.SetMainMenuVisible(isOnPlate)
    end
end)

-- Hook up UI Events
UIManager.OnStartClicked = function()
    if not inSession then
        inSession = true
        UIManager.StartSession()
        -- Disable default WASD and Jump movement only when the session starts
        controls:Disable()
    end
end

UIManager.OnMoveClicked = function()
    if inSession and not hasMovedThisTurn then
        isMoveMode = true
        
        -- Position and show the visual movement range indicator
        local character = player.Character
        local rootPart = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChild("Humanoid")
        if rootPart and humanoid then
            local verticalOffset = humanoid.HipHeight + (rootPart.Size.Y / 2)
            rangeIndicator.CFrame = CFrame.new(rootPart.Position - Vector3.new(0, verticalOffset - 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
            rangeIndicator.Parent = workspace
        end
    end
end

UIManager.OnNextTurnClicked = function()
    if inSession then
        hasMovedThisTurn = false
        isMoveMode = false
        rangeIndicator.Parent = nil
        UIManager.SetMoveButtonLocked(false) -- Unlocks the button for the new turn
    end
end

-- 3. Point and Click Movement Logic
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        if inSession and isMoveMode and not hasMovedThisTurn then
            local character = player.Character
            local rootPart = character and character:FindFirstChild("HumanoidRootPart")
            local humanoid = character and character:FindFirstChild("Humanoid")
            
            if rootPart and humanoid then
                local mousePos = UserInputService:GetMouseLocation()
                local ray = camera:ViewportPointToRay(mousePos.X, mousePos.Y)
                
                local raycastParams = RaycastParams.new()
                raycastParams.FilterDescendantsInstances = {character}
                raycastParams.FilterType = Enum.RaycastFilterType.Exclude
                
                local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, raycastParams)
                
                if result then
                    local targetPosition = result.Position
                    
                    local moveDistance = getDistanceXZ(rootPart.Position, targetPosition)
                    
                    if moveDistance <= UnitStats.Player.Movement then
                        -- Valid move! Lock movement functionality for this turn
                        isMoveMode = false
                        hasMovedThisTurn = true
                        UIManager.SetMoveButtonLocked(true)
                        rangeIndicator.Parent = nil
                        
                        humanoid:MoveTo(targetPosition)
                    else
                        warn("Target is too far! Max movement is " .. UnitStats.Player.Movement)
                    end
                end
            end
        end
    end
end)