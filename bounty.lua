local Rayfield = loadstring(game:HttpGet("https://raw.githubusercontent.com/DUY7102010/DZhub/refs/heads/main/bounty.lua"))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local Settings = {
    Aimbot = false, Smoothness = 0.5,
    BrutalLock = false, BrutalSmooth = 0,
    AimNearby = false, 
    TeamCheck = true, KillCheck = true,
    ESP = false, Box2D = false, Line = false, Name = false, Dist = false, Health = false, Chams = false,
    FOV = false, FOVSize = 200, AimPart = "Head",
    NearAlert = false, AlertDist = 50,
    GodMode = false
}

-- [ FOV CIRCLE ]
local FOVCircle = Drawing.new("Circle")
FOVCircle.Thickness = 1
FOVCircle.Filled = false
FOVCircle.Color = Color3.fromRGB(255, 255, 255)
FOVCircle.Visible = false

-- [ CẤU HÌNH THÔNG BÁO CUSTOM ]
local AlertGui = Instance.new("ScreenGui")
local AlertFrame = Instance.new("Frame")
local AlertTitle = Instance.new("TextLabel")
local AlertContent = Instance.new("TextLabel")

AlertGui.Name = "CustomAlertGui"
AlertGui.Parent = game:GetService("CoreGui")
AlertGui.Enabled = false

AlertFrame.Name = "AlertFrame"
AlertFrame.Parent = AlertGui
AlertFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
AlertFrame.BorderColor3 = Color3.fromRGB(255, 50, 50)
AlertFrame.BorderSizePixel = 2
AlertFrame.Position = UDim2.new(1, -260, 0, 40)
AlertFrame.Size = UDim2.new(0, 240, 0, 70)

AlertTitle.Name = "AlertTitle"
AlertTitle.Parent = AlertFrame
AlertTitle.BackgroundTransparency = 1
AlertTitle.Position = UDim2.new(0, 10, 0, 5)
AlertTitle.Size = UDim2.new(1, -20, 0, 20)
AlertTitle.Font = Enum.Font.SourceSansBold
AlertTitle.Text = "Be careful bro"
AlertTitle.TextColor3 = Color3.fromRGB(255, 50, 50)
AlertTitle.TextSize = 16
AlertTitle.TextXAlignment = Enum.TextXAlignment.Left

AlertContent.Name = "AlertContent"
AlertContent.Parent = AlertFrame
AlertContent.BackgroundTransparency = 1
AlertContent.Position = UDim2.new(0, 10, 0, 25)
AlertContent.Size = UDim2.new(1, -20, 0, 40)
AlertContent.Font = Enum.Font.SourceSans
AlertContent.Text = "Player đang ở gần!"
AlertContent.TextColor3 = Color3.fromRGB(255, 255, 255)
AlertContent.TextSize = 14
AlertContent.TextWrapped = true
AlertContent.TextXAlignment = Enum.TextXAlignment.Left

local function ShowCustomAlert(text)
    AlertContent.Text = text
    AlertGui.Enabled = true
    task.delay(3, function()
        AlertGui.Enabled = false
    end)
end

-- [ HÀM ESP 2D ]
local function DrawESP(player)
    local box = Drawing.new("Square"); box.Visible = false; box.Thickness = 1; box.Filled = false; box.Color = Color3.fromRGB(255, 255, 255)
    local line = Drawing.new("Line"); line.Visible = false; line.Thickness = 1; line.Color = Color3.fromRGB(255, 255, 255)
    local info = Drawing.new("Text"); info.Visible = false; info.Size = 14; info.Center = true; info.Outline = true; info.Color = Color3.fromRGB(255, 255, 0)
    
    RunService.RenderStepped:Connect(function()
        if Settings.ESP and player.Character and player.Character:FindFirstChild("HumanoidRootPart") and player.Character.Humanoid.Health > 0 then
            local rootPart = player.Character.HumanoidRootPart
            local pos, on = Camera:WorldToViewportPoint(rootPart.Position)
            
            if on then
                local dist = math.floor((rootPart.Position - Camera.CFrame.Position).Magnitude)
                local size = (Camera:WorldToViewportPoint(rootPart.Position - Vector3.new(0, 3, 0)).Y - Camera:WorldToViewportPoint(rootPart.Position + Vector3.new(0, 3, 0)).Y)
                local boxSize = Vector2.new(math.abs(size) * 1.0, math.abs(size) * 1.5)
                local boxPos = Vector2.new(pos.X - boxSize.X / 2, pos.Y - boxSize.Y / 2)
                
                box.Visible = Settings.Box2D
                box.Size = boxSize
                box.Position = boxPos
                
                line.Visible = Settings.Line
                line.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
                line.To = Vector2.new(pos.X, boxPos.Y + boxSize.Y)
                
                info.Visible = Settings.Name or Settings.Dist or Settings.Health
                info.Position = Vector2.new(pos.X, boxPos.Y - 20) 
                
                local txt = Settings.Name and player.Name or ""
                txt = Settings.Dist and txt .. " | " .. dist .. "m" or txt
                txt = Settings.Health and txt .. " | HP: " .. math.floor(player.Character.Humanoid.Health) or txt
                info.Text = txt
            else
                box.Visible = false; line.Visible = false; info.Visible = false
            end
        else
            box.Visible = false; line.Visible = false; info.Visible = false
        end
    end)
end

-- [ GIAO DIỆN ]
local Window = Rayfield:CreateWindow({Name = "Tày's Aimbot (Beta)"})

local AimTab = Window:CreateTab("Aimbot", "target")
AimTab:CreateToggle({Name = "Legit Aimbot (Recommended)", Callback = function(V) Settings.Aimbot = V end})
AimTab:CreateSlider({Name = "Smooth Legit", Range = {0.1, 1}, Increment = 0.1, CurrentValue = 0.5, Callback = function(V) Settings.Smoothness = V end})

AimTab:CreateToggle({Name = "BRUTAL LOCK (OP in solo)", Callback = function(V) Settings.BrutalLock = V end})
AimTab:CreateToggle({Name = "Aim Nearby Player", Callback = function(V) Settings.AimNearby = V end})

AimTab:CreateDropdown({Name = "Aim Part", Options = {"Head", "HumanoidRootPart"}, CurrentOption = "Head", Callback = function(Option) Settings.AimPart = Option end})
AimTab:CreateToggle({Name = "FOV Circle", Callback = function(V) Settings.FOV = V end})
AimTab:CreateSlider({Name = "FOV Size", Range = {50, 500}, Increment = 10, CurrentValue = 200, Callback = function(V) Settings.FOVSize = V; FOVCircle.Radius = V end})
AimTab:CreateToggle({Name = "Nearby Player Alerts", Callback = function(V) Settings.NearAlert = V end})
AimTab:CreateSlider({Name = "Warning distance (m)", Range = {10, 200}, Increment = 5, CurrentValue = 50, Callback = function(V) Settings.AlertDist = V end})
AimTab:CreateToggle({Name = "Team Check (Turn off, use if game support)", CurrentValue = true, Callback = function(V) Settings.TeamCheck = V end})
AimTab:CreateToggle({Name = "Kill Check", CurrentValue = false, Callback = function(V) Settings.KillCheck = V end})

local ESPTab = Window:CreateTab("ESP", "eye")
ESPTab:CreateToggle({Name = "Toggle ESP", Callback = function(V) Settings.ESP = V end})
ESPTab:CreateToggle({Name = "2D Box", Callback = function(V) Settings.Box2D = V end})
ESPTab:CreateToggle({Name = "Line", Callback = function(V) Settings.Line = V end})
ESPTab:CreateToggle({Name = "Name", Callback = function(V) Settings.Name = V end})
ESPTab:CreateToggle({Name = "Distance", Callback = function(V) Settings.Dist = V end})
ESPTab:CreateToggle({Name = "Heath", Callback = function(V) Settings.Health = V end})
ESPTab:CreateToggle({Name = "Chams (Turn off manually)", Callback = function(V) Settings.Chams = V end})

local MiscTab = Window:CreateTab("Misc", "shield")
MiscTab:CreateToggle({Name = "God Mode (Unstable)", Callback = function(V) 
    Settings.GodMode = V 
    if Settings.GodMode then
        task.spawn(function()
            while Settings.GodMode and task.wait() do
                pcall(function()
                    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
                        LocalPlayer.Character.Humanoid.MaxHealth = math.huge
                        LocalPlayer.Character.Humanoid.Health = math.huge
                    end
                end)
            end
        end)
    else
        pcall(function()
            if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
                LocalPlayer.Character.Humanoid.MaxHealth = 100
                LocalPlayer.Character.Humanoid.Health = 100
            end
        end)
    end
end})

local OtherScriptsTab = Window:CreateTab("Other Scripts", "code")
OtherScriptsTab:CreateButton({Name = "Infinite Yield", Callback = function() loadstring(game:HttpGet('https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source'))() end})
OtherScriptsTab:CreateButton({Name = "Tày's Hub (Use it only if needed)", Callback = function() loadstring(game:HttpGet("https://pastebin.com/raw/HDTS1KCF"))() end})

local OtherTab = Window:CreateTab("Khác", "info")
OtherTab:CreateButton({Name = "Rejoin Server", Callback = function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end})

local CreditsTab = Window:CreateTab("Credits", "heart")
CreditsTab:CreateLabel("Script by: Hmigh")
CreditsTab:CreateButton({Name = "Get more scripts", Callback = function() setclipboard("https://dihhubnew.blogspot.com/2026/06/tays-hub.html?m=1") Rayfield:Notify({Title = "Link copied!", Content = "URL đã được sao chép!"}) end})

-- [ FIX LỖI CHAMS ]
local ChamsFolder = Instance.new("Folder", game:GetService("CoreGui"))
ChamsFolder.Name = "ChamsStorage"

local function ApplyChams(p)
    RunService.RenderStepped:Connect(function()
        if p.Character and p.Character:FindFirstChild("HumanoidRootPart") and p.Character:FindFirstChild("Humanoid") and p.Character.Humanoid.Health > 0 then
            local existingAdornee = ChamsFolder:FindFirstChild(p.Name)
            if Settings.Chams then
                if not existingAdornee then
                    local highlight = Instance.new("Highlight")
                    highlight.Name = p.Name
                    highlight.Adornee = p.Character
                    highlight.FillColor = Color3.fromRGB(255, 0, 0)
                    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                    highlight.FillTransparency = 0.4
                    highlight.OutlineTransparency = 0
                    highlight.Parent = ChamsFolder
                else
                    existingAdornee.Adornee = p.Character
                end
            else
                if existingAdornee then existingAdornee:Destroy() end
            end
        else
            local existingAdornee = ChamsFolder:FindFirstChild(p.Name)
            if existingAdornee then existingAdornee:Destroy() end
        end
    end)
end

for _, p in pairs(Players:GetPlayers()) do if p ~= LocalPlayer then ApplyChams(p) end end
Players.PlayerAdded:Connect(function(p) if p ~= LocalPlayer then ApplyChams(p) end end)
Players.PlayerRemoving:Connect(function(p) local ex = ChamsFolder:FindFirstChild(p.Name) if ex then ex:Destroy() end end)

-- [ LOGIC CHẠY NGẦM ]
local lastAlert = 0
RunService.RenderStepped:Connect(function()
    FOVCircle.Position = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    FOVCircle.Visible = Settings.FOV

    -- Cảnh báo Player ở gần
    if Settings.NearAlert and tick() - lastAlert > 5 then
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                local hum = p.Character:FindFirstChild("Humanoid")
                if hum and hum.Health > 0 then
                    if Settings.TeamCheck and p.Team == LocalPlayer.Team then continue end
                    local dist = (p.Character.HumanoidRootPart.Position - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude
                    if dist <= Settings.AlertDist then
                        ShowCustomAlert(p.Name .. " đang cách bạn " .. math.floor(dist) .. "m!")
                        lastAlert = tick()
                        break
                    end
                end
            end
        end
    end

    -- Hệ thống ngắm bắn
    if Settings.Aimbot or Settings.BrutalLock then
        local target = nil
        local mousePos = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
        
        if Settings.BrutalLock then
            if Settings.AimNearby then
                local closestDist = math.huge
                if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                    local myRoot = LocalPlayer.Character.HumanoidRootPart
                    for _, p in pairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character then
                            local part = p.Character:FindFirstChild(Settings.AimPart) or p.Character:FindFirstChild("HumanoidRootPart")
                            if part then
                                local hum = p.Character:FindFirstChild("Humanoid")
                                if Settings.KillCheck and (not hum or hum.Health <= 0) then continue end
                                if Settings.TeamCheck and p.Team == LocalPlayer.Team then continue end
                                
                                local screenPos, on = Camera:WorldToViewportPoint(part.Position)
                                if on then
                                    local mouseDist = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
                                    if mouseDist < Settings.FOVSize then
                                        local distanceToMe = (part.Position - myRoot.Position).Magnitude
                                        if distanceToMe < closestDist then
                                            closestDist = distanceToMe
                                            target = part
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            else
                local closestDist = Settings.FOVSize
                for _, p in pairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and p.Character then
                        local part = p.Character:FindFirstChild(Settings.AimPart) or p.Character:FindFirstChild("HumanoidRootPart")
                        if part then
                            local hum = p.Character:FindFirstChild("Humanoid")
                            if Settings.KillCheck and (not hum or hum.Health <= 0) then continue end
                            if Settings.TeamCheck and p.Team == LocalPlayer.Team then continue end
                            
                            local screenPos, on = Camera:WorldToViewportPoint(part.Position)
                            if on then
                                local d = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
                                if d < closestDist then 
                                    closestDist = d
                                    target = part 
                                end
                            end
                        end
                    end
                end
            end
        elseif Settings.Aimbot then
            local closestDist = Settings.FOVSize
            for _, p in pairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local part = p.Character:FindFirstChild(Settings.AimPart) or p.Character:FindFirstChild("HumanoidRootPart")
                    if part then
                        local hum = p.Character:FindFirstChild("Humanoid")
                        if Settings.KillCheck and (not hum or hum.Health <= 0) then continue end
                        if Settings.TeamCheck and p.Team == LocalPlayer.Team then continue end
                        
                        local pos, on = Camera:WorldToViewportPoint(part.Position)
                        local d = (Vector2.new(pos.X, pos.Y) - mousePos).Magnitude
                        
                        if on and d < closestDist then 
                            closestDist = d
                            target = part 
                        end
                    end
                end
            end
        end

        if target then 
            if Settings.BrutalLock then
                Camera.CFrame = CFrame.lookAt(Camera.CFrame.Position, target.Position)
            elseif Settings.Aimbot then
                local lookAt = CFrame.lookAt(Camera.CFrame.Position, target.Position)
                Camera.CFrame = Camera.CFrame:Lerp(lookAt, Settings.Smoothness) 
            end
        end
    end
end)

for _, p in pairs(Players:GetPlayers()) do if p ~= LocalPlayer then DrawESP(p) end end
Players.PlayerAdded:Connect(DrawESP)