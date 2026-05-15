-- [[ Rivals 전용 하이엔드 + 에임봇 + 사일런트 에임 - GPDMD KOREA ]] --

local g = game
local plrs = g:GetService("Players")
local rs = g:GetService("RunService")
local lp = plrs.LocalPlayer
local uis = game:GetService("UserInputService")
local mouse = lp:GetMouse()

-- [ Fluent UI 라이브러리 로드 ]
local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()

-- [ UI 창 생성 ]
local Window = Fluent:CreateWindow({
    Title = "GPDMD Rivals 하이엔드",
    SubTitle = "by 헤응 (Aimbot Edition)",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 500),
    Acrylic = false, 
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.RightShift
})

-- [ 탭 생성 ]
local Tabs = {
    Combat = Window:AddTab({ Title = "전투", Icon = "crosshair" }),
    Movement = Window:AddTab({ Title = "이동/디싱크", Icon = "move" }),
    Settings = Window:AddTab({ Title = "설정", Icon = "settings" })
}

-- [ 변수 설정 ]
local idk = false -- 월뱅
local FlyEnabled = false
local FlySpeed = 50
local SpinEnabled = false
local SpinSpeed = 50

-- [ 에임봇 설정 ]
local AimbotEnabled = false
local SilentAimEnabled = false
local AimbotSmoothing = 0.1 -- 낮을수록 빠름
local FOVRadius = 200

-- [ 자동 획득 설정 ]
local collectHealth = true
local collectAmmo = true

-- [[ 1. 전투 기능 설정 ]] --
Tabs.Combat:AddToggle("WallBangV2", { Title = "투사체 월뱅 (자동 유도)", Default = false }):OnChanged(function(Value) idk = Value end)
Tabs.Combat:AddToggle("Aimbot", { Title = "에임봇 (우클릭 유지)", Default = false }):OnChanged(function(Value) AimbotEnabled = Value end)
Tabs.Combat:AddToggle("SilentAim", { Title = "사일런트 에임 (총알 유도)", Default = false }):OnChanged(function(Value) SilentAimEnabled = Value end)

Tabs.Combat:AddSlider("FOV", {
    Title = "에임 범위 (FOV)",
    Default = 200,
    Min = 50,
    Max = 800,
    Rounding = 0,
    Callback = function(Value) FOVRadius = Value end
})

-- [[ 2. 에임봇 핵심 로직 ]] --
local function getClosestPlayerToCursor()
    local target = nil
    local shortestDistance = FOVRadius

    for _, v in pairs(plrs:GetPlayers()) do
        if v ~= lp and v.Character and v.Character:FindFirstChild("Humanoid") and v.Character.Humanoid.Health > 0 then
            local head = v.Character:FindFirstChild("Head")
            if head then
                local pos, onScreen = workspace.CurrentCamera:WorldToViewportPoint(head.Position)
                if onScreen then
                    local distance = (Vector2.new(pos.X, pos.Y) - uis:GetMouseLocation()).Magnitude
                    if distance < shortestDistance then
                        target = head
                        shortestDistance = distance
                    end
                end
            end
        end
    end
    return target
end

-- 에임봇 작동 (우클릭)
rs.RenderStepped:Connect(function()
    if AimbotEnabled and uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        local target = getClosestPlayerToCursor()
        if target then
            local cam = workspace.CurrentCamera
            cam.CFrame = cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position, target.Position), AimbotSmoothing)
        end
    end
end)

-- [[ 3. 사일런트 에임 & 투사체 로직 ]] --
local currentTargetHitbox = nil

-- 타겟 갱신 루프
task.spawn(function()
    while task.wait(0.1) do
        if not (idk or SilentAimEnabled) then currentTargetHitbox = nil continue end
        currentTargetHitbox = getClosestPlayerToCursor()
    end
end)

workspace.ChildAdded:Connect(function(v)
    task.wait() -- 투사체 생성 대기
    if (idk or SilentAimEnabled) and currentTargetHitbox then
        local pNames = {["CoreProjectile"]=true, ["Slingshot"]=true, ["Daggers"]=true, ["Bow"]=true, ["Paintball Gun"]=true, ["Bullet"]=true}
        if pNames[v.Name] or v:IsA("BasePart") then
            task.spawn(function()
                local s = tick()
                while v and v.Parent and (tick() - s) < 1.5 do
                    if currentTargetHitbox then
                        v.CFrame = currentTargetHitbox.CFrame
                        v.AssemblyLinearVelocity = Vector3.zero
                        if firetouchinterest then
                            firetouchinterest(currentTargetHitbox, v, 0)
                            firetouchinterest(currentTargetHitbox, v, 1)
                        end
                    end
                    task.wait()
                end
            end)
        end
    end
end)

-- [[ 4. 이동 및 자동 획득 (기존 유지) ]] --
Tabs.Movement:AddToggle("FlyToggle", { Title = "비행 기능 (Fly)", Default = false }):OnChanged(function(v) FlyEnabled = v end)
Tabs.Movement:AddSlider("FlySlider", { Title = "비행 속도", Min = 1, Max = 5000, Default = 50, Rounding = 0, Callback = function(v) FlySpeed = v end })
Tabs.Movement:AddToggle("SpinToggle", { Title = "스핀 봇", Default = false }):OnChanged(function(v) SpinEnabled = v end)

rs.RenderStepped:Connect(function()
    if lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") then
        local hrp = lp.Character.HumanoidRootPart
        local cam = workspace.CurrentCamera
        
        if FlyEnabled then
            local moveDir = Vector3.zero
            if uis:IsKeyDown("W") then moveDir += cam.CFrame.LookVector end
            if uis:IsKeyDown("S") then moveDir -= cam.CFrame.LookVector end
            if uis:IsKeyDown("A") then moveDir -= cam.CFrame.RightVector end
            if uis:IsKeyDown("D") then moveDir += cam.CFrame.RightVector end
            hrp.Velocity = moveDir * FlySpeed
        end
        
        if SpinEnabled then
            hrp.CFrame *= CFrame.Angles(0, math.rad(SpinSpeed), 0)
        end

        -- 자동 획득 (0.5초마다 체크하여 렉 방지)
        if tick() % 0.5 < 0.03 then
            for _, obj in pairs(workspace:GetChildren()) do
                if obj.Name == "_drop" and obj:IsA("BasePart") then
                    firetouchinterest(hrp, obj, 0)
                    firetouchinterest(hrp, obj, 1)
                end
            end
        end
    end
end)

Fluent:Notify({ Title = "GPDMD Rivals", Content = "에임봇 & 사일런트 에임 로드 완료!", Duration = 5 })
