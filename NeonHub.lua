--!strict
-- ============================================================================
-- NEON COMBAT HUB — Single-File (Parte 1/4: Foundation)
-- ============================================================================

local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local UserInputService   = game:GetService("UserInputService")
local TweenService       = game:GetService("TweenService")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")

local LP = Players.LocalPlayer

-- ============================================================================
-- 1) CONFIG
-- ============================================================================
local Config = {
    Version = "1.0.0",
    Name    = "NEON COMBAT HUB",
    CombatRemoteName = "NeonCombatFire",
    Theme = {
        Background = Color3.fromRGB(14, 14, 20),
        Panel      = Color3.fromRGB(20, 20, 30),
        PanelAlt   = Color3.fromRGB(26, 26, 38),
        Border     = Color3.fromRGB(45, 45, 65),
        Accent     = Color3.fromRGB(140, 60, 255),
        AccentAlt  = Color3.fromRGB(60, 180, 255),
        Text       = Color3.fromRGB(235, 235, 245),
        TextMuted  = Color3.fromRGB(150, 150, 170),
        Success    = Color3.fromRGB(80, 255, 150),
        Danger     = Color3.fromRGB(255, 80, 100),
        Font       = Enum.Font.Gotham,
        FontBold   = Enum.Font.GothamBold,
    },
    Defaults = {
        Aim = {
            Enabled = false, FOV = 180, FOVThickness = 2,
            FOVColor = Color3.fromRGB(140, 60, 255), FOVAlpha = 0.6,
            Smoothness = 0.25, MaxDistance = 500, TargetPart = "Head",
            VisibilityCheck = true, TeamCheck = true, Sensitivity = 1.0,
        },
        ESP = {
            Box = true, Skeleton = true, Wall = true, Distance = true,
            Name = true, Health = true, TeamCheck = true, MaxDistance = 500,
            BoxColorVisible = Color3.fromRGB(80, 255, 150),
            BoxColorWall    = Color3.fromRGB(255, 80, 100),
            SkeletonColor   = Color3.fromRGB(60, 180, 255),
            TextColor       = Color3.fromRGB(235, 235, 245),
        },
        Trigger = { Enabled = false, Delay = 0.05, MaxDistance = 300, TeamCheck = true },
        UI      = { Scale = 1.0, MenuColor = Color3.fromRGB(140, 60, 255), Animations = true },
        Target  = { Priority = "FOV" },
    },
}

-- ============================================================================
-- 2) UTILS
-- ============================================================================
local Utils = {}

function Utils.clamp(v, min, max) return math.max(min, math.min(max, v)) end
function Utils.lerp(a, b, t) return a + (b - a) * t end

function Utils.new(class, props, children)
    local inst = Instance.new(class)
    for k, v in props do inst[k] = v end
    if children then
        for _, c in children do c.Parent = inst end
    end
    return inst
end

function Utils.corner(r)
    return Utils.new("UICorner", { CornerRadius = r or UDim.new(0, 10) })
end

function Utils.stroke(color, thickness)
    return Utils.new("UIStroke", {
        Color = color or Config.Theme.Border,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

function Utils.padding(p)
    return Utils.new("UIPadding", {
        PaddingTop = UDim.new(0, p), PaddingBottom = UDim.new(0, p),
        PaddingLeft = UDim.new(0, p), PaddingRight = UDim.new(0, p),
    })
end

function Utils.getCharacter(player: Player): (Model?, Humanoid?)
    local char = player.Character
    if not char then return nil, nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil, nil end
    return char, hum
end

function Utils.getPart(char: Model, mode: string): BasePart?
    if mode == "Head" then
        local h = char:FindFirstChild("Head")
        return (h and h:IsA("BasePart")) and h or nil
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.RootPart then return hum.RootPart end
    local t = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
    return (t and t:IsA("BasePart")) and t or nil
end

function Utils.worldToScreen(pos: Vector3): (Vector2?, number?)
    local cam = workspace.CurrentCamera
    if not cam then return nil, nil end
    local sp = cam:WorldToViewportPoint(pos)
    if sp.Z <= 0 then return nil, nil end
    return Vector2.new(sp.X, sp.Y), sp.Z
end

function Utils.isVisible(char: Model, part: BasePart): boolean
    local cam = workspace.CurrentCamera
    if not cam then return false end
    local from = cam.CFrame.Position
    local dir  = part.Position - from
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { cam, char }
    local result = workspace:Raycast(from, dir, params)
    return result == nil
end

function Utils.isEnemy(target: Player, teamCheck: boolean): boolean
    if target == LP then return false end
    if teamCheck and LP.Team ~= nil and target.Team == LP.Team then return false end
    return true
end

function Utils.lookAt(targetPos: Vector3, smooth: number)
    local cam = workspace.CurrentCamera
    if not cam then return end
    if cam.CameraType ~= Enum.CameraType.Custom then return end
    local current  = cam.CFrame
    local targetCF = CFrame.new(current.Position, targetPos)
    cam.CFrame = current:Lerp(targetCF, math.clamp(smooth, 0, 1))
end

-- ============================================================================
-- 3) SETTINGS CONTROLLER
-- ============================================================================
local Settings = { data = {} }

function Settings.load()
    Settings.data = {}
    for sec, vals in Config.Defaults do
        Settings.data[sec] = {}
        for k, v in vals do
            if typeof(v) == "Color3" then
                Settings.data[sec][k] = Color3.new(v.R, v.G, v.B)
            else
                Settings.data[sec][k] = v
            end
        end
    end
end

function Settings.get(sec, key)
    local s = Settings.data[sec]
    return s and s[key]
end

function Settings.set(sec, key, val)
    if not Settings.data[sec] then Settings.data[sec] = {} end
    Settings.data[sec][key] = val
end

Settings.load()

-- ============================================================================
-- 4) FOV CONTROLLER (círculo central)
-- ============================================================================
local FOVController = { gui = nil, circle = nil, stroke = nil, conn = nil }

function FOVController.init()
    local sg = Utils.new("ScreenGui", {
        Name = "FOVOverlay",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    sg.Parent = LP:WaitForChild("PlayerGui")
    FOVController.gui = sg

    local circle = Utils.new("Frame", {
        Name = "Circle",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 180, 0, 180),
        Position = UDim2.new(0.5, -90, 0.5, -90),
        Visible = false,
    })
    circle.Parent = sg
    Utils.corner(UDim.new(1, 0)).Parent = circle

    local stroke = Utils.new("UIStroke", {
        Color = Config.Theme.Accent,
        Thickness = 2,
        Transparency = 0.4,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
    stroke.Parent = circle

    FOVController.circle = circle
    FOVController.stroke = stroke

    FOVController.conn = RunService.RenderStepped:Connect(function()
        FOVController.update()
    end)
end

function FOVController.update()
    local c, s = FOVController.circle, FOVController.stroke
    if not c or not s then return end
    local enabled = Settings.get("Aim", "Enabled")
    c.Visible = enabled
    if not enabled then return end

    local fov = Settings.get("Aim", "FOV")
    c.Size     = UDim2.new(0, fov, 0, fov)
    c.Position = UDim2.new(0.5, -fov / 2, 0.5, -fov / 2)
    s.Color        = Settings.get("Aim", "FOVColor")
    s.Thickness    = Settings.get("Aim", "FOVThickness")
    s.Transparency = 1 - Settings.get("Aim", "FOVAlpha")
end

function FOVController.destroy()
    if FOVController.conn then FOVController.conn:Disconnect() FOVController.conn = nil end
    if FOVController.gui  then FOVController.gui:Destroy()      FOVController.gui  = nil end
end

-- ============================================================================
-- 5) TARGET CONTROLLER
-- ============================================================================
local Target = { current = nil, currentPlayer = nil, currentPart = nil }

function Target.reset()
    Target.current, Target.currentPlayer, Target.currentPart = nil, nil, nil
end

function Target.find()
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local center    = cam.ViewportSize / 2
    local fov       = Settings.get("Aim", "FOV")
    local maxDist   = Settings.get("Aim", "MaxDistance")
    local teamCheck = Settings.get("Aim", "TeamCheck")
    local visCheck  = Settings.get("Aim", "VisibilityCheck")
    local targetPart= Settings.get("Aim", "TargetPart")
    local priority  = Settings.get("Target", "Priority")

    local best, bestPlayer, bestPart, bestMetric = nil, nil, nil, math.huge

    for _, player in Players:GetPlayers() do
        if not Utils.isEnemy(player, teamCheck) then continue end
        local char, hum = Utils.getCharacter(player)
        if not char or not hum then continue end
        local part = Utils.getPart(char, targetPart)
        if not part then continue end
        local sp = Utils.worldToScreen(part.Position)
        if not sp then continue end
        local distFromCenter = (sp - center).Magnitude
        if distFromCenter > fov / 2 then continue end
        local distFromMe = (cam.CFrame.Position - part.Position).Magnitude
        if distFromMe > maxDist then continue end
        if visCheck and not Utils.isVisible(char, part) then continue end
        local metric = (priority == "Distance") and distFromMe or distFromCenter
        if metric < bestMetric then
            bestMetric  = metric
            best        = char
            bestPlayer  = player
            bestPart    = part
        end
    end
    Target.current, Target.currentPlayer, Target.currentPart = best, bestPlayer, bestPart
    return best, bestPlayer, bestPart
end

-- ============================================================================
-- 6) AIM CONTROLLER
-- ============================================================================
local AimController = { conn = nil }

function AimController.init()
    AimController.conn = RunService.RenderStepped:Connect(function()
        if not Settings.get("Aim", "Enabled") then
            Target.reset()
            return
        end
        local _, _, part = Target.find()
        if not part then return end
        local sens   = Settings.get("Aim", "Sensitivity")
        local smooth = Settings.get("Aim", "Smoothness") * (1 / math.max(sens, 0.01))
        smooth = math.clamp(smooth, 0.01, 1)
        Utils.lookAt(part.Position, smooth)
    end)
end

function AimController.destroy()
    if AimController.conn then AimController.conn:Disconnect() AimController.conn = nil end
end
-- ============================================================================
-- NEON COMBAT HUB — Single-File (Parte 2/4: ESP)
-- ============================================================================

local ESP = {
    gui = nil,
    boxes = {},       -- [player] = { container, box, stroke, nameLbl, distLbl, hpBg, hpFill }
    skeletons = {},   -- [player] = { rigType, lines, joints }
    conn = nil,
}

local SKELETON_JOINTS = {
    R6 = {
        {"Head", "Torso"},
        {"Torso", "Left Arm"}, {"Torso", "Right Arm"},
        {"Torso", "Left Leg"}, {"Torso", "Right Leg"},
    },
    R15 = {
        {"Head", "UpperTorso"},
        {"UpperTorso", "LowerTorso"},
        {"UpperTorso", "LeftUpperArm"}, {"UpperTorso", "RightUpperArm"},
        {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
        {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
        {"LowerTorso", "LeftUpperLeg"}, {"LowerTorso", "RightUpperLeg"},
        {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
        {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
    },
}

function ESP.init()
    local sg = Utils.new("ScreenGui", {
        Name = "ESPOverlay",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    sg.Parent = LP:WaitForChild("PlayerGui")
    ESP.gui = sg
    ESP.conn = RunService.RenderStepped:Connect(function() ESP.update() end)
end

local function ensureBox(player)
    local e = ESP.boxes[player]
    if e then return e end

    local container = Utils.new("Frame", {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(0, 10, 0, 10), Visible = false,
    })
    container.Parent = ESP.gui

    local box = Utils.new("Frame", {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
    })
    box.Parent = container

    local stroke = Utils.stroke(Settings.get("ESP", "BoxColorVisible"), 1)
    stroke.Parent = box

    local nameLbl = Utils.new("TextLabel", {
        Text = player.Name, Font = Config.Theme.FontBold, TextSize = 12,
        TextColor3 = Settings.get("ESP", "TextColor"), BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 14),
        Position = UDim2.new(0, 0, 0, -16),
        TextStrokeTransparency = 0.4,
    })
    nameLbl.Parent = container

    local distLbl = Utils.new("TextLabel", {
        Text = "", Font = Config.Theme.Font, TextSize = 11,
        TextColor3 = Settings.get("ESP", "TextColor"), BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 12),
        Position = UDim2.new(0, 0, 1, 2),
        TextStrokeTransparency = 0.4,
    })
    distLbl.Parent = container

    local hpBg = Utils.new("Frame", {
        BackgroundColor3 = Color3.fromRGB(30, 30, 40), BorderSizePixel = 0,
        Size = UDim2.new(0, 3, 1, 0),
        Position = UDim2.new(0, -6, 0, 0),
    })
    hpBg.Parent = container

    local hpFill = Utils.new("Frame", {
        BackgroundColor3 = Config.Theme.Success, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
    })
    hpFill.Parent = hpBg

    e = { container = container, box = box, stroke = stroke,
          nameLbl = nameLbl, distLbl = distLbl, hpBg = hpBg, hpFill = hpFill }
    ESP.boxes[player] = e
    return e
end

local function ensureSkeleton(player, rigType)
    local e = ESP.skeletons[player]
    local joints = SKELETON_JOINTS[rigType] or SKELETON_JOINTS.R6
    if e and e.rigType == rigType then return e end
    if e then
        for _, l in e.lines do l:Destroy() end
    end
    local lines = {}
    for i = 1, #joints do
        local line = Utils.new("Frame", {
            BackgroundColor3 = Settings.get("ESP", "SkeletonColor"),
            BorderSizePixel = 0,
            Size = UDim2.new(0, 1, 0, 1),
            Visible = false,
            AnchorPoint = Vector2.new(0, 0.5),
        })
        line.Parent = ESP.gui
        lines[i] = line
    end
    e = { rigType = rigType, lines = lines, joints = joints }
    ESP.skeletons[player] = e
    return e
end

local function clearBox(player)
    local e = ESP.boxes[player]
    if e then e.container:Destroy() ESP.boxes[player] = nil end
end

local function clearSkeleton(player)
    local e = ESP.skeletons[player]
    if e then
        for _, l in e.lines do l:Destroy() end
        ESP.skeletons[player] = nil
    end
end

function ESP.update()
    local cam = workspace.CurrentCamera
    if not cam then return end

    local useBox   = Settings.get("ESP", "Box")
    local useSkel  = Settings.get("ESP", "Skeleton")
    local useWall  = Settings.get("ESP", "Wall")
    local showName = Settings.get("ESP", "Name")
    local showDist = Settings.get("ESP", "Distance")
    local showHP   = Settings.get("ESP", "Health")
    local teamCheck= Settings.get("ESP", "TeamCheck")
    local maxDist  = Settings.get("ESP", "MaxDistance")
    local colorVis = Settings.get("ESP", "BoxColorVisible")
    local colorWall= Settings.get("ESP", "BoxColorWall")
    local colorSkel= Settings.get("ESP", "SkeletonColor")

    local alive = {}

    for _, player in Players:GetPlayers() do
        if not Utils.isEnemy(player, teamCheck) then continue end
        local char, hum = Utils.getCharacter(player)
        if not char or not hum then continue end

        local root = hum.RootPart
            or char:FindFirstChild("Torso")
            or char:FindFirstChild("HumanoidRootPart")
        if not root or not root:IsA("BasePart") then continue end

        local dist = (cam.CFrame.Position - root.Position).Magnitude
        if dist > maxDist then continue end

        local sp = Utils.worldToScreen(root.Position)
        if not sp then continue end

        alive[player] = true
        local visible = Utils.isVisible(char, root)
        local boxColor = (visible or not useWall) and colorVis or colorWall

        -- BOX ESP
        if useBox then
            local e = ensureBox(player)
            local top, bottom = math.huge, -math.huge
            local left, right = math.huge, -math.huge

            for _, part in char:GetDescendants() do
                if part:IsA("BasePart") then
                    local p1 = Utils.worldToScreen(part.Position + Vector3.new(0, part.Size.Y / 2, 0))
                    local p2 = Utils.worldToScreen(part.Position - Vector3.new(0, part.Size.Y / 2, 0))
                    if p1 and p2 then
                        top    = math.min(top, p1.Y)
                        bottom = math.max(bottom, p2.Y)
                        left   = math.min(left, p1.X - 8)
                        right  = math.max(right, p1.X + 8)
                    end
                end
            end

            if top < bottom and left < right then
                e.container.Visible  = true
                e.container.Position = UDim2.new(0, left, 0, top)
                e.container.Size     = UDim2.new(0, math.max(right - left, 4), 0, math.max(bottom - top, 4))
                e.stroke.Color = boxColor
                e.nameLbl.Text = showName and player.Name or ""
                e.distLbl.Text = showDist and string.format("%dm", math.floor(dist)) or ""
                e.hpBg.Visible = showHP
                e.hpFill.Size  = UDim2.new(1, 0, Utils.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1), 0)
            else
                e.container.Visible = false
            end
        elseif ESP.boxes[player] then
            clearBox(player)
        end

        -- SKELETON ESP
        if useSkel then
            local rigType = char:FindFirstChild("UpperTorso") and "R15" or "R6"
            local e = ensureSkeleton(player, rigType)

            for i, joint in e.joints do
                local a = char:FindFirstChild(joint[1])
                local b = char:FindFirstChild(joint[2])
                local line = e.lines[i]
                if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
                    local sa = Utils.worldToScreen(a.Position)
                    local sb = Utils.worldToScreen(b.Position)
                    if sa and sb then
                        local delta = sb - sa
                        local len   = delta.Magnitude
                        local angle = math.atan2(delta.Y, delta.X)
                        line.Visible   = true
                        line.Position  = UDim2.new(0, sa.X, 0, sa.Y)
                        line.Size      = UDim2.new(0, len, 0, 1.5)
                        line.Rotation  = math.deg(angle)
                        line.BackgroundColor3     = colorSkel
                        line.BackgroundTransparency = visible and 0 or 0.4
                    else
                        line.Visible = false
                    end
                else
                    line.Visible = false
                end
            end
        elseif ESP.skeletons[player] then
            clearSkeleton(player)
        end
    end

    -- Limpeza
    for p in ESP.boxes do
        if not alive[p] then clearBox(p) end
    end
    for p in ESP.skeletons do
        if not alive[p] then clearSkeleton(p) end
    end
end

function ESP.destroy()
    if ESP.conn then ESP.conn:Disconnect() ESP.conn = nil end
    if ESP.gui  then ESP.gui:Destroy()      ESP.gui  = nil end
    ESP.boxes, ESP.skeletons = {}, {}
end
