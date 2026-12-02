--[[
    DZ BLOX FRUITS - AUTO BOUNTY v8.5 (PHẦN 1/3)
    Config + Fix Lag + Noclip + Targets
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- ==========================================
-- 1. CONFIG & STATE
-- ==========================================
local Config = {
    Hash = "203eed6e",
    TargetHP = 5000,
    FlySpeed = 375,
    BoostSpeed = 350,
    MinDistance = 50,
    CinematicDuration = 5,
    AutoCombat = false,
    LockCam = false,
    Noclip = false,
    OrbitAngle = 0,
    OrbitSpeed = 12,
    OrbitBobbing = 5,
    DodgeDistance = 150,
    DodgeDuration = 2,
    DodgeOrbitRadius = 200,
    DodgeOrbitSpeed = 20,
}

local Targets = {}
local CurrentTarget = nil
local TargetIndex = 1
local BV, BG = nil, nil
local IsCinematic = false
local CinematicStartTime = 0
local StartCamPos = Vector3.zero
local DodgeCooldown = 0
local defaultCamType = Workspace.CurrentCamera.CameraType

local DodgeState = {
    Active = false,
    EndTime = 0,
    CenterPoint = nil,
    Angle = 0,
}

-- ==========================================
-- 2. EXTREME FIX LAG (MỜ ẢO)
-- ==========================================
local FixLagEnabled = false

local function ExtremeFixLag()
    pcall(function()
        Lighting.Brightness = 0.5
        Lighting.ClockTime = 14
        Lighting.GlobalShadows = false
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
        Lighting.FogEnd = 800
        Lighting.FogStart = 100
        Lighting.FogColor = Color3.fromRGB(180, 180, 200)
        Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 170)
        Lighting.Ambient = Color3.fromRGB(120, 120, 140)
        Lighting.ShadowSoftness = 0
    end)

    pcall(function()
        if Workspace:FindFirstChild("Terrain") then Workspace.Terrain:Clear() end
    end)

    for _, v in pairs(Lighting:GetChildren()) do
        if v:IsA("BloomEffect") or v:IsA("BlurEffect")
           or v:IsA("SunRaysEffect") or v:IsA("DepthOfFieldEffect") then
            pcall(function() v:Destroy() end)
        end
    end

    if not Workspace:FindFirstChild("DZ_Baseplate") then
        local plate = Instance.new("Part")
        plate.Name = "DZ_Baseplate"
        plate.Size = Vector3.new(10000, 20, 10000)
        plate.Position = Vector3.new(0, -10, 0)
        plate.Anchored = true
        plate.CanCollide = true
        plate.Material = Enum.Material.SmoothPlastic
        plate.Color = Color3.fromRGB(80, 80, 100)
        plate.Transparency = 0.5
        plate.Parent = Workspace
    end

    for _, obj in pairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") then
            local isModel = obj:FindFirstAncestorOfClass("Model")
            local hasHumanoid = isModel and isModel:FindFirstChildOfClass("Humanoid")
            local isCharacter = obj.Parent and obj.Parent:FindFirstChildOfClass("Humanoid")

            if not hasHumanoid and not isCharacter and obj.Name ~= "DZ_Baseplate" then
                pcall(function()
                    if obj.Size.Magnitude < 20 or not obj.CanCollide then
                        obj.Transparency = 0.95
                        obj.CanCollide = false
                        obj.CastShadow = false
                        obj.Material = Enum.Material.SmoothPlastic
                    else
                        obj.Transparency = 0.85
                        obj.CastShadow = false
                        obj.Material = Enum.Material.SmoothPlastic
                        obj.Reflectance = 0
                    end
                    obj.Color = Color3.fromRGB(80, 80, 110)
                end)
            end
        elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or
               obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Explosion") or
               obj:IsA("Beam") or obj:IsA("Highlight") or obj:IsA("Decal") or
               obj:IsA("Texture") or obj:IsA("SurfaceAppearance") or obj:IsA("PointLight") or
               obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
            if not obj:FindFirstAncestorOfClass("ScreenGui") then
                pcall(function() obj:Destroy() end)
            end
        elseif obj:IsA("MeshPart") or obj:IsA("UnionOperation") or obj:IsA("NegateOperation") then
            local isModel = obj:FindFirstAncestorOfClass("Model")
            local hasHumanoid = isModel and isModel:FindFirstChildOfClass("Humanoid")
            if not hasHumanoid then
                pcall(function()
                    obj.Transparency = 0.9
                    obj.CastShadow = false
                end)
            end
        end
    end

    print("[DZ] Fix Lag: Map đã thành mờ ảo!")
end

task.spawn(function()
    task.wait(1)
    FixLagEnabled = true
    ExtremeFixLag()
end)

task.spawn(function()
    while task.wait(10) do
        if FixLagEnabled then
            pcall(ExtremeFixLag)
        end
    end
end)

-- ==========================================
-- 3. NOCLIP & TÌM ĐỊCH
-- ==========================================
RunService.Stepped:Connect(function()
    if Config.Noclip and LocalPlayer.Character then
        for _, v in pairs(LocalPlayer.Character:GetDescendants()) do
            if v:IsA("BasePart") and v.CanCollide then v.CanCollide = false end
        end
    end
end)

local function UpdateTargets()
    local valid = {}
    local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not myHRP then return end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > Config.TargetHP and not p.Character:FindFirstChildOfClass("ForceField") then
                table.insert(valid, p)
            end
        end
    end

    table.sort(valid, function(a, b)
        return (a.Character.HumanoidRootPart.Position - myHRP.Position).Magnitude <
               (b.Character.HumanoidRootPart.Position - myHRP.Position).Magnitude
    end)
    Targets = valid

    if not CurrentTarget or not CurrentTarget.Character or not CurrentTarget.Character:FindFirstChild("Humanoid")
       or CurrentTarget.Character.Humanoid.Health <= 0 then
        if #Targets > 0 then
            CurrentTarget = Targets[1]
            TargetIndex = 1
            if Config.AutoCombat and Config.LockCam then StartCinematic() end
        else
            CurrentTarget = nil
        end
    end
end
--[[
    DZ BLOX FRUITS - AUTO BOUNTY v8.5 (PHẦN 2/3)
    Combat + Dodge + Fly + Camera + Logic
]]

-- ==========================================
-- 4. COMBAT
-- ==========================================
local lastAttack = 0
local function SilentHit()
    if not Config.AutoCombat or not CurrentTarget or not CurrentTarget.Character then return end
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local targetHRP = CurrentTarget.Character:FindFirstChild("HumanoidRootPart")
    if not hrp or not targetHRP then return end

    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then
        local backpack = LocalPlayer:FindFirstChild("Backpack")
        tool = backpack and backpack:FindFirstChildOfClass("Tool")
    end
    if not tool then return end

    local Modules = ReplicatedStorage:FindFirstChild("Modules")
    if not Modules then return end
    local Net = Modules:FindFirstChild("Net")
    if not Net then return end
    local RegisterHit = Net:FindFirstChild("RE/RegisterHit")
    local RegisterAttack = Net:FindFirstChild("RE/RegisterAttack")

    if RegisterHit and RegisterAttack then
        if tick() - lastAttack >= 0.15 then
            lastAttack = tick()
            pcall(function()
                RegisterHit:FireServer(targetHRP, {}, nil, Config.Hash)
                RegisterAttack:FireServer(0.5, 1)
            end)
        end
    end
end

-- ==========================================
-- 5. DODGE
-- ==========================================
local lastHealth = 0
local function CheckDodge()
    if not Config.AutoCombat then return end
    local char = LocalPlayer.Character
    if not char or not char:FindFirstChild("Humanoid") then return end
    local hum = char.Humanoid
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    if DodgeState.Active then
        if tick() >= DodgeState.EndTime then
            DodgeState.Active = false
            DodgeState.CenterPoint = nil
            print("[Dodge] Hết 2s → fly vào lại")
        end
        lastHealth = hum.Health
        return
    end

    if hum.Health < lastHealth and tick() > DodgeCooldown then
        local targetHRP = CurrentTarget and CurrentTarget.Character and CurrentTarget.Character:FindFirstChild("HumanoidRootPart")
        if targetHRP then
            local dir = (hrp.Position - targetHRP.Position)
            if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
            dir = dir.Unit

            local tpPos = targetHRP.Position + dir * Config.DodgeDistance + Vector3.new(0, 30, 0)
            hrp.CFrame = CFrame.new(tpPos)

            DodgeState.CenterPoint = targetHRP.Position
            DodgeState.Angle = math.atan2(dir.Z, dir.X)

            DodgeState.Active = true
            DodgeState.EndTime = tick() + Config.DodgeDuration
            DodgeCooldown = tick() + Config.DodgeDuration + 1

            if BV then BV.Velocity = Vector3.zero end
            print("[Dodge] TP", Config.DodgeDistance, "studs | xoay quanh target")
        end
    end
    lastHealth = hum.Health
end

-- ==========================================
-- 6. FLY & CAMERA
-- ==========================================
function InitFly()
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        local hrp = char.HumanoidRootPart

        if BV then BV:Destroy() end
        if BG then BG:Destroy() end

        BV = Instance.new("BodyVelocity")
        BV.Name = "AutoFlyBV"
        BV.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        BV.Velocity = Vector3.zero
        BV.Parent = hrp

        BG = Instance.new("BodyGyro")
        BG.Name = "AutoFlyBG"
        BG.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
        BG.P = 10000
        BG.D = 100
        BG.Parent = hrp
    end
end

local function StopFly()
    local char = LocalPlayer.Character
    if char and char:FindFirstChildOfClass("Humanoid") then char.Humanoid.PlatformStand = false end
    if BV then BV:Destroy() BV = nil end
    if BG then BG:Destroy() BG = nil end
end

function StartCinematic()
    if not CurrentTarget then return end
    IsCinematic = true
    CinematicStartTime = tick()
    StartCamPos = Workspace.CurrentCamera.CFrame.Position
    Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
end

-- ==========================================
-- 7. LOGIC CHÍNH
-- ==========================================
RunService.Heartbeat:Connect(function(dt)
    UpdateTargets()
    SilentHit()
    CheckDodge()

    if Config.AutoCombat and CurrentTarget and CurrentTarget.Character then
        local char = LocalPlayer.Character
        local targetHRP = CurrentTarget.Character:FindFirstChild("HumanoidRootPart")

        if char and char:FindFirstChild("HumanoidRootPart") and targetHRP then
            local myHRP = char.HumanoidRootPart
            local hum = char:FindFirstChildOfClass("Humanoid")

            if hum then hum.PlatformStand = true end

            -- ⚡ DODGE: xoay tròn quanh target ở bán kính 150
            if DodgeState.Active and DodgeState.CenterPoint then
                if not BV or not BV.Parent then InitFly() end
                if BV and BG then
                    DodgeState.CenterPoint = targetHRP.Position
                    DodgeState.Angle = DodgeState.Angle + dt * Config.DodgeOrbitSpeed

                    local radius = Config.DodgeOrbitRadius
                    local cx = DodgeState.CenterPoint.X + math.cos(DodgeState.Angle) * radius
                    local cz = DodgeState.CenterPoint.Z + math.sin(DodgeState.Angle) * radius
                    local cy = DodgeState.CenterPoint.Y + 30
                    local orbitPos = Vector3.new(cx, cy, cz)

                    local dir = orbitPos - myHRP.Position
                    if dir.Magnitude > 0.5 then
                        BV.Velocity = dir.Unit * math.min(dir.Magnitude * 5, Config.BoostSpeed * 2)
                    else
                        BV.Velocity = Vector3.zero
                    end
                    BG.CFrame = CFrame.lookAt(myHRP.Position, DodgeState.CenterPoint)
                end
                return
            end

            if not BV or not BV.Parent then InitFly() end

            if BV and BG then
                local dir = targetHRP.Position - myHRP.Position
                local dist = dir.Magnitude

                if dist > 0.1 then
                    local currentSpeed = Config.FlySpeed
                    if dist <= 200 then currentSpeed = Config.BoostSpeed end

                    if IsCinematic then
                        BV.Velocity = dir.Unit * currentSpeed
                        BG.CFrame = CFrame.lookAt(myHRP.Position, targetHRP.Position)
                    else
                        if dist > Config.MinDistance then
                            BV.Velocity = dir.Unit * currentSpeed
                            BG.CFrame = CFrame.lookAt(myHRP.Position, targetHRP.Position)
                        else
                            -- ⚡ ORBIT TRÒN 40 studs
                            local speedFactor = 1 + math.sin(tick() * 8) * 0.5
                            Config.OrbitAngle = Config.OrbitAngle + (dt * Config.OrbitSpeed * speedFactor)
                            local radius = Config.MinDistance
                            local offsetX = math.cos(Config.OrbitAngle) * radius
                            local offsetZ = math.sin(Config.OrbitAngle) * radius
                            local offsetY = math.sin(Config.OrbitAngle * 2) * Config.OrbitBobbing

                            local orbitPos = targetHRP.Position + Vector3.new(offsetX, offsetY, offsetZ)
                            local orbitDir = orbitPos - myHRP.Position

                            if orbitDir.Magnitude > 0.1 then
                                BV.Velocity = orbitDir.Unit * currentSpeed
                            end
                            BG.CFrame = CFrame.lookAt(myHRP.Position, targetHRP.Position)
                        end
                    end
                else
                    BV.Velocity = Vector3.zero
                end
            end
        end
    else
        StopFly()
    end
end)

-- ==========================================
-- 8. CAMERA
-- ==========================================
RunService.RenderStepped:Connect(function()
    local cam = Workspace.CurrentCamera
    if not Config.LockCam or not Config.AutoCombat or not CurrentTarget or not CurrentTarget.Character then
        IsCinematic = false
        if cam.CameraType ~= defaultCamType then
            cam.CameraType = defaultCamType
        end
        return
    end

    local targetHRP = CurrentTarget.Character:FindFirstChild("HumanoidRootPart")
    if not targetHRP then return end

    cam.CameraType = Enum.CameraType.Scriptable
    local targetPos = targetHRP.Position

    if IsCinematic then
        local camTargetPos = targetPos - targetHRP.CFrame.LookVector * 15 + Vector3.new(0, 8, 0)
        local elapsed = tick() - CinematicStartTime
        local alpha = math.clamp(elapsed / Config.CinematicDuration, 0, 1)
        local currentCamPos = StartCamPos:Lerp(camTargetPos, alpha)
        cam.CFrame = CFrame.new(currentCamPos, targetPos)
        if alpha >= 1 then IsCinematic = false end
    else
        local followPos = targetHRP.CFrame * CFrame.new(0, 5, 15)
        cam.CFrame = cam.CFrame:Lerp(followPos, 0.3)
    end
end)
--[[
    DZ BLOX FRUITS - AUTO BOUNTY v8.5 (PHẦN 3/3)
    UI + Update Loop + Cleanup
]]

-- ==========================================
-- 9. UI
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "DZ_AutoCombat_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(0, 45, 0, 45)
ToggleBtn.Position = UDim2.new(0, 20, 0.5, -22)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
ToggleBtn.Text = "⚡"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 20
ToggleBtn.Parent = ScreenGui
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(1, 0)
local Stroke = Instance.new("UIStroke", ToggleBtn)
Stroke.Color = Color3.fromRGB(255, 50, 50)
Stroke.Thickness = 2

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 320, 0, 450)
MainFrame.Position = UDim2.new(0.5, -160, 0.5, -225)
MainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
MainFrame.BorderSizePixel = 0
MainFrame.Visible = false
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 8)

local UIScale = Instance.new("UIScale")
UIScale.Scale = 0.8
UIScale.Parent = MainFrame

local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 35)
TitleBar.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
TitleBar.Parent = MainFrame
Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0, 8)
local TitleText = Instance.new("TextLabel")
TitleText.Size = UDim2.new(1, -40, 1, 0); TitleText.Position = UDim2.new(0, 10, 0, 0)
TitleText.BackgroundTransparency = 1; TitleText.Text = "⚡ AUTO BOUNTY v8.5"
TitleText.TextColor3 = Color3.fromRGB(255, 255, 255); TitleText.Font = Enum.Font.GothamBold; TitleText.TextSize = 12
TitleText.TextXAlignment = Enum.TextXAlignment.Left; TitleText.Parent = TitleBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 25, 0, 25); CloseBtn.Position = UDim2.new(1, -30, 0, 5)
CloseBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50); CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255); CloseBtn.Font = Enum.Font.GothamBold; CloseBtn.BorderSizePixel = 0
CloseBtn.Parent = TitleBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 4)
CloseBtn.MouseButton1Click:Connect(function() MainFrame.Visible = false end)
ToggleBtn.MouseButton1Click:Connect(function() MainFrame.Visible = not MainFrame.Visible end)

local dragging, dragInput, dragStart, startPos
TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = input.Position; startPos = MainFrame.Position
        input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
    end
end)
TitleBar.InputChanged:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end end)
UIS.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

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

StartBtn.MouseButton1Click:Connect(function()
    Config.AutoCombat = true; Config.Noclip = true; StartBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    task.spawn(ExtremeFixLag)
    if CurrentTarget and Config.LockCam then StartCinematic() end
end)

StopBtn.MouseButton1Click:Connect(function()
    Config.AutoCombat = false; Config.Noclip = false; IsCinematic = false
    DodgeState.Active = false
    DodgeState.CenterPoint = nil
    StopFly(); Workspace.CurrentCamera.CameraType = defaultCamType
    StartBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
end)

local InfoFrame = Instance.new("Frame")
InfoFrame.Size = UDim2.new(0.94, 0, 0, 65); InfoFrame.Position = UDim2.new(0.03, 0, 0, 85)
InfoFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25); InfoFrame.Parent = MainFrame
Instance.new("UICorner", InfoFrame).CornerRadius = UDim.new(0, 6)

local AvatarFrame = Instance.new("Frame")
AvatarFrame.Size = UDim2.new(0, 50, 0, 50); AvatarFrame.Position = UDim2.new(0, 5, 0, 7)
AvatarFrame.BackgroundColor3 = Color3.fromRGB(50, 50, 50); AvatarFrame.Parent = InfoFrame
Instance.new("UICorner", AvatarFrame).CornerRadius = UDim.new(0, 4)

local AvatarImg = Instance.new("ImageLabel")
AvatarImg.Size = UDim2.new(1, 0, 1, 0); AvatarImg.BackgroundTransparency = 1
AvatarImg.Parent = AvatarFrame
Instance.new("UICorner", AvatarImg).CornerRadius = UDim.new(0, 4)

local InfoText = Instance.new("TextLabel")
InfoText.Size = UDim2.new(1, -65, 1, 0); InfoText.Position = UDim2.new(0, 60, 0, 0)
InfoText.BackgroundTransparency = 1; InfoText.Text = "Target: None"
InfoText.TextColor3 = Color3.fromRGB(255, 255, 255); InfoText.Font = Enum.Font.Gotham
InfoText.TextSize = 10; InfoText.TextXAlignment = Enum.TextXAlignment.Left; InfoText.TextYAlignment = Enum.TextYAlignment.Top
InfoText.Parent = InfoFrame

local ListFrame = Instance.new("ScrollingFrame")
ListFrame.Size = UDim2.new(0.94, 0, 0, 110); ListFrame.Position = UDim2.new(0.03, 0, 0, 155)
ListFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20); ListFrame.BorderSizePixel = 0
ListFrame.ScrollBarThickness = 2; ListFrame.Parent = MainFrame
Instance.new("UICorner", ListFrame).CornerRadius = UDim.new(0, 6)
local ListLayout = Instance.new("UIListLayout", ListFrame); ListLayout.Padding = UDim.new(0, 2)

local function UpdateTargetListUI()
    for _, v in pairs(ListFrame:GetChildren()) do
        if v:IsA("TextButton") then v:Destroy() end
    end
    for i, p in ipairs(Targets) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -5, 0, 25)
        btn.BackgroundColor3 = (p == CurrentTarget) and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(35, 35, 35)
        btn.Text = "  " .. p.Name .. " (HP: " .. math.floor(p.Character.Humanoid.Health) .. ")"
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Font = Enum.Font.Gotham; btn.TextSize = 10; btn.TextXAlignment = Enum.TextXAlignment.Left; btn.Parent = ListFrame
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
        btn.MouseButton1Click:Connect(function()
            TargetIndex = i; CurrentTarget = p
            if Config.AutoCombat and Config.LockCam then StartCinematic() end
        end)
    end
end

local PrevBtn = Instance.new("TextButton")
PrevBtn.Size = UDim2.new(0.45, 0, 0, 25); PrevBtn.Position = UDim2.new(0.03, 0, 0, 275)
PrevBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40); PrevBtn.Text = "← PREV"
PrevBtn.TextColor3 = Color3.fromRGB(200, 200, 200); PrevBtn.Font = Enum.Font.GothamBold; PrevBtn.TextSize = 10
PrevBtn.Parent = MainFrame
Instance.new("UICorner", PrevBtn).CornerRadius = UDim.new(0, 4)

local NextBtn = Instance.new("TextButton")
NextBtn.Size = UDim2.new(0.45, 0, 0, 25); NextBtn.Position = UDim2.new(0.52, 0, 0, 275)
NextBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40); NextBtn.Text = "NEXT →"
NextBtn.TextColor3 = Color3.fromRGB(200, 200, 200); NextBtn.Font = Enum.Font.GothamBold; NextBtn.TextSize = 10
NextBtn.Parent = MainFrame
Instance.new("UICorner", NextBtn).CornerRadius = UDim.new(0, 4)

PrevBtn.MouseButton1Click:Connect(function()
    if #Targets == 0 then return end
    TargetIndex = TargetIndex - 1
    if TargetIndex < 1 then TargetIndex = #Targets end
    CurrentTarget = Targets[TargetIndex]
    if Config.AutoCombat and Config.LockCam then StartCinematic() end
end)

NextBtn.MouseButton1Click:Connect(function()
    if #Targets == 0 then return end
    TargetIndex = TargetIndex + 1
    if TargetIndex > #Targets then TargetIndex = 1 end
    CurrentTarget = Targets[TargetIndex]
    if Config.AutoCombat and Config.LockCam then StartCinematic() end
end)

local CamBtn = Instance.new("TextButton")
CamBtn.Size = UDim2.new(0.45, 0, 0, 25); CamBtn.Position = UDim2.new(0.03, 0, 0, 305)
CamBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40); CamBtn.Text = "LOCK CAM: OFF"
CamBtn.TextColor3 = Color3.fromRGB(200, 200, 200); CamBtn.Font = Enum.Font.GothamBold; CamBtn.TextSize = 10
CamBtn.Parent = MainFrame
Instance.new("UICorner", CamBtn).CornerRadius = UDim.new(0, 4)

CamBtn.MouseButton1Click:Connect(function()
    Config.LockCam = not Config.LockCam
    CamBtn.Text = "LOCK CAM: " .. (Config.LockCam and "ON" or "OFF")
    if Config.LockCam then
        CamBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
    else
        CamBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        Workspace.CurrentCamera.CameraType = defaultCamType
    end
end)

local NoclipBtn = Instance.new("TextButton")
NoclipBtn.Size = UDim2.new(0.45, 0, 0, 25); NoclipBtn.Position = UDim2.new(0.52, 0, 0, 305)
NoclipBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40); NoclipBtn.Text = "NOCLIP: OFF"
NoclipBtn.TextColor3 = Color3.fromRGB(200, 200, 200); NoclipBtn.Font = Enum.Font.GothamBold; NoclipBtn.TextSize = 10
NoclipBtn.Parent = MainFrame
Instance.new("UICorner", NoclipBtn).CornerRadius = UDim.new(0, 4)

NoclipBtn.MouseButton1Click:Connect(function()
    Config.Noclip = not Config.Noclip
    NoclipBtn.Text = "NOCLIP: " .. (Config.Noclip and "ON" or "OFF")
    if Config.Noclip then
        NoclipBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
    else
        NoclipBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    end
end)

local SpeedLabel = Instance.new("TextLabel")
SpeedLabel.Size = UDim2.new(1, -10, 0, 20); SpeedLabel.Position = UDim2.new(0, 5, 0, 335)
SpeedLabel.BackgroundTransparency = 1; SpeedLabel.Text = "Fly Speed: " .. Config.FlySpeed
SpeedLabel.TextColor3 = Color3.fromRGB(200, 200, 200); SpeedLabel.Font = Enum.Font.Gotham
SpeedLabel.TextSize = 10; SpeedLabel.Parent = MainFrame

local SpeedMinus = Instance.new("TextButton")
SpeedMinus.Size = UDim2.new(0.2, 0, 0, 25); SpeedMinus.Position = UDim2.new(0.03, 0, 0, 360)
SpeedMinus.BackgroundColor3 = Color3.fromRGB(40, 40, 40); SpeedMinus.Text = "-"
SpeedMinus.TextColor3 = Color3.fromRGB(255, 255, 255); SpeedMinus.Font = Enum.Font.GothamBold; SpeedMinus.TextSize = 14
SpeedMinus.Parent = MainFrame
Instance.new("UICorner", SpeedMinus).CornerRadius = UDim.new(0, 4)

local SpeedPlus = Instance.new("TextButton")
SpeedPlus.Size = UDim2.new(0.2, 0, 0, 25); SpeedPlus.Position = UDim2.new(0.25, 0, 0, 360)
SpeedPlus.BackgroundColor3 = Color3.fromRGB(40, 40, 40); SpeedPlus.Text = "+"
SpeedPlus.TextColor3 = Color3.fromRGB(255, 255, 255); SpeedPlus.Font = Enum.Font.GothamBold; SpeedPlus.TextSize = 14
SpeedPlus.Parent = MainFrame
Instance.new("UICorner", SpeedPlus).CornerRadius = UDim.new(0, 4)

SpeedMinus.MouseButton1Click:Connect(function()
    Config.FlySpeed = math.max(50, Config.FlySpeed - 25)
    Config.BoostSpeed = Config.FlySpeed * 2.33
    SpeedLabel.Text = "Fly Speed: " .. Config.FlySpeed
end)

SpeedPlus.MouseButton1Click:Connect(function()
    Config.FlySpeed = math.min(1000, Config.FlySpeed + 25)
    Config.BoostSpeed = Config.FlySpeed * 2.33
    SpeedLabel.Text = "Fly Speed: " .. Config.FlySpeed
end)

-- ==========================================
-- 10. UPDATE UI LOOP
-- ==========================================
task.spawn(function()
    while task.wait(0.5) do
        pcall(UpdateTargetListUI)
        if CurrentTarget and CurrentTarget.Character and CurrentTarget.Character:FindFirstChild("Humanoid") then
            local hum = CurrentTarget.Character.Humanoid
            local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local tHRP = CurrentTarget.Character:FindFirstChild("HumanoidRootPart")
            local dist = (myHRP and tHRP) and math.floor((tHRP.Position - myHRP.Position).Magnitude) or 0
            InfoText.Text = string.format("Target: %s\nHP: %d / %d\nDist: %d studs",
                CurrentTarget.Name,
                math.floor(hum.Health),
                math.floor(hum.MaxHealth),
                dist
            )
            pcall(function()
                AvatarImg.Image = Players:GetUserThumbnailAsync(CurrentTarget.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
            end)
        else
            InfoText.Text = "Target: None"
            AvatarImg.Image = ""
        end
    end
end)

-- ==========================================
-- 11. CLEANUP ON DEATH
-- ==========================================
LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1)
    if Config.AutoCombat then
        InitFly()
    end
end)

print("[DZ] Auto Bounty v8.5 loaded! (Circular Orbit + Foggy Map)")
