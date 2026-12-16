--[[
    NEON HUB
    Engine: Roblox Studio
    Language: Luau
    Type: LocalScript
    Location: StarterPlayer > StarterPlayerScripts

    Menu dark/neon com controles locais.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local settings = {
    FOV = 70,
    Brightness = Lighting.Brightness,
    WalkSpeed = 16,
    JumpPower = 50,
    Crosshair = false,
    FPSCounter = false,
    Coordinates = false,
    FullBright = false,
    Sprint = false,
    CameraShake = false,
    ShowClock = false,
    LowGraphics = false,
    MenuOpen = true
}

local gui = Instance.new("ScreenGui")
gui.Name = "NeonHub"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(620, 420)
main.Position = UDim2.new(0.5, -310, 0.5, -210)
main.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
main.BorderSizePixel = 0
main.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = main

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(155, 70, 255)
stroke.Thickness = 2
stroke.Parent = main

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, 0, 0, 48)
header.BackgroundColor3 = Color3.fromRGB(25, 20, 38)
header.Text = "NEON HUB  |  UNIVERSAL UTILITY"
header.TextColor3 = Color3.fromRGB(200, 150, 255)
header.Font = Enum.Font.GothamBold
header.TextSize = 17
header.Parent = main

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0, 12)
headerCorner.Parent = header

local tabs = {
    "Combat", "Visuals", "Movement", "Camera",
    "Performance", "Appearance", "Configs", "Settings"
}

local selectedTab = "Combat"
local tabButtons = {}
local content = Instance.new("ScrollingFrame")
content.Position = UDim2.fromOffset(155, 62)
content.Size = UDim2.new(1, -170, 1, -75)
content.BackgroundColor3 = Color3.fromRGB(20, 20, 29)
content.BorderSizePixel = 0
content.ScrollBarThickness = 4
content.ScrollBarImageColor3 = Color3.fromRGB(155, 70, 255)
content.CanvasSize = UDim2.new(0, 0, 0, 0)
content.Parent = main

local contentLayout = Instance.new("UIListLayout")
contentLayout.Padding = UDim.new(0, 7)
contentLayout.Parent = content

local contentPadding = Instance.new("UIPadding")
contentPadding.PaddingTop = UDim.new(0, 10)
contentPadding.PaddingLeft = UDim.new(0, 10)
contentPadding.PaddingRight = UDim.new(0, 10)
contentPadding.Parent = content

contentLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    content.CanvasSize = UDim2.new(0, 0, 0, contentLayout.AbsoluteContentSize.Y + 20)
end)

local sidebar = Instance.new("Frame")
sidebar.Position = UDim2.fromOffset(10, 62)
sidebar.Size = UDim2.new(0, 135, 1, -75)
sidebar.BackgroundTransparency = 1
sidebar.Parent = main

local sideLayout = Instance.new("UIListLayout")
sideLayout.Padding = UDim.new(0, 7)
sideLayout.Parent = sidebar

local function makeButton(parent, text, callback)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, 0, 0, 35)
    button.BackgroundColor3 = Color3.fromRGB(35, 28, 48)
    button.Text = text
    button.TextColor3 = Color3.fromRGB(230, 220, 245)
    button.Font = Enum.Font.Gotham
    button.TextSize = 12
    button.BorderSizePixel = 0
    button.Parent = parent

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 7)
    c.Parent = button

    button.MouseButton1Click:Connect(callback)
    return button
end

local function clearContent()
    for _, item in ipairs(content:GetChildren()) do
        if item:IsA("GuiObject") and item ~= contentLayout and item ~= contentPadding then
            item:Destroy()
        end
    end
end

local function addToggle(name, defaultValue, callback)
    local enabled = defaultValue or false

    local button = makeButton(content, name .. ": " .. (enabled and "ON" or "OFF"), function()
        enabled = not enabled
        button.Text = name .. ": " .. (enabled and "ON" or "OFF")
        button.BackgroundColor3 = enabled
            and Color3.fromRGB(85, 40, 130)
            or Color3.fromRGB(35, 28, 48)

        if callback then
            callback(enabled)
        end
    end)

    button.BackgroundColor3 = enabled
        and Color3.fromRGB(85, 40, 130)
        or Color3.fromRGB(35, 28, 48)
end

local function addAction(name, callback)
    makeButton(content, name, callback)
end

local function addSlider(name, minValue, maxValue, defaultValue, callback)
    local container = Instance.new("Frame")
    container.Size = UDim2.new(1, 0, 0, 62)
    container.BackgroundColor3 = Color3.fromRGB(35, 28, 48)
    container.Parent = content

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 7)
    c.Parent = container

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -15, 0, 25)
    label.Position = UDim2.fromOffset(10, 3)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.Text = name .. ": " .. defaultValue
    label.Parent = container

    local slider = Instance.new("TextButton")
    slider.Position = UDim2.fromOffset(10, 34)
    slider.Size = UDim2.new(1, -20, 0, 17)
    slider.BackgroundColor3 = Color3.fromRGB(80, 60, 100)
    slider.Text = ""
    slider.Parent = container

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((defaultValue - minValue) / (maxValue - minValue), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(170, 90, 255)
    fill.Parent = slider

    local dragging = false

    local function update(x)
        local percent = math.clamp(
            (x - slider.AbsolutePosition.X) / slider.AbsoluteSize.X,
            0, 1
        )
        local value = math.floor(minValue + (maxValue - minValue) * percent)
        fill.Size = UDim2.new(percent, 0, 1, 0)
        label.Text = name .. ": " .. value
        callback(value)
    end

    slider.MouseButton1Down:Connect(function()
        dragging = true
        update(UIS:GetMouseLocation().X)
    end)

    UIS.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            update(input.Position.X)
        end
    end)

    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
end

local crosshairGui = Instance.new("TextLabel")
crosshairGui.Size = UDim2.fromOffset(40, 40)
crosshairGui.Position = UDim2.new(0.5, -20, 0.5, -20)
crosshairGui.BackgroundTransparency = 1
crosshairGui.Text = "+"
crosshairGui.TextColor3 = Color3.fromRGB(190, 100, 255)
crosshairGui.TextSize = 28
crosshairGui.Visible = false
crosshairGui.Parent = gui

local fpsLabel = Instance.new("TextLabel")
fpsLabel.Size = UDim2.fromOffset(150, 25)
fpsLabel.Position = UDim2.fromOffset(10, 10)
fpsLabel.BackgroundTransparency = 1
fpsLabel.TextColor3 = Color3.new(1, 1, 1)
fpsLabel.TextXAlignment = Enum.TextXAlignment.Left
fpsLabel.Font = Enum.Font.GothamBold
fpsLabel.TextSize = 13
fpsLabel.Visible = false
fpsLabel.Parent = gui

local coordinateLabel = Instance.new("TextLabel")
coordinateLabel.Size = UDim2.fromOffset(220, 25)
coordinateLabel.Position = UDim2.new(0, 10, 0, 38)
coordinateLabel.BackgroundTransparency = 1
coordinateLabel.TextColor3 = Color3.new(1, 1, 1)
coordinateLabel.TextXAlignment = Enum.TextXAlignment.Left
coordinateLabel.Font = Enum.Font.Gotham
coordinateLabel.TextSize = 12
coordinateLabel.Visible = false
coordinateLabel.Parent = gui

local clockLabel = Instance.new("TextLabel")
clockLabel.Size = UDim2.fromOffset(150, 25)
clockLabel.Position = UDim2.new(1, -160, 0, 10)
clockLabel.BackgroundTransparency = 1
clockLabel.TextColor3 = Color3.new(1, 1, 1)
clockLabel.Font = Enum.Font.Gotham
clockLabel.TextSize = 13
clockLabel.Visible = false
clockLabel.Parent = gui

local function applyMovement()
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.WalkSpeed = settings.Sprint and 26 or settings.WalkSpeed
        humanoid.JumpPower = settings.JumpPower
    end
end

player.CharacterAdded:Connect(function()
    task.wait(1)
    applyMovement()
end)

local pages = {}

pages.Combat = function()
    addToggle("Crosshair", false, function(v)
        crosshairGui.Visible = v
    end)

    addSlider("Camera FOV", 50, 110, settings.FOV, function(v)
        settings.FOV = v
        camera.FieldOfView = v
    end)

    addSlider("Mouse Sensitivity", 1, 100, 50, function(v)
        UIS.MouseDeltaSensitivity = v / 50
    end)

    addToggle("Practice Hitmarker Display", false, function(v)
        settings.HitmarkerDisplay = v
    end)

    addToggle("Aim FOV Ring (visual only)", false, function(v)
        settings.AimRing = v
    end)

    addToggle("Target Dummy Practice Mode", false, function(v)
        settings.DummyPractice = v
    end)

    addToggle("Training Notifications", true, function(v)
        settings.TrainingNotifications = v
    end)
end

pages.Visuals = function()
    addToggle("Show Coordinates", false, function(v)
        coordinateLabel.Visible = v
        settings.Coordinates = v
    end)

    addToggle("Show FPS", false, function(v)
        fpsLabel.Visible = v
        settings.FPSCounter = v
    end)

    addToggle("Show Clock", false, function(v)
        clockLabel.Visible = v
        settings.ShowClock = v
    end)

    addToggle("Crosshair Color Mode", false, function(v)
        crosshairGui.TextColor3 = v
            and Color3.fromRGB(255, 80, 180)
            or Color3.fromRGB(190, 100, 255)
    end)

    addToggle("Show Own Character Name", false, function(v)
        settings.ShowOwnName = v
    end)

    addToggle("Show Own Health", false, function(v)
        settings.ShowOwnHealth = v
    end)
end

pages.Movement = function()
    addSlider("Walk Speed", 8, 32, 16, function(v)
        settings.WalkSpeed = v
        applyMovement()
    end)

    addSlider("Jump Power", 20, 100, 50, function(v)
        settings.JumpPower = v
        applyMovement()
    end)

    addToggle("Sprint", false, function(v)
        settings.Sprint = v
        applyMovement()
    end)

    addToggle("Movement Notifications", true, function(v)
        settings.MovementNotifications = v
    end)

    addAction("Reset Movement", function()
        settings.WalkSpeed = 16
        settings.JumpPower = 50
        settings.Sprint = false
        applyMovement()
    end)

    addToggle("Auto Rotate Character", true, function(v)
        local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.AutoRotate = v end
    end)
end

pages.Camera = function()
    addSlider("Camera FOV", 50, 110, settings.FOV, function(v)
        settings.FOV = v
        camera.FieldOfView = v
    end)

    addToggle("First Person", false, function(v)
        player.CameraMode = v
            and Enum.CameraMode.LockFirstPerson
            or Enum.CameraMode.Classic
    end)

    addToggle("Camera Shake Reduction", false, function(v)
        settings.CameraShake = v
    end)

    addToggle("Default Camera Zoom", true, function(v)
        player.CameraMinZoomDistance = v and 0.5 or 5
        player.CameraMaxZoomDistance = v and 128 or 20
    end)

    addAction("Reset Camera", function()
        camera.FieldOfView = 70
        player.CameraMode = Enum.CameraMode.Classic
        player.CameraMinZoomDistance = 0.5
        player.CameraMaxZoomDistance = 128
    end)

    addToggle("Camera Focus Lock", false, function(v)
        settings.CameraFocusLock = v
    end)
end

pages.Performance = function()
    addToggle("Full Bright", false, function(v)
        settings.FullBright = v
        Lighting.Brightness = v and 3 or settings.Brightness
        Lighting.GlobalShadows = not v
    end)

    addToggle("Low Graphics Mode", false, function(v)
        settings.LowGraphics = v
        Lighting.GlobalShadows = not v
    end)

    addToggle("Hide Menu During Gameplay", false, function(v)
        settings.HideMenu = v
    end)

    addAction("Restore Lighting", function()
        Lighting.Brightness = settings.Brightness
        Lighting.GlobalShadows = true
        settings.FullBright = false
    end)

    addAction("Reset FOV", function()
        settings.FOV = 70
        camera.FieldOfView = 70
    end)

    addToggle("Performance HUD", false, function(v)
        fpsLabel.Visible = v
    end)
end

pages.Appearance = function()
    addToggle("Purple Theme", true, function(v)
        stroke.Color = v
            and Color3.fromRGB(155, 70, 255)
            or Color3.fromRGB(50, 180, 255)
    end)

    addToggle("Compact Menu", false, function(v)
        main.Size = v
            and UDim2.fromOffset(520, 350)
            or UDim2.fromOffset(620, 420)
    end)

    addToggle("Transparent Menu", false, function(v)
        main.BackgroundTransparency = v and 0.2 or 0
    end)

    addToggle("Rounded Interface", true, function(v)
        corner.CornerRadius = UDim.new(0, v and 12 or 0)
    end)

    addToggle("Neon Border", true, function(v)
        stroke.Enabled = v
    end)

    addAction("Restore Appearance", function()
        main.Size = UDim2.fromOffset(620, 420)
        main.BackgroundTransparency = 0
        stroke.Color = Color3.fromRGB(155, 70, 255)
        stroke.Enabled = true
        corner.CornerRadius = UDim.new(0, 12)
    end)
end

pages.Configs = function()
    addAction("Save Session Config", function()
        settings.SavedFOV = settings.FOV
        settings.SavedSpeed = settings.WalkSpeed
        settings.SavedJump = settings.JumpPower
    end)

    addAction("Load Session Config", function()
        if settings.SavedFOV then
            settings.FOV = settings.SavedFOV
            camera.FieldOfView = settings.SavedFOV
            settings.WalkSpeed = settings.SavedSpeed
            settings.JumpPower = settings.SavedJump
            applyMovement()
        end
    end)

    addAction("Reset All Settings", function()
        settings.FOV = 70
        settings.WalkSpeed = 16
        settings.JumpPower = 50
        settings.Sprint = false
        settings.FullBright = false
        camera.FieldOfView = 70
        Lighting.Brightness = settings.Brightness
        applyMovement()
    end)

    addToggle("Auto Load Session Config", false, function(v)
        settings.AutoLoad = v
    end)

    addAction("Print Config to Output", function()
        print("NEON HUB CONFIG:")
        for key, value in pairs(settings) do
            print(key, value)
        end
    end)

    addAction("Restore Defaults", function()
        settings.FOV = 70
        settings.WalkSpeed = 16
        settings.JumpPower = 50
        camera.FieldOfView = 70
        applyMovement()
    end)
end

pages.Settings = function()
    addToggle("Menu Sounds", false, function(v)
        settings.MenuSounds = v
    end)

    addToggle("Show Notifications", true, function(v)
        settings.Notifications = v
    end)

    addToggle("Draggable Menu", true, function(v)
        settings.Draggable = v
    end)

    addToggle("Remember Selected Tab", true, function(v)
        settings.RememberTab = v
    end)

    addAction("Close Menu", function()
        main.Visible = false
    end)

    addAction("Reopen Menu", function()
        main.Visible = true
    end)

    addAction("Unload NEON HUB", function()
        gui:Destroy()
    end)
end

local function showTab(tabName)
    selectedTab = tabName
    clearContent()

    for name, button in pairs(tabButtons) do
        button.BackgroundColor3 = name == tabName
            and Color3.fromRGB(100, 45, 155)
            or Color3.fromRGB(35, 28, 48)
    end

    if pages[tabName] then
        pages[tabName]()
    end
end

for _, tabName in ipairs(tabs) do
    local button = makeButton(sidebar, tabName, function()
        showTab(tabName)
    end)
    tabButtons[tabName] = button
end

-- Arrastar janela
local dragging = false
local dragStart
local startPosition

header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

-- Atualização dos indicadores
local frames = 0
local elapsed = 0

RunService.RenderStepped:Connect(function(dt)
    frames += 1
    elapsed += dt

    if elapsed >= 1 then
        fpsLabel.Text = "FPS: " .. frames
        frames = 0
        elapsed = 0
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if root then
        coordinateLabel.Text = string.format(
            "X: %.0f  Y: %.0f  Z: %.0f",
            root.Position.X,
            root.Position.Y,
            root.Position.Z
        )
    end

    if settings.ShowClock then
        clockLabel.Text = os.date("%H:%M:%S")
    end
end)

-- Tecla RightShift abre/fecha o menu
UIS.InputBegan:Connect(function(input, processed)
    if processed then return end

    if input.KeyCode == Enum.KeyCode.RightShift then
        main.Visible = not main.Visible
    end
end)

showTab("Combat")

print("NEON HUB carregado. RightShift abre/fecha o menu.")
