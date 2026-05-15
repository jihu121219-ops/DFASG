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

-- [[ 4. 이동 및 자동 획득 (스핀 로직만 수정됨) ]] --
Tabs.Movement:AddToggle("FlyToggle", { Title = "비행 기능 (Fly)", Default = false }):OnChanged(function(v) FlyEnabled = v end)
Tabs.Movement:AddSlider("FlySlider", { Title = "비행 속도", Min = 1, Max = 5000, Default = 50, Rounding = 0, Callback = function(v) FlySpeed = v end })
Tabs.Movement:AddToggle("SpinToggle", { Title = "스핀 봇", Default = false }):OnChanged(function(v) SpinEnabled = v end)

rs.RenderStepped:Connect(function()
    if lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") then
        local char = lp.Character
        local hrp = char.HumanoidRootPart
        local hum = char:FindFirstChildOfClass("Humanoid")
        local cam = workspace.CurrentCamera
        
        -- 비행
        if FlyEnabled then
            local moveDir = Vector3.zero
            if uis:IsKeyDown("W") then moveDir += cam.CFrame.LookVector end
            if uis:IsKeyDown("S") then moveDir -= cam.CFrame.LookVector end
            if uis:IsKeyDown("A") then moveDir -= cam.CFrame.RightVector end
            if uis:IsKeyDown("D") then moveDir += cam.CFrame.RightVector end
            hrp.Velocity = moveDir * FlySpeed
        end
        
        -- [[ 사지분해 댄스 스핀봇 핵심 ]]
        if SpinEnabled then
            local t = tick()
            -- 전체 회전
            hrp.CFrame *= CFrame.Angles(0, math.rad(SpinSpeed), 0)
            
            if hum then hum.PlatformStand = true end

            -- 머리 (Neck) 분리 회전
            local neck = char:FindFirstChild("Head") and char.Head:FindFirstChild("Neck")
            if neck then neck.C0 = CFrame.new(0, 1 + math.sin(t*20)*0.5, 0) * CFrame.Angles(math.rad(t*900%360), math.rad(t*800%360), 0) end
            
            -- 허리 (Waist) 상체 분리 회전
            local waist = char:FindFirstChild("UpperTorso") and char.UpperTorso:FindFirstChild("Waist")
            if waist then waist.C0 = CFrame.new(0, 0.8 + math.sin(t*15)*0.7, 0) * CFrame.Angles(0, math.rad(t*1000%360), math.rad(math.sin(t*10)*40)) end

            -- 팔 (Shoulders) 분리 회전
            local rShoulder = char:FindFirstChild("RightUpperArm") and char.RightUpperArm:FindFirstChild("RightShoulder")
            if rShoulder then rShoulder.C0 = CFrame.new(1.5 + math.cos(t*25)*0.5, 0.5, 0) * CFrame.Angles(math.rad(t*1200%360), 0, 0) end

            local lShoulder = char:FindFirstChild("LeftUpperArm") and char.LeftUpperArm:FindFirstChild("LeftShoulder")
            if lShoulder then lShoulder.C0 = CFrame.new(-1.5 - math.cos(t*25)*0.5, 0.5, 0) * CFrame.Angles(math.rad(t*1200%360), 0, 0) end

            -- 다리 (Hips) 분리 회전
            local rHip = char:FindFirstChild("RightUpperLeg") and char.RightUpperLeg:FindFirstChild("RightHip")
            if rHip then rHip.C0 = CFrame.new(0.5, -1 - math.sin(t*30)*0.5, 0) * CFrame.Angles(math.rad(t*1500%360), 0, 0) end

            local lHip = char:FindFirstChild("LeftUpperLeg") and char.LeftUpperLeg:FindFirstChild("LeftHip")
            if lHip then lHip.C0 = CFrame.new(-0.5, -1 - math.sin(t*30)*0.5, 0) * CFrame.Angles(math.rad(t*1500%360), 0, 0) end
        else
            -- 스핀 해제 시 원래대로 복구
            if hum and hum.PlatformStand then 
                hum.PlatformStand = false 
                local neck = char:FindFirstChild("Head") and char.Head:FindFirstChild("Neck")
                if neck then neck.C0 = CFrame.new(0, 1, 0) * CFrame.Angles(math.rad(-90), 0, math.rad(180)) end
                local waist = char:FindFirstChild("UpperTorso") and char.UpperTorso:FindFirstChild("Waist")
                if waist then waist.C0 = CFrame.new(0, 0.8, 0) end
                local rs = char:FindFirstChild("RightUpperArm") and char.RightUpperArm:FindFirstChild("RightShoulder")
                if rs then rs.C0 = CFrame.new(1.5, 0.5, 0) end
                local ls = char:FindFirstChild("LeftUpperArm") and char.LeftUpperArm:FindFirstChild("LeftShoulder")
                if ls then ls.C0 = CFrame.new(-1.5, 0.5, 0) end
                local rh = char:FindFirstChild("RightUpperLeg") and char.RightUpperLeg:FindFirstChild("RightHip")
                if rh then rh.C0 = CFrame.new(0.5, -1, 0) end
                local lh = char:FindFirstChild("LeftUpperLeg") and char.LeftUpperLeg:FindFirstChild("LeftHip")
                if lh then lh.C0 = CFrame.new(-0.5, -1, 0) end
            end
        end

        -- 자동 획득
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

Fluent:Notify({ Title = "GPDMD Rivals", Content = "사지분해 댄스 스핀 활성화!", Duration = 5 })
