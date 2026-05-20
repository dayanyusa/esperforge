-- This script ensures that the TargetPractice dummy has a Humanoid and HP for testing purposes.

local mapRedrock = workspace:WaitForChild("MapRedrock")
local mapAsset = mapRedrock:WaitForChild("MapAsset")
local targetPractice = mapAsset:WaitForChild("TargetPractice")

if targetPractice then
    -- Ensure we find the actual Humanoid class, in case a normal Part was named "Humanoid"
    local humanoid = targetPractice:FindFirstChildOfClass("Humanoid") or Instance.new("Humanoid")
    humanoid.Name = "Humanoid"
    humanoid.MaxHealth = 1000
    humanoid.Health = 1000
    if humanoid.Parent ~= targetPractice then
        humanoid.Parent = targetPractice
    end
    
    -- Create a custom BillboardGui health bar
    local primaryPart = targetPractice.PrimaryPart or targetPractice:FindFirstChildWhichIsA("BasePart", true)
    if primaryPart and not primaryPart:FindFirstChild("HealthBar") then
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "HealthBar"
        billboard.Size = UDim2.new(4, 0, 0.5, 0)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.AlwaysOnTop = true
        billboard.Adornee = primaryPart
        
        local bgFrame = Instance.new("Frame")
        bgFrame.Size = UDim2.new(1, 0, 1, 0)
        bgFrame.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        bgFrame.BorderSizePixel = 0
        bgFrame.Parent = billboard
        
        local fillFrame = Instance.new("Frame")
        fillFrame.Name = "Fill"
        fillFrame.Size = UDim2.new(1, 0, 1, 0)
        fillFrame.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
        fillFrame.BorderSizePixel = 0
        fillFrame.Parent = bgFrame
        
        billboard.Parent = primaryPart
        
        -- Update the health bar width when health changes
        humanoid.HealthChanged:Connect(function(health)
            fillFrame.Size = UDim2.new(math.clamp(health / humanoid.MaxHealth, 0, 1), 0, 1, 0)
        end)
        
        print("[Server] Successfully built HealthBar for TargetPractice!")
    elseif not primaryPart then
        warn("[Server] TargetPractice has no BasePart to attach the HealthBar to!")
    end
end