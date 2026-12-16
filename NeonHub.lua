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
