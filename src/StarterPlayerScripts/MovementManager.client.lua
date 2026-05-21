local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PathfindingService = game:GetService("PathfindingService")

-- Load our UnitStats
local UnitStats = require(ReplicatedStorage:WaitForChild("UnitStats"))

-- Load UIManager
local UIManager = require(script.Parent:WaitForChild("UIManager"))

-- Load TurnManager
local TurnManager = require(script.Parent:WaitForChild("TurnManager"))
local ReactionManager = require(script.Parent:WaitForChild("ReactionManager"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local startPlate = workspace:WaitForChild("StartPlate")
local mapRedrock = workspace:WaitForChild("MapRedrock")
local basePart = mapRedrock:WaitForChild("Base")
local spawnA = mapRedrock:WaitForChild("Spawn"):WaitForChild("SpawnA")

-- Game States
local inSession = false
local isMoveMode = false
local pendingWaypoints = nil -- Stores the path before confirmation

local PlayerModule = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
local controls = PlayerModule:GetControls()

local previewFolder = Instance.new("Folder")
previewFolder.Name = "PathPreview"
previewFolder.Parent = workspace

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
UIManager.StartEvent.Event:Connect(function()
    if not inSession then
        inSession = true
        TurnManager.StartSession()
        UIManager.StartSession()
        UIManager.PopulateActions()
        UIManager.UpdatePlayerStatsUI()
        -- Disable default WASD and Jump movement only when the session starts
        controls:Disable()
        
        local character = player.Character
        if character then
            local spawns = spawnA:GetChildren()
            if #spawns > 0 then
                local randomSpawn = spawns[math.random(1, #spawns)]
                character:MoveTo(randomSpawn.Position)
            else
                character:MoveTo(basePart.Position)
            end
        end
    end
end)

UIManager.MoveEvent.Event:Connect(function()
    if inSession then
        local pStats = TurnManager.GetPlayerStats()
        if pStats and pStats.UsedMovement then
            UIManager.ShowWarning("You have already moved this turn!")
            return
        end
        
        isMoveMode = true
        UIManager.SetMoveModeActive(true)
    end
end)

UIManager.CancelEvent.Event:Connect(function()
    if inSession and isMoveMode then
        isMoveMode = false
        pendingWaypoints = nil
        previewFolder:ClearAllChildren()
        UIManager.SetMoveModeActive(false)
    end
end)

UIManager.ConfirmEvent.Event:Connect(function()
    if inSession and isMoveMode then
        if pendingWaypoints then
            isMoveMode = false
            local pStats = TurnManager.GetPlayerStats()
            if pStats then pStats.UsedMovement = true end
            UIManager.SetMoveModeActive(false)
            UIManager.SetMoveButtonEnabled(false)
            
            previewFolder:ClearAllChildren()
            
            local character = player.Character
            local humanoid = character and character:FindFirstChild("Humanoid")
            
            -- Tell the humanoid to trace the path
            if humanoid then
                task.spawn(function()
                    for i, waypoint in ipairs(pendingWaypoints) do
                        if i > 1 then -- Skip the starting position
                            
                            -- Ask ReactionManager if this step triggers anything!
                            local interrupted = ReactionManager.CheckTrigger("OnPass", {
                                MovingUnit = character,
                                Position = waypoint.Position
                            })
                            
                            -- If interrupted, halt movement so the reaction can execute
                            if interrupted then break end
                            
                            humanoid:MoveTo(waypoint.Position)
                            humanoid.MoveToFinished:Wait()
                        end
                    end
                end)
            end
        else
            UIManager.ShowWarning("Please select a valid destination first!")
        end
    end
end)

UIManager.NextTurnEvent.Event:Connect(function()
    if inSession then
        TurnManager.AdvanceTurn()
        isMoveMode = false
        pendingWaypoints = nil
        previewFolder:ClearAllChildren()
        UIManager.SetMoveButtonEnabled(true)
        UIManager.UpdatePlayerStatsUI()
    end
end)

-- 3. Point and Click Movement Logic
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        local pStats = TurnManager.GetPlayerStats()
        if inSession and isMoveMode and pStats and not pStats.UsedMovement then
            local character = player.Character
            local rootPart = character and character:FindFirstChild("HumanoidRootPart")
            local humanoid = character and character:FindFirstChild("Humanoid")
            
            if rootPart and humanoid then
                local mousePos = UserInputService:GetMouseLocation()
                local ray = camera:ViewportPointToRay(mousePos.X, mousePos.Y)
                
                local raycastParams = RaycastParams.new()
                raycastParams.FilterDescendantsInstances = {character, previewFolder}
                raycastParams.FilterType = Enum.RaycastFilterType.Exclude
                
                local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, raycastParams)
                
                if result then
                    local targetPosition = result.Position
                    
                    -- Check if click is inside the Base area
                    local relativeClickPos = basePart.CFrame:PointToObjectSpace(targetPosition)
                    local halfArenaSize = basePart.Size / 2
                    local isInsideBase = math.abs(relativeClickPos.X) <= halfArenaSize.X and math.abs(relativeClickPos.Z) <= halfArenaSize.Z
                    
                    if not isInsideBase then
                        UIManager.ShowWarning("Cannot move outside border")
                        return
                    end
                    
                    -- Calculate path around obstacles
                    local path = PathfindingService:CreatePath({
                        AgentRadius = 2,
                        AgentHeight = 5,
                        AgentCanJump = false -- Prevents jumping over walls
                    })
                    
                    path:ComputeAsync(rootPart.Position, targetPosition)
                    
                    if path.Status == Enum.PathStatus.Success then
                        local waypoints = path:GetWaypoints()
                        local totalDistance = 0
                        
                        -- Calculate total distance by adding up all the waypoint segments
                        for i = 1, #waypoints - 1 do
                            totalDistance += (waypoints[i].Position - waypoints[i+1].Position).Magnitude
                        end
                        
                        local pStats = TurnManager.GetPlayerStats()
                        local maxMovementRange = pStats.Speed * 3
                        if totalDistance <= maxMovementRange then
                            -- Valid move! Save the waypoints for confirmation and draw preview
                            pendingWaypoints = waypoints
                            previewFolder:ClearAllChildren()
                            
                            for _, wp in ipairs(waypoints) do
                                local dot = Instance.new("Part")
                                dot.Size = Vector3.new(0.6, 0.6, 0.6)
                                dot.Shape = Enum.PartType.Ball
                                dot.Position = wp.Position + Vector3.new(0, 0.2, 0)
                                dot.Anchored = true
                                dot.CanCollide = false
                                dot.CanQuery = false
                                dot.Material = Enum.Material.Neon
                                dot.Color = Color3.fromRGB(0, 170, 255)
                                dot.Parent = previewFolder
                            end
                        else
                            UIManager.ShowWarning("Target too far")
                        end
                    else
                        UIManager.ShowWarning("No valid path to target")
                    end
                end
            end
        end
    end
end)