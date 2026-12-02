--[[
    DZ BLOX FRUITS - AUTO COMBAT v4 (PHẦN 1/3)
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local VirtualInputManager = game:GetService("VirtualInputManager")
local LocalPlayer = Players.LocalPlayer

local Config = {
    Hash = "203eed6e",
    MaxRange = 2000,
    TargetHP = 7000,
    MacroInterval = 7,
    
    AutoCombat = false,
    Noclip = false,
    Fly = false,
    NoStun = false,
    NoHurtCam = false,
    FixLag = false,
    
    Speed = 16,
    Jump = 50,
    FlySpeed = 5,
    
    Macro = {
        Slot1 = {Z=true, X=true, C=true, V=false},
        Slot2 = {Z=true, X=true, C=true, V=true},
        Slot3 = {Z=true, X=true, C=false, V=false},
        Slot4 = {Z=true, X=true, C=false, V=false}
    }
}

local Targets = {}
local CurrentTarget = nil
local FlyBV, FlyBG, FlyConn = nil, nil, nil
local OriginalLighting = {
    Brightness = Lighting.Brightness, 
    GlobalShadows = Lighting.GlobalShadows, 
    EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale
}

-- ==========================================
-- HÀM GLOBAL (ĐỂ UI GỌI ĐƯỢC)
-- ==========================================
function ToggleFly()
    if Config.Fly then
        local char = LocalPlayer.Character
        if char and char:FindFirstChild("HumanoidRootPart") then
            local hrp = char.HumanoidRootPart
            FlyBV = Instance.new("BodyVelocity")
            FlyBV.Name = "FlyBV"
            FlyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
            FlyBV.Velocity = Vector3.zero
            FlyBV.Parent = hrp
            
            FlyBG = Instance.new("BodyGyro")
            FlyBG.Name = "FlyBG"
            FlyBG.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
            FlyBG.P = 1000
            FlyBG.D = 50
            FlyBG.Parent = hrp
            
            FlyConn = RunService.RenderStepped:Connect(function()
                if not Config.Fly then return end
                local cam = Workspace.CurrentCamera
                local moveDir = Vector3.zero
                if UIS:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + cam.CFrame.LookVector end
                if UIS:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - cam.CFrame.LookVector end
                if UIS:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - cam.CFrame.RightVector end
                if UIS:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + cam.CFrame.RightVector end
                if UIS:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0,1,0) end
                if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then moveDir = moveDir - Vector3.new(0,1,0) end
                
                if moveDir.Magnitude > 0 then 
                    FlyBV.Velocity = moveDir.Unit * (Config.FlySpeed * 10)
                else 
                    FlyBV.Velocity = Vector3.zero 
                end
                FlyBG.CFrame = cam.CFrame
            end)
        end
    else
        if FlyBV then FlyBV:Destroy() FlyBV = nil end
        if FlyBG then FlyBG:Destroy() FlyBG = nil end
        if FlyConn then FlyConn:Disconnect() FlyConn = nil end
    end
end

function ToggleFixLag()
    if Config.FixLag then
        Lighting.Brightness = 0
        Lighting.GlobalShadows = false
        Lighting.EnvironmentDiffuseScale = 0
        for _, obj in pairs(Workspace:GetDescendants()) do
            if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") then 
                obj.Enabled = false 
            end
            if obj:IsA("Decal") or obj:IsA("Texture") then 
                obj.Transparency = 1 
            end
        end
    else
        Lighting.Brightness = OriginalLighting.Brightness
        Lighting.GlobalShadows = OriginalLighting.GlobalShadows
        Lighting.EnvironmentDiffuseScale = OriginalLighting.EnvironmentDiffuseScale
    end
end
-- ==========================================
-- 2. TARGETING & COMBAT (SILENT HIT)
-- ==========================================
local function GetTargets()
    local valid = {}
    local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not myHRP then return valid end
    
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            -- Check HP > TargetHP và không có ForceField
            if hum and hum.Health > Config.TargetHP and not p.Character:FindFirstChildOfClass("ForceField") then
                table.insert(valid, p)
            end
        end
    end
    
    -- Sắp xếp theo khoảng cách gần nhất
    table.sort(valid, function(a, b)
        return (a.Character.HumanoidRootPart.Position - myHRP.Position).Magnitude < (b.Character.HumanoidRootPart.Position - myHRP.Position).Magnitude
    end)
    return valid
end

local lastAttack = 0
local function SilentHit()
    if not Config.AutoCombat or not CurrentTarget then return end
    
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local targetHRP = CurrentTarget.Character and CurrentTarget.Character:FindFirstChild("HumanoidRootPart")
    if not hrp or not targetHRP then return end
    
    -- Check khoảng cách
    if (targetHRP.Position - hrp.Position).Magnitude > Config.MaxRange then return end
    
    -- Phải đang cầm Tool mới đánh
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then return end
    
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
    if not Net then return end
    
    local RegisterHit = Net:FindFirstChild("RE/RegisterHit")
    local RegisterAttack = Net:FindFirstChild("RE/RegisterAttack")
    
    if RegisterHit and RegisterAttack then
        local now = tick()
        -- Tốc độ đánh (chỉnh 0.15 để tránh lag/kick)
        if now - lastAttack >= 0.15 then
            lastAttack = now
            pcall(function()
                RegisterHit:FireServer(targetHRP, {}, nil, Config.Hash)
                RegisterAttack:FireServer(0.5, 1)
            end)
        end
    end
end

-- ==========================================
-- 3. MACRO BẤM Z/X/C/V
-- ==========================================
local function PressKey(keyCode)
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
        task.wait(0.05)
        VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
    end)
end

local function SwitchSlot(slotNumber)
    local keyName = slotNumber == 1 and "One" or slotNumber == 2 and "Two" or slotNumber == 3 and "Three" or "Four"
    PressKey(Enum.KeyCode[keyName])
    task.wait(0.2) -- Chờ tool chuyển
end

local function RunMacroCycle()
    if not Config.AutoCombat or not CurrentTarget then return end
    
    -- Luôn bắt đầu bằng việc chuyển về Slot 1
    SwitchSlot(1)
    task.wait(0.1)
    
    -- Spam skill các slot phụ (2, 3, 4)
    for i = 2, 4 do
        if not Config.AutoCombat then break end
        SwitchSlot(i)
        
        local conf = Config.Macro["Slot" .. i]
        if conf.Z then PressKey(Enum.KeyCode.Z) end
        if conf.X then PressKey(Enum.KeyCode.X) end
        if conf.C then PressKey(Enum.KeyCode.C) end
        if conf.V then PressKey(Enum.KeyCode.V) end
        
        task.wait(0.3)
    end
    
    -- Quay lại Slot 1 và spam Z/X/C (Võ/Melee)
    SwitchSlot(1)
    local conf1 = Config.Macro.Slot1
    if conf1.Z then PressKey(Enum.KeyCode.Z) end
    if conf1.X then PressKey(Enum.KeyCode.X) end
    if conf1.C then PressKey(Enum.KeyCode.C) end
end

-- ==========================================
-- 4. VÒNG LẶP CHÍNH (HEARTBEAT & MACRO)
-- ==========================================
RunService.Heartbeat:Connect(function()
    -- Cập nhật mục tiêu
    Targets = GetTargets()
    CurrentTarget = Targets[1]
    
    -- Bắn Silent Hit
    SilentHit()
    
    -- Logic Movement & No Stun
    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        
        if hum.WalkSpeed ~= Config.Speed then hum.WalkSpeed = Config.Speed end
        if hum.JumpPower ~= Config.Jump then hum.JumpPower = Config.Jump end
        
        if Config.NoStun then
            hum.PlatformStand = false
            if hum:GetState() == Enum.HumanoidStateType.Ragdoll then 
                hum:ChangeState(Enum.HumanoidStateType.Running) 
            end
        end
    end
end)

RunService.Stepped:Connect(function()
    -- Noclip
    if Config.Noclip and LocalPlayer.Character then
        for _, v in pairs(LocalPlayer.Character:GetDescendants()) do
            if v:IsA("BasePart") and v.CanCollide then 
                v.CanCollide = false 
            end
        end
    end
end)

-- Vòng lặp Macro (Chạy 5-10s một lần)
task.spawn(function()
    while task.wait(0.5) do
        if Config.AutoCombat and CurrentTarget then
            RunMacroCycle()
            -- Nghỉ ngẫu nhiên từ 5 đến 10 giây
            task.wait(Config.MacroInterval + math.random(-2, 2))
        end
    end
end)
-- ==========================================
-- 5. ESP (CHAMS & PREDICTION)
-- ==========================================
local DrawingAPI = Drawing
local PredictLine, PredictDot, CurrentHighlight

if DrawingAPI then
    PredictLine = DrawingAPI.new("Line")
    PredictLine.Thickness = 2
    PredictLine.Color = Color3.fromRGB(255, 50, 50)
    PredictLine.Transparency = 0.5
    PredictLine.Visible = false
    
    PredictDot = DrawingAPI.new("Circle")
    PredictDot.Thickness = 1
    PredictDot.Radius = 6
    PredictDot.Color = Color3.fromRGB(255, 50, 50)
    PredictDot.Filled = true
    PredictDot.Transparency = 0.5
    PredictDot.Visible = false
end

-- Hàm cập nhật ESP và UI Info (Chạy mỗi Frame)
RunService.RenderStepped:Connect(function()
    -- 1. Cập nhật Chams (Highlight)
    if Config.AutoCombat and CurrentTarget and CurrentTarget.Character then
        if CurrentHighlight and CurrentHighlight.Adornee ~= CurrentTarget.Character then 
            CurrentHighlight:Destroy() 
            CurrentHighlight = nil 
        end
        if not CurrentHighlight then
            CurrentHighlight = Instance.new("Highlight")
            CurrentHighlight.Adornee = CurrentTarget.Character
            CurrentHighlight.FillColor = Color3.fromRGB(255, 50, 50)
            CurrentHighlight.FillTransparency = 0.6
            CurrentHighlight.OutlineColor = Color3.fromRGB(255, 0, 0)
            CurrentHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            CurrentHighlight.Parent = game:GetService("CoreGui")
        end
    else
        if CurrentHighlight then CurrentHighlight:Destroy() CurrentHighlight = nil end
    end

    -- 2. Cập nhật Prediction Line (Đường đoán trước)
    if DrawingAPI and PredictLine and PredictDot then
        if Config.AutoCombat and CurrentTarget and CurrentTarget.Character then
            local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local targetHRP = CurrentTarget.Character:FindFirstChild("HumanoidRootPart")
            
            if myHRP and targetHRP then
                -- Tính toán vị trí tương lai dựa trên ping
                local ping = LocalPlayer:GetNetworkPing() * 2
                local predictPos = targetHRP.Position + (targetHRP.AssemblyLinearVelocity * ping)
                
                local cam = Workspace.CurrentCamera
                local myScreen, myOn = cam:WorldToViewportPoint(myHRP.Position)
                local tScreen, tOn = cam:WorldToViewportPoint(predictPos)
                
                if myOn and tOn then
                    PredictLine.From = Vector2.new(myScreen.X, myScreen.Y)
                    PredictLine.To = Vector2.new(tScreen.X, tScreen.Y)
                    PredictLine.Visible = true
                    PredictDot.Position = Vector2.new(tScreen.X, tScreen.Y)
                    PredictDot.Visible = true
                else
                    PredictLine.Visible = false
                    PredictDot.Visible = false
                end
            end
        else
            PredictLine.Visible = false
            PredictDot.Visible = false
        end
    end
end)

-- ==========================================
-- 6. XÂY DỰNG GIAO DIỆN UI
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "DZ_AutoCombat_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

-- Nút Toggle Nhỏ
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(0, 45, 0, 45)
ToggleBtn.Position = UDim2.new(0, 20, 0.5, -22)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
ToggleBtn.Text = "⚡"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 20
ToggleBtn.BorderSizePixel = 0
ToggleBtn.Parent = ScreenGui
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(1, 0)
local Stroke = Instance.new("UIStroke", ToggleBtn)
Stroke.Color = Color3.fromRGB(255, 50, 50)
Stroke.Thickness = 2

-- Bảng Chính
local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 300, 0, 380)
MainFrame.Position = UDim2.new(0.5, -150, 0.5, -190)
MainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Visible = false
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 8)

-- Thanh Tiêu Đề
local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 35)
TitleBar.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
TitleBar.Parent = MainFrame
Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0, 8)
local TitleText = Instance.new("TextLabel")
TitleText.Size = UDim2.new(1, -40, 1, 0)
TitleText.Position = UDim2.new(0, 10, 0, 0)
TitleText.BackgroundTransparency = 1
TitleText.Text = "⚡ AUTO COMBAT v4"
TitleText.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleText.Font = Enum.Font.GothamBold
TitleText.TextSize = 12
TitleText.TextXAlignment = Enum.TextXAlignment.Left
TitleText.Parent = TitleBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 25, 0, 25)
CloseBtn.Position = UDim2.new(1, -30, 0, 5)
CloseBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.BorderSizePixel = 0
CloseBtn.Parent = TitleBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 4)
CloseBtn.MouseButton1Click:Connect(function() MainFrame.Visible = false end)
ToggleBtn.MouseButton1Click:Connect(function() MainFrame.Visible = not MainFrame.Visible end)

-- Kéo Thả UI
local dragging, dragInput, dragStart, startPos
TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = input.Position; startPos = MainFrame.Position
        input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
    end
end)
TitleBar.InputChanged:Connect(function(input) 
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end 
end)
UIS.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-- Nút Bật/Tắt Combat
local StartBtn = Instance.new("TextButton")
StartBtn.Size = UDim2.new(0.45, 0, 0, 30); StartBtn.Position = UDim2.new(0.03, 0, 0, 45)
StartBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 0); StartBtn.Text = "START"; StartBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
StartBtn.Font = Enum.Font.GothamBold; StartBtn.Parent = MainFrame
Instance.new("UICorner", StartBtn).CornerRadius = UDim.new(0, 4)

local StopBtn = Instance.new("TextButton")
StopBtn.Size = UDim2.new(0.45, 0, 0, 30); StopBtn.Position = UDim2.new(0.52, 0, 0, 45)
StopBtn.BackgroundColor3 = Color3.fromRGB(200, 0, 0); StopBtn.Text = "STOP"; StopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
StopBtn.Font = Enum.Font.GothamBold; StopBtn.Parent = MainFrame
Instance.new("UICorner", StopBtn).CornerRadius = UDim.new(0, 4)

StartBtn.MouseButton1Click:Connect(function() Config.AutoCombat = true StartBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 0) end)
StopBtn.MouseButton1Click:Connect(function() Config.AutoCombat = false StartBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 0) end)

-- Bảng Thông Tin Target
local InfoFrame = Instance.new("Frame")
InfoFrame.Size = UDim2.new(0.94, 0, 0, 60); InfoFrame.Position = UDim2.new(0.03, 0, 0, 85)
InfoFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25); InfoFrame.Parent = MainFrame
Instance.new("UICorner", InfoFrame).CornerRadius = UDim.new(0, 6)

local TargetLabel = Instance.new("TextLabel")
TargetLabel.Size = UDim2.new(1, -10, 1, 0); TargetLabel.Position = UDim2.new(0, 5, 0, 0)
TargetLabel.BackgroundTransparency = 1; TargetLabel.Text = "🎯 TARGET: None"
TargetLabel.TextColor3 = Color3.fromRGB(255, 255, 255); TargetLabel.Font = Enum.Font.Gotham
TargetLabel.TextSize = 11; TargetLabel.TextXAlignment = Enum.TextXAlignment.Left; TargetLabel.TextYAlignment = Enum.TextYAlignment.Top
TargetLabel.Parent = InfoFrame

RunService.RenderStepped:Connect(function()
    if CurrentTarget and CurrentTarget.Character then
        local hum = CurrentTarget.Character:FindFirstChildOfClass("Humanoid")
        local hrp = CurrentTarget.Character:FindFirstChild("HumanoidRootPart")
        if hum and hrp and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
            local dist = math.floor((LocalPlayer.Character.HumanoidRootPart.Position - hrp.Position).Magnitude)
            TargetLabel.Text = "🎯 TARGET: " .. CurrentTarget.Name .. "\n❤️ HP: " .. math.floor(hum.Health) .. " | 📏 " .. dist .. " studs"
        end
    else
        TargetLabel.Text = "🎯 TARGET: None\nĐang quét mục tiêu..."
    end
end)

-- Nút Mở Setting
local SettingBtn = Instance.new("TextButton")
SettingBtn.Size = UDim2.new(0.94, 0, 0, 25); SettingBtn.Position = UDim2.new(0.03, 0, 0, 155)
SettingBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40); SettingBtn.Text = "⚙️ CÀI ĐẶT MACRO [ SETTING ]"
SettingBtn.TextColor3 = Color3.fromRGB(200, 200, 200); SettingBtn.Font = Enum.Font.GothamBold; SettingBtn.TextSize = 11; SettingBtn.Parent = MainFrame
Instance.new("UICorner", SettingBtn).CornerRadius = UDim.new(0, 4)

-- Bảng Setting
local SettingsFrame = Instance.new("ScrollingFrame")
SettingsFrame.Size = UDim2.new(0.94, 0, 0, 150); SettingsFrame.Position = UDim2.new(0.03, 0, 0, 185)
SettingsFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20); SettingsFrame.BorderSizePixel = 0; SettingsFrame.ScrollBarThickness = 2
SettingsFrame.Visible = false; SettingsFrame.Parent = MainFrame
Instance.new("UICorner", SettingsFrame).CornerRadius = UDim.new(0, 6)
local SLayout = Instance.new("UIListLayout", SettingsFrame); SLayout.Padding = UDim.new(0, 2); SLayout.SortOrder = Enum.SortOrder.LayoutOrder

SettingBtn.MouseButton1Click:Connect(function() SettingsFrame.Visible = not SettingsFrame.Visible end)

local function CreateCheckbox(parent, slotName, keyName)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.48, -5, 0, 25); btn.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    btn.Text = " " .. slotName .. " - " .. keyName; btn.TextColor3 = Color3.fromRGB(200, 200, 200)
    btn.Font = Enum.Font.Gotham; btn.TextSize = 10; btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    
    local box = Instance.new("Frame")
    box.Size = UDim2.new(0, 12, 0, 12); box.Position = UDim2.new(1, -16, 0.5, -6)
    box.BackgroundColor3 = Config.Macro[slotName][keyName] and Color3.fromRGB(50, 255, 50) or Color3.fromRGB(255, 50, 50)
    box.Parent = btn; Instance.new("UICorner", box).CornerRadius = UDim.new(0, 2)
    
    btn.MouseButton1Click:Connect(function()
        Config.Macro[slotName][keyName] = not Config.Macro[slotName][keyName]
        box.BackgroundColor3 = Config.Macro[slotName][keyName] and Color3.fromRGB(50, 255, 50) or Color3.fromRGB(255, 50, 50)
    end)
end

local s1 = Instance.new("TextLabel") s1.Size = UDim2.new(1,0,0,15) s1.BackgroundTransparency = 1 s1.Text = "SLOT 1 (Võ)" s1.TextColor3 = Color3.fromRGB(255,255,255) s1.Font = Enum.Font.GothamBold s1.TextSize = 10 s1.Parent = SettingsFrame
CreateCheckbox(SettingsFrame, "Slot1", "Z") CreateCheckbox(SettingsFrame, "Slot1", "X") CreateCheckbox(SettingsFrame, "Slot1", "C")

local s2 = Instance.new("TextLabel") s2.Size = UDim2.new(1,0,0,15) s2.BackgroundTransparency = 1 s2.Text = "SLOT 2 (Trái)" s2.TextColor3 = Color3.fromRGB(255,255,255) s2.Font = Enum.Font.GothamBold s2.TextSize = 10 s2.Parent = SettingsFrame
CreateCheckbox(SettingsFrame, "Slot2", "Z") CreateCheckbox(SettingsFrame, "Slot2", "X") CreateCheckbox(SettingsFrame, "Slot2", "C") CreateCheckbox(SettingsFrame, "Slot2", "V")

local s3 = Instance.new("TextLabel") s3.Size = UDim2.new(1,0,0,15) s3.BackgroundTransparency = 1 s3.Text = "SLOT 3 (Kiếm)" s3.TextColor3 = Color3.fromRGB(255,255,255) s3.Font = Enum.Font.GothamBold s3.TextSize = 10 s3.Parent = SettingsFrame
CreateCheckbox(SettingsFrame, "Slot3", "Z") CreateCheckbox(SettingsFrame, "Slot3", "X")

local s4 = Instance.new("TextLabel") s4.Size = UDim2.new(1,0,0,15) s4.BackgroundTransparency = 1 s4.Text = "SLOT 4 (Súng)" s4.TextColor3 = Color3.fromRGB(255,255,255) s4.Font = Enum.Font.GothamBold s4.TextSize = 10 s4.Parent = SettingsFrame
CreateCheckbox(SettingsFrame, "Slot4", "Z") CreateCheckbox(SettingsFrame, "Slot4", "X")

-- Nút Tiện Ích (Utils)
local UtilsFrame = Instance.new("Frame")
UtilsFrame.Size = UDim2.new(0.94, 0, 0, 30); UtilsFrame.Position = UDim2.new(0.03, 0, 0, 340)
UtilsFrame.BackgroundTransparency = 1; UtilsFrame.Parent = MainFrame

local function CreateUtilBtn(text, posX, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.23, 0, 1, 0); btn.Position = UDim2.new(posX, 0, 0, 0)
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40); btn.Text = text; btn.TextColor3 = Color3.fromRGB(200, 200, 200)
    btn.Font = Enum.Font.Gotham; btn.TextSize = 9; btn.Parent = UtilsFrame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    btn.MouseButton1Click:Connect(function()
        callback()
        btn.BackgroundColor3 = Color3.fromRGB(80, 80, 80); task.wait(0.1); btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    end)
end

CreateUtilBtn("Noclip", 0, function() Config.Noclip = not Config.Noclip end)
CreateUtilBtn("Fly", 0.25, function() Config.Fly = not Config.Fly ToggleFly() end)
CreateUtilBtn("NoStun", 0.5, function() Config.NoStun = not Config.NoStun end)
CreateUtilBtn("FixLag", 0.75, function() Config.FixLag = not Config.FixLag ToggleFixLag() end)

print("DZ Auto Combat v4 Loaded Successfully!")
