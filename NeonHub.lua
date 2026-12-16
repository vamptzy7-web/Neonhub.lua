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
-- ============================================================================
-- NEON COMBAT HUB — Single-File (Parte 3/4: Trigger + UI Foundation)
-- ============================================================================

-- ============================================================================
-- 7) TRIGGER CONTROLLER
-- ============================================================================
local Trigger = { lastFire = 0, remote = nil, conn = nil }

function Trigger.init()
    Trigger.remote = ReplicatedStorage:FindFirstChild(Config.CombatRemoteName)
    Trigger.conn = RunService.Heartbeat:Connect(function()
        if not Settings.get("Trigger", "Enabled") then return end
        local now = tick()
        if now - Trigger.lastFire < Settings.get("Trigger", "Delay") then return end

        local char, _, part = Target.find()
        if not part then return end

        local cam = workspace.CurrentCamera
        if not cam then return end
        local center = cam.ViewportSize / 2
        local sp = Utils.worldToScreen(part.Position)
        if not sp then return end
        if (sp - center).Magnitude > 15 then return end

        local dist = (cam.CFrame.Position - part.Position).Magnitude
        if dist > Settings.get("Trigger", "MaxDistance") then return end

        Trigger.lastFire = now

        if Trigger.remote and Trigger.remote:IsA("RemoteEvent") then
            Trigger.remote:FireServer(part)
        else
            local tool = char and char:FindFirstChildOfClass("Tool")
            if tool then pcall(function() tool:Activate() end) end
        end
    end)
end

function Trigger.destroy()
    if Trigger.conn then Trigger.conn:Disconnect() Trigger.conn = nil end
end

-- ============================================================================
-- 8) UI FOUNDATION
-- ============================================================================
local UI = {
    gui = nil, main = nil, header = nil, content = nil,
    tabBar = nil, tabs = {}, activeTab = "Combat",
    connections = {}, minimized = false,
    dragStart = nil, dragPos = nil,
}

local function addConn(c)
    table.insert(UI.connections, c)
    return c
end

-- ---------------------------------------------------------------------------
-- Control builders
-- ---------------------------------------------------------------------------
local function makeRow(page, label, order)
    local row = Utils.new("Frame", {
        BackgroundColor3 = Config.Theme.Panel,
        BorderSizePixel = 0,
        Size = UDim2.new(1, -20, 0, 30),
        LayoutOrder = order,
    })
    row.Parent = page
    Utils.corner(UDim.new(0, 8)).Parent = row

    local lbl = Utils.new("TextLabel", {
        Text = label, Font = Config.Theme.Font, TextSize = 13,
        TextColor3 = Config.Theme.Text, BackgroundTransparency = 1,
        Position = UDim2.new(0, 10, 0, 0),
        Size = UDim2.new(0.55, -10, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    lbl.Parent = row
    return row
end

local function makeToggle(page, label, order, initial, onChange)
    local row = makeRow(page, label, order)
    local state = initial and true or false

    local btn = Utils.new("TextButton", {
        Text = state and "ON" or "OFF",
        Font = Config.Theme.FontBold, TextSize = 12,
        TextColor3 = state and Config.Theme.Success or Config.Theme.TextMuted,
        BackgroundColor3 = Config.Theme.PanelAlt, BorderSizePixel = 0,
        Position = UDim2.new(1, -70, 0.5, -12),
        Size = UDim2.new(0, 60, 0, 24),
        AutoButtonColor = false,
    })
    btn.Parent = row
    Utils.corner(UDim.new(0, 6)).Parent = btn
    local stroke = Utils.stroke(state and Config.Theme.Success or Config.Theme.Border, 1)
    stroke.Parent = btn

    local function set(v)
        state = v
        btn.Text = v and "ON" or "OFF"
        btn.TextColor3 = v and Config.Theme.Success or Config.Theme.TextMuted
        stroke.Color = v and Config.Theme.Success or Config.Theme.Border
        onChange(v)
    end

    btn.MouseButton1Click:Connect(function() set(not state) end)
    return btn
end

local function makeSlider(page, label, order, min, max, initial, onChanged, isInt)
    local row = makeRow(page, label, order)

    local track = Utils.new("Frame", {
        BackgroundColor3 = Config.Theme.PanelAlt, BorderSizePixel = 0,
        Position = UDim2.new(0.55, 0, 0.5, -6),
        Size = UDim2.new(0.35, -10, 0, 12),
    })
    track.Parent = row
    Utils.corner(UDim.new(0, 6)).Parent = track

    local fill = Utils.new("Frame", {
        BackgroundColor3 = Config.Theme.Accent, BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0),
    })
    fill.Parent = track
    Utils.corner(UDim.new(0, 6)).Parent = fill

    local valLbl = Utils.new("TextLabel", {
        Text = tostring(initial), Font = Config.Theme.Font, TextSize = 12,
        TextColor3 = Config.Theme.Text, BackgroundTransparency = 1,
        Position = UDim2.new(0.9, 0, 0, 0),
        Size = UDim2.new(0.1, -5, 1, 0),
    })
    valLbl.Parent = row

    local value = initial
    local dragging = false

    local function updateFromX(x)
        local rel = Utils.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        value = min + (max - min) * rel
        if isInt then value = math.floor(value + 0.5) end
        fill.Size = UDim2.new(rel, 0, 1, 0)
        valLbl.Text = tostring(isInt and value or string.format("%.2f", value))
        onChanged(value)
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            updateFromX(input.Position.X)
        end
    end)

    addConn(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromX(input.Position.X)
        end
    end))

    addConn(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))

    local rel0 = (initial - min) / (max - min)
    fill.Size = UDim2.new(rel0, 0, 1, 0)
    return track
end

local function makeColorRow(page, label, order, initial, onChanged)
    local row = makeRow(page, label, order)
    local btn = Utils.new("TextButton", {
        Text = "Color", Font = Config.Theme.Font, TextSize = 12,
        TextColor3 = Config.Theme.Text, BackgroundColor3 = initial,
        BorderSizePixel = 0,
        Position = UDim2.new(1, -70, 0.5, -12),
        Size = UDim2.new(0, 60, 0, 24),
        AutoButtonColor = false,
    })
    btn.Parent = row
    Utils.corner(UDim.new(0, 6)).Parent = btn

    local palette = {
        Color3.fromRGB(140, 60, 255),
        Color3.fromRGB(60, 180, 255),
        Color3.fromRGB(80, 255, 150),
        Color3.fromRGB(255, 80, 100),
        Color3.fromRGB(255, 200, 80),
    }
    local idx = 1
    for i, c in palette do
        if math.abs(c.R - initial.R) < 0.01
        and math.abs(c.G - initial.G) < 0.01
        and math.abs(c.B - initial.B) < 0.01 then
            idx = i
            break
        end
    end

    btn.MouseButton1Click:Connect(function()
        idx = idx % #palette + 1
        local c = palette[idx]
        btn.BackgroundColor3 = c
        onChanged(c)
    end)
    return btn
end

local function makeCycleRow(page, label, order, options, initial, onChanged)
    local row = makeRow(page, label, order)
    local btn = Utils.new("TextButton", {
        Text = initial, Font = Config.Theme.FontBold, TextSize = 12,
        TextColor3 = Config.Theme.Accent, BackgroundColor3 = Config.Theme.PanelAlt,
        BorderSizePixel = 0,
        Position = UDim2.new(1, -90, 0.5, -12),
        Size = UDim2.new(0, 80, 0, 24),
        AutoButtonColor = false,
    })
    btn.Parent = row
    Utils.corner(UDim.new(0, 6)).Parent = btn

    local idx = 1
    for i, opt in options do
        if opt == initial then idx = i break end
    end

    btn.MouseButton1Click:Connect(function()
        idx = idx % #options + 1
        btn.Text = options[idx]
        onChanged(options[idx])
    end)
    return btn
end

-- ---------------------------------------------------------------------------
-- Main window
-- ---------------------------------------------------------------------------
function UI.build()
    local gui = Utils.new("ScreenGui", {
        Name = "NeonCombatHub",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        IgnoreGuiInset = true,
    })
    gui.Parent = LP:WaitForChild("PlayerGui")
    UI.gui = gui

    local main = Utils.new("Frame", {
        Name = "Main",
        BackgroundColor3 = Config.Theme.Background,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 640, 0, 440),
        Position = UDim2.new(0.5, -320, 0.5, -220),
        ClipsDescendants = true,
    })
    main.Parent = gui
    Utils.corner(UDim.new(0, 14)).Parent = main
    local mainStroke = Utils.stroke(Config.Theme.Accent, 1.5)
    mainStroke.Parent = main
    UI.main = main

    -- Header
    local header = Utils.new("Frame", {
        Name = "Header",
        BackgroundColor3 = Config.Theme.Panel,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 44),
    })
    header.Parent = main
    UI.header = header

    local title = Utils.new("TextLabel", {
        Text = Config.Name, Font = Config.Theme.FontBold, TextSize = 18,
        TextColor3 = Config.Theme.Accent, BackgroundTransparency = 1,
        Position = UDim2.new(0, 14, 0, 0),
        Size = UDim2.new(1, -120, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    title.Parent = header

    local function iconBtn(txt, pos, color)
        local b = Utils.new("TextButton", {
            Text = txt, Font = Config.Theme.FontBold, TextSize = 16,
            TextColor3 = color, BackgroundColor3 = Config.Theme.PanelAlt,
            BorderSizePixel = 0, Position = pos,
            Size = UDim2.new(0, 32, 0, 24), AutoButtonColor = false,
        })
        Utils.corner(UDim.new(0, 6)).Parent = b
        b.Parent = header
        return b
    end

    local btnMin   = iconBtn("—", UDim2.new(1, -84, 0, 10), Color3.fromRGB(90, 90, 110))
    local btnClose = iconBtn("✕", UDim2.new(1, -44, 0, 10), Config.Theme.Danger)
    btnMin.MouseButton1Click:Connect(function() UI.minimize() end)
    btnClose.MouseButton1Click:Connect(function() UI.destroy() end)

    -- TabBar
    local tabBar = Utils.new("Frame", {
        Name = "TabBar",
        BackgroundColor3 = Config.Theme.PanelAlt,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 44),
        Size = UDim2.new(1, 0, 0, 34),
    })
    tabBar.Parent = main
    UI.tabBar = tabBar

    Utils.new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
        Parent = tabBar,
    })

    -- Content
    local content = Utils.new("Frame", {
        Name = "Content",
        BackgroundColor3 = Config.Theme.Background,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 78),
        Size = UDim2.new(1, 0, 1, -78),
    })
    content.Parent = main
    UI.content = content

    -- Tabs
    local names = { "Combat", "Visuals", "Target", "Settings", "Information" }
    for i, name in names do
        local btn = Utils.new("TextButton", {
            Name = name, Text = name, Font = Config.Theme.Font,
            TextSize = 13, TextColor3 = Config.Theme.TextMuted,
            BackgroundColor3 = Config.Theme.PanelAlt, BorderSizePixel = 0,
            Size = UDim2.new(0, 110, 0, 28),
            LayoutOrder = i, AutoButtonColor = false,
        })
        Utils.corner(UDim.new(0, 6)).Parent = btn
        Utils.stroke(Config.Theme.Border, 1).Parent = btn
        btn.Parent = tabBar

        btn.MouseEnter:Connect(function()
            if UI.activeTab ~= name then btn.BackgroundColor3 = Config.Theme.Panel end
        end)
        btn.MouseLeave:Connect(function()
            if UI.activeTab ~= name then btn.BackgroundColor3 = Config.Theme.PanelAlt end
        end)
        btn.MouseButton1Click:Connect(function() UI.showTab(name) end)

        -- Página
        local page = Utils.new("ScrollingFrame", {
            Name = "Page_" .. name,
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 4,
            Visible = false,
        })
        page.Parent = content
        Utils.new("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 6),
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Parent = page,
        })
        Utils.padding(10).Parent = page
        UI.tabs[name] = page
    end

    -- Drag binding
    local function bindDrag(target)
        target.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
                UI.dragStart = input.Position
                UI.dragPos   = UI.main.Position
                local c1 = UserInputService.InputChanged:Connect(function(mv)
                    if mv.UserInputType == Enum.UserInputType.MouseMovement
                    or mv.UserInputType == Enum.UserInputType.Touch then
                        local d = mv.Position - UI.dragStart
                        UI.main.Position = UDim2.new(
                            UI.dragPos.X.Scale, UI.dragPos.X.Offset + d.X,
                            UI.dragPos.Y.Scale, UI.dragPos.Y.Offset + d.Y
                        )
                    end
                end)
                local c2 = UserInputService.InputEnded:Connect(function(en)
                    if en.UserInputType == Enum.UserInputType.MouseButton1
                    or en.UserInputType == Enum.UserInputType.Touch then
                        c1:Disconnect()
                        c2:Disconnect()
                    end
                end)
                addConn(c1)
                addConn(c2)
            end
        end)
    end
    bindDrag(header)
    bindDrag(title)

    UI.showTab("Combat")
end

function UI.showTab(name)
    UI.activeTab = name
    for n, page in UI.tabs do page.Visible = (n == name) end
    for _, child in UI.tabBar:GetChildren() do
        if child:IsA("TextButton") then
            local active = child.Name == name
            child.TextColor3      = active and Config.Theme.Accent or Config.Theme.TextMuted
            child.BackgroundColor3 = active and Config.Theme.Panel or Config.Theme.PanelAlt
        end
    end
end

function UI.minimize()
    UI.minimized = not UI.minimized
    local targetY = UI.minimized and -40 or 440
    TweenService:Create(UI.main, TweenInfo.new(0.2), {
        Size = UDim2.new(0, 640, 0, UI.minimized and 44 or targetY),
    }):Play()
end

function UI.destroy()
    for _, c in UI.connections do pcall(function() c:Disconnect() end) end
    UI.connections = {}
    if UI.gui then UI.gui:Destroy() UI.gui = nil end
end
-- ============================================================================
-- NEON COMBAT HUB — Single-File (Parte 4/4: UI Pages + Bootstrap)
-- ============================================================================

local function populateCombat(page)
    local o = 0
    local function n() o = o + 1 return o end

    makeToggle(page, "Aimbot", n(), Settings.get("Aim", "Enabled"),
        function(v) Settings.set("Aim", "Enabled", v) end)

    makeSlider(page, "FOV", n(), 20, 600, Settings.get("Aim", "FOV"),
        function(v) Settings.set("Aim", "FOV", v) end, true)

    makeSlider(page, "FOV Thickness", n(), 1, 10, Settings.get("Aim", "FOVThickness"),
        function(v) Settings.set("Aim", "FOVThickness", v) end, true)

    makeSlider(page, "FOV Alpha", n(), 0, 1, Settings.get("Aim", "FOVAlpha"),
        function(v) Settings.set("Aim", "FOVAlpha", v) end, false)

    makeColorRow(page, "FOV Color", n(), Settings.get("Aim", "FOVColor"),
        function(c) Settings.set("Aim", "FOVColor", c) end)

    makeSlider(page, "Smoothness", n(), 0.05, 1, Settings.get("Aim", "Smoothness"),
        function(v) Settings.set("Aim", "Smoothness", v) end, false)

    makeSlider(page, "Max Distance", n(), 50, 2000, Settings.get("Aim", "MaxDistance"),
        function(v) Settings.set("Aim", "MaxDistance", v) end, true)

    makeCycleRow(page, "Target Part", n(), { "Head", "Torso" },
        Settings.get("Aim", "TargetPart"),
        function(v) Settings.set("Aim", "TargetPart", v) end)

    makeToggle(page, "Visibility Check", n(), Settings.get("Aim", "VisibilityCheck"),
        function(v) Settings.set("Aim", "VisibilityCheck", v) end)

    makeToggle(page, "Team Check", n(), Settings.get("Aim", "TeamCheck"),
        function(v) Settings.set("Aim", "TeamCheck", v) end)

    makeToggle(page, "Triggerbot", n(), Settings.get("Trigger", "Enabled"),
        function(v) Settings.set("Trigger", "Enabled", v) end)

    makeSlider(page, "Trigger Delay", n(), 0.01, 1, Settings.get("Trigger", "Delay"),
        function(v) Settings.set("Trigger", "Delay", v) end, false)

    makeSlider(page, "Trigger Distance", n(), 50, 2000, Settings.get("Trigger", "MaxDistance"),
        function(v) Settings.set("Trigger", "MaxDistance", v) end, true)
end

local function populateVisuals(page)
    local o = 0
    local function n() o = o + 1 return o end

    makeToggle(page, "Box ESP", n(), Settings.get("ESP", "Box"),
        function(v) Settings.set("ESP", "Box", v) end)

    makeToggle(page, "Skeleton ESP", n(), Settings.get("ESP", "Skeleton"),
        function(v) Settings.set("ESP", "Skeleton", v) end)

    makeToggle(page, "Wall ESP", n(), Settings.get("ESP", "Wall"),
        function(v) Settings.set("ESP", "Wall", v) end)

    makeToggle(page, "Distance", n(), Settings.get("ESP", "Distance"),
        function(v) Settings.set("ESP", "Distance", v) end)

    makeToggle(page, "Name", n(), Settings.get("ESP", "Name"),
        function(v) Settings.set("ESP", "Name", v) end)

    makeToggle(page, "Health", n(), Settings.get("ESP", "Health"),
        function(v) Settings.set("ESP", "Health", v) end)

    makeToggle(page, "Team Check", n(), Settings.get("ESP", "TeamCheck"),
        function(v) Settings.set("ESP", "TeamCheck", v) end)

    makeSlider(page, "Max Distance", n(), 50, 2000, Settings.get("ESP", "MaxDistance"),
        function(v) Settings.set("ESP", "MaxDistance", v) end, true)

    makeColorRow(page, "Box Color (Visible)", n(), Settings.get("ESP", "BoxColorVisible"),
        function(c) Settings.set("ESP", "BoxColorVisible", c) end)

    makeColorRow(page, "Box Color (Wall)", n(), Settings.get("ESP", "BoxColorWall"),
        function(c) Settings.set("ESP", "BoxColorWall", c) end)

    makeColorRow(page, "Skeleton Color", n(), Settings.get("ESP", "SkeletonColor"),
        function(c) Settings.set("ESP", "SkeletonColor", c) end)
end

local function populateTarget(page)
    local o = 0
    local function n() o = o + 1 return o end

    makeCycleRow(page, "Priority Mode", n(), { "FOV", "Distance" },
        Settings.get("Target", "Priority"),
        function(v) Settings.set("Target", "Priority", v) end)

    makeCycleRow(page, "Target Part", n(), { "Head", "Torso" },
        Settings.get("Aim", "TargetPart"),
        function(v) Settings.set("Aim", "TargetPart", v) end)

    local info = Utils.new("TextLabel", {
        Text = "O sistema de alvo roda automaticamente enquanto Aimbot estiver ON.\n\n• FOV — escolhe o alvo mais próximo do centro da mira\n• Distance — escolhe o alvo mais próximo do jogador\n• Alvos inválidos e aliados são ignorados automaticamente",
        Font = Config.Theme.Font, TextSize = 12,
        TextColor3 = Config.Theme.TextMuted, BackgroundTransparency = 1,
        Size = UDim2.new(1, -20, 0, 100),
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = n(),
    })
    info.Parent = page
end

local function populateSettings(page)
    local o = 0
    local function n() o = o + 1 return o end

    makeSlider(page, "UI Scale", n(), 0.7, 1.4, Settings.get("UI", "Scale"),
        function(v)
            Settings.set("UI", "Scale", v)
            if UI.main then
                local base = Vector2.new(640, 440) * v
                UI.main.Size = UDim2.new(0, base.X, 0, base.Y)
            end
        end, false)

    makeColorRow(page, "Menu Accent", n(), Settings.get("UI", "MenuColor"),
        function(c) Settings.set("UI", "MenuColor", c) end)

    makeSlider(page, "Sensitivity", n(), 0.1, 3, Settings.get("Aim", "Sensitivity"),
        function(v) Settings.set("Aim", "Sensitivity", v) end, false)

    makeToggle(page, "Animations", n(), Settings.get("UI", "Animations"),
        function(v) Settings.set("UI", "Animations", v) end)

    local resetBtn = Utils.new("TextButton", {
        Text = "Reset All Settings",
        Font = Config.Theme.FontBold, TextSize = 13,
        TextColor3 = Config.Theme.Danger,
        BackgroundColor3 = Config.Theme.Panel,
        BorderSizePixel = 0,
        Size = UDim2.new(1, -20, 0, 34),
        LayoutOrder = n(),
        AutoButtonColor = false,
    })
    resetBtn.Parent = page
    Utils.corner(UDim.new(0, 8)).Parent = resetBtn
    resetBtn.MouseButton1Click:Connect(function()
        Settings.load()
    end)
end

local function populateInformation(page)
    local info = Utils.new("TextLabel", {
        Text = string.format(
            "%s v%s\n\n" ..
            "Combat: Aimbot, FOV visual, Triggerbot, Smoothness, Team Check\n" ..
            "Visuals: Box ESP, Skeleton ESP (R6/R15), Wall ESP, Distance, Name, Health\n" ..
            "Target: Prioridade por FOV ou Distância, seleção de parte do corpo\n" ..
            "Settings: Escala, cor do menu, sensibilidade, animações, reset\n\n" ..
            "Atalhos: [ESC fecha] · [— minimiza] · [✕ fecha]\n\n" ..
            "Requisitos do Triggerbot: criar um RemoteEvent chamado '%s' em ReplicatedStorage que o servidor escute para aplicar dano. Sem ele, o Triggerbot usa Tool:Activate() como fallback.\n\n" ..
            "Limitações: Aimbot só move a câmera se CameraType == Custom; o Roblox não permite disparo forçado de armas de terceiros sem RemoteEvent exposto.",
            Config.Name, Config.Version, Config.CombatRemoteName
        ),
        Font = Config.Theme.Font, TextSize = 12,
        TextColor3 = Config.Theme.TextMuted, BackgroundTransparency = 1,
        Size = UDim2.new(1, -20, 0, 280),
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        LayoutOrder = 1,
    })
    info.Parent = page
end

-- Preencher páginas
populateCombat(UI.tabs["Combat"])
populateVisuals(UI.tabs["Visuals"])
populateTarget(UI.tabs["Target"])
populateSettings(UI.tabs["Settings"])
populateInformation(UI.tabs["Information"])

-- ============================================================================
-- 9) BOOTSTRAP + CLEANUP
-- ============================================================================
local Cleanup = {}

function Cleanup.run()
    pcall(function() AimController.destroy() end)
    pcall(function() FOVController.destroy() end)
    pcall(function() ESP.destroy() end)
    pcall(function() Trigger.destroy() end)
    pcall(function() UI.destroy() end)
    pcall(function() Target.reset() end)
end

-- ESC fecha o menu
addConn(UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Delete then
        UI.destroy()
    end
end))

-- Inicialização
local function init()
    FOVController.init()
    ESP.init()
    AimController.init()
    Trigger.init()
    UI.build()
end

init()

-- Cleanup final (script encerrando)
game:BindToClose(function()
    Cleanup.run()
end)

LP.AncestryChanged:Connect(function(_, parent)
    if not parent then Cleanup.run() end
end)

print("[NEON COMBAT HUB] carregado — v" .. Config.Version)
