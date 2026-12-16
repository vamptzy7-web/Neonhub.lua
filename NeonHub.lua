-- NEON HUB - LocalScript para Roblox Studio
-- Instale em StarterPlayer > StarterPlayerScripts.
-- RightShift abre/fecha no PC; o botao flutuante funciona no celular.
-- Movimento e local e pode ser sobrescrito pelo servidor do jogo.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local previous = playerGui:FindFirstChild("NEON_HUB")
if previous then previous:Destroy() end

local rgb, udim, offset, V2 = Color3.fromRGB, UDim2.new, UDim2.fromOffset, Vector2.new
local PURPLE, BLUE, GREEN = rgb(180,70,255), rgb(40,160,255), rgb(40,255,130)
local WHITE = Color3.new(1,1,1)
local defaults = {
    crosshair = true, centerDot = true, crosshairSize = 12, crosshairColor = PURPLE,
    hideCrosshairOnMenu = false, crosshairOpacity = 0, crosshairOutline = true,
    showFPS = true, showClock = true, showCoordinates = true,
    showHealth = true, showName = true, brightness = 2, fullBright = false, shadows = true,
    walkSpeed = 16, jumpPower = 50, sprint = false, autoRotate = true,
    cameraFOV = 70, zoom = 12, sensitivity = 1, firstPerson = false, shiftLock = false,
    lowGraphics = false, particles = true, trails = true,
    postEffects = true, removeAtmosphere = false,
    compact = false, transparency = 0, neonBorder = true, theme = "Roxo", menuScale = 1,
    notifications = true, draggable = true, keybind = true,
}
local settings = table.clone(defaults)
local savedConfig, activeSlider, dragStart, startPos
local menuOpen = true
local connections = {}
local originals = {}
local originalBrightness, originalShadows = Lighting.Brightness, Lighting.GlobalShadows
local function connect(signal, callback)
    table.insert(connections, signal:Connect(callback))
end
local function notify(message)
    if not settings.notifications then return end
    pcall(StarterGui.SetCore, StarterGui, "SendNotification",
        {Title = "NEON HUB", Text = message, Duration = 2})
end

local function getPart(className)
    local char = player.Character
    return char and char:FindFirstChildOfClass(className)
end
local function getRoot()
    local char = player.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end
local function applyMovement()
    local hum = getPart("Humanoid")
    if not hum then return end
    hum.UseJumpPower = true
    hum.WalkSpeed = settings.walkSpeed * (settings.sprint and 1.5 or 1)
    hum.JumpPower = settings.jumpPower
    hum.AutoRotate = settings.autoRotate
end
local function applyCamera()
    local camera = workspace.CurrentCamera
    if camera then camera.FieldOfView = settings.cameraFOV end
    player.CameraMinZoomDistance = 0.5
    player.CameraMaxZoomDistance = settings.firstPerson and 0.5 or settings.zoom
    UIS.MouseDeltaSensitivity = settings.sensitivity
    if not settings.shiftLock then UIS.MouseBehavior = Enum.MouseBehavior.Default end
end

local function applyLight()
    Lighting.Brightness = settings.fullBright and 3 or settings.brightness
end
-- guarda o valor original na primeira alteracao
local function override(obj, prop, active, value)
    originals[obj] = originals[obj] or {}
    if originals[obj][prop] == nil then originals[obj][prop] = obj[prop] end
    if active then
        obj[prop] = value
    else
        obj[prop] = originals[obj][prop]
    end
end
local function applyGraphics()
    local low = settings.lowGraphics
    Lighting.GlobalShadows = settings.shadows and not low
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") then
            override(obj, "CastShadow", low, false)
        elseif obj:IsA("ParticleEmitter") then
            override(obj, "Enabled", low or not settings.particles, false)
        elseif obj:IsA("Trail") or obj:IsA("Beam") then
            override(obj, "Enabled", low or not settings.trails, false)
        end
    end
    for _, obj in ipairs(Lighting:GetChildren()) do
        if obj:IsA("PostEffect") then
            override(obj, "Enabled", not settings.postEffects, false)
        elseif obj:IsA("Atmosphere") then
            override(obj, "Density", settings.removeAtmosphere, 0)
        end
    end
end
local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do object[key] = value end
    object.Parent = parent
    return object
end

local function corner(object, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 7)}, object)
    return object
end
local gui = make("ScreenGui", {
    Name = "NEON_HUB", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, playerGui)
local main = corner(make("Frame", {
    Size = udim(0.94,0,0.76,0), Position = udim(0.5,0,0.5,0), AnchorPoint = V2(0.5,0.5),
    BackgroundColor3 = rgb(15,13,23), BorderSizePixel = 0, Active = true
}, gui), 12)
make("UISizeConstraint", {MinSize = V2(300,300), MaxSize = V2(680,520)}, main)
local border = make("UIStroke", {Color = PURPLE, Thickness = 2}, main)
local header = corner(make("Frame", {
    Size = udim(1,0,0,43), BackgroundColor3 = rgb(28,20,40), BorderSizePixel = 0, Active = true
}, main), 12)
make("TextLabel", {
    Size = udim(1,-90,1,0), Position = offset(12,0), BackgroundTransparency = 1,
    Text = "NEON HUB  /  50 UTILIDADES", TextColor3 = rgb(220,180,255),
    Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left
}, header)
local closeButton = corner(make("TextButton", {
    Size = offset(35,30), Position = udim(1,-42,0,6), BackgroundColor3 = rgb(130,40,65),
    Text = "X", TextColor3 = WHITE, Font = Enum.Font.GothamBold, TextSize = 14
}, header))

local sidebar = corner(make("Frame", {
    Size = udim(0,112,1,-52), Position = offset(5,47),
    BackgroundColor3 = rgb(20,17,29), BorderSizePixel = 0
}, main), 8)
make("UIListLayout", {Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder}, sidebar)
local content = corner(make("ScrollingFrame", {
    Size = udim(1,-128,1,-58), Position = offset(123,50), BackgroundColor3 = rgb(19,16,27),
    BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = udim(0,0,0,0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y
}, main), 8)
make("UIPadding", {
    PaddingTop = UDim.new(0,8), PaddingLeft = UDim.new(0,8),
    PaddingRight = UDim.new(0,8), PaddingBottom = UDim.new(0,8)
}, content)
make("UIListLayout", {Padding = UDim.new(0,7), SortOrder = Enum.SortOrder.LayoutOrder}, content)
local reopen = corner(make("TextButton", {
    Size = offset(105,38), Position = udim(0,12,0.5,0), BackgroundColor3 = rgb(100,35,160),
    Text = "NEON HUB", TextColor3 = WHITE, Font = Enum.Font.GothamBold,
    TextSize = 13, Visible = false
}, gui), 10)
-- Mira visual (nao mira automaticamente em jogadores).
local crosshair = make("Frame", {
    Size = offset(1,1), Position = udim(0.5,0,0.5,0), AnchorPoint = V2(0.5,0.5),
    BackgroundTransparency = 1
}, gui)
local crossParts, strokes = {}, {}
for i = 1, 5 do
    crossParts[i] = make("Frame", {BorderSizePixel = 0}, crosshair)
    strokes[i] = make("UIStroke", {Color = Color3.new(0,0,0), Thickness = 1}, crossParts[i])
end

local function updateCrosshair()
    local n = settings.crosshairSize
    local specs = {
        {2, n, -1, -n-3}, {2, n, -1, 3}, {n, 2, -n-3, -1}, {n, 2, 3, -1}, {4, 4, -2, -2}
    }
    for i, p in ipairs(crossParts) do
        local s = specs[i]
        p.Size, p.Position = offset(s[1], s[2]), offset(s[3], s[4])
        p.BackgroundColor3 = settings.crosshairColor
        p.BackgroundTransparency = settings.crosshairOpacity
        p.Visible = i ~= 5 or settings.centerDot
        strokes[i].Enabled = settings.crosshairOutline
    end
    crosshair.Visible = settings.crosshair and not (settings.hideCrosshairOnMenu and menuOpen)
end
local hud = make("TextLabel", {
    Size = offset(220,100), Position = offset(12,12), BackgroundTransparency = 1,
    TextColor3 = WHITE, TextStrokeTransparency = 0.35, Font = Enum.Font.GothamBold,
    TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top
}, gui)
local function applyTheme(theme)
    local themes = {
        Roxo = {PURPLE, rgb(28,20,40)},
        Azul = {BLUE, rgb(15,30,55)},
        Verde = {GREEN, rgb(15,45,30)}
    }
    settings.theme = theme
    border.Color, header.BackgroundColor3 = themes[theme][1], themes[theme][2]
end

local function applyMenu()
    local base = settings.compact and V2(0.82, 0.62) or V2(0.94, 0.76)
    main.Size = udim(base.X * settings.menuScale, 0, base.Y * settings.menuScale, 0)
    main.BackgroundTransparency = settings.transparency
    border.Enabled = settings.neonBorder
    applyTheme(settings.theme)
end
local function applyAll()
    updateCrosshair(); applyMovement(); applyCamera()
    applyGraphics(); applyLight(); applyMenu()
end
local function addLabel(text)
    return make("TextLabel", {
        Size = udim(1,-4,0,25), BackgroundTransparency = 1, Text = text,
        TextColor3 = rgb(205,190,220), Font = Enum.Font.GothamBold, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left
    }, content)
end
local function addButton(text, callback)
    local b = corner(make("TextButton", {
        Size = udim(1,-4,0,34), BackgroundColor3 = rgb(42,31,58), Text = text,
        TextColor3 = rgb(240,230,255), Font = Enum.Font.Gotham, TextSize = 12
    }, content))
    b.Activated:Connect(callback)
    return b
end

local function addToggle(text, key, apply)
    local b
    local function label() return text .. ": " .. (settings[key] and "ON" or "OFF") end
    b = addButton(label(), function()
        settings[key] = not settings[key]
        b.Text = label()
        if apply then apply() end
    end)
end
local function addSlider(text, key, minValue, maxValue, apply, factor)
    factor = factor or 1
    local initial = math.floor(settings[key] * factor + 0.5)
    local valueLabel = addLabel(text .. ": " .. initial)
    local bar = corner(make("TextButton", {
        Size = udim(1,-4,0,24), BackgroundColor3 = rgb(48,38,62),
        Text = "", AutoButtonColor = false
    }, content), 6)
    local fill = corner(make("Frame", {
        Size = udim((initial - minValue) / (maxValue - minValue), 0, 1, 0),
        BackgroundColor3 = rgb(160,75,230), BorderSizePixel = 0
    }, bar), 6)
    local function setFromX(x)
        local pct = math.clamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
        local value = math.floor(minValue + (maxValue - minValue) * pct + 0.5)
        fill.Size = udim(pct, 0, 1, 0)
        valueLabel.Text = text .. ": " .. value
        settings[key] = value / factor
        if apply then apply() end
    end
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            activeSlider = setFromX
            content.ScrollingEnabled = false
            setFromX(input.Position.X)
        end
    end)
end
local tabs = {}
local function showTab(name)
    for _, child in ipairs(content:GetChildren()) do
        if child:IsA("GuiObject") then child:Destroy() end
    end
    tabs[name]()
end

function tabs.Combate()
    addLabel("MIRA VISUAL E PERSONALIZACAO")
    addToggle("Mira na tela", "crosshair", updateCrosshair)
    addToggle("Ponto central", "centerDot", updateCrosshair)
    addSlider("Tamanho da mira", "crosshairSize", 5, 30, updateCrosshair)
    addToggle("Ocultar mira com menu", "hideCrosshairOnMenu", updateCrosshair)
    addSlider("Transparencia da mira", "crosshairOpacity", 0, 90, updateCrosshair, 100)
    addToggle("Contorno da mira", "crosshairOutline", updateCrosshair)
    for _, c in ipairs({{"roxa", PURPLE}, {"azul", BLUE}, {"verde", GREEN}}) do
        addButton("Cor: " .. c[1], function() settings.crosshairColor = c[2]; updateCrosshair() end)
    end
end
function tabs.Visuais()
    addLabel("HUD E ILUMINACAO")
    addToggle("Mostrar FPS", "showFPS")
    addToggle("Mostrar relogio", "showClock")
    addToggle("Mostrar coordenadas", "showCoordinates")
    addToggle("Mostrar vida", "showHealth")
    addToggle("Mostrar nome", "showName")
    addSlider("Brilho", "brightness", 0, 10, applyLight)
    addToggle("Brilho total", "fullBright", applyLight)
    addToggle("Sombras", "shadows", applyGraphics)
end
function tabs.Movimento()
    addLabel("CONTROLES DO PERSONAGEM")
    addSlider("Velocidade", "walkSpeed", 8, 100, applyMovement)
    addSlider("Forca do pulo", "jumpPower", 10, 150, applyMovement)
    addToggle("Corrida (1,5x)", "sprint", applyMovement)
    addToggle("Rotacao automatica", "autoRotate", applyMovement)
    addButton("Restaurar movimento padrao", function()
        for _, k in ipairs({"walkSpeed","jumpPower","sprint","autoRotate"}) do settings[k] = defaults[k] end
        applyMovement(); showTab("Movimento")
    end)
    addButton("Aplicar movimento agora", applyMovement)
end
function tabs.Camera()
    addLabel("CAMERA DO JOGADOR")
    addSlider("Campo de visao", "cameraFOV", 40, 120, applyCamera)
    addSlider("Zoom maximo", "zoom", 5, 40, applyCamera)
    addSlider("Sensibilidade (%)", "sensitivity", 10, 200, applyCamera, 100)
    addToggle("Primeira pessoa", "firstPerson", applyCamera)
    addToggle("Travar mouse no centro", "shiftLock", applyCamera)
    addButton("Restaurar camera", function()
        for _, k in ipairs({"cameraFOV","zoom","sensitivity","firstPerson","shiftLock"}) do
            settings[k] = defaults[k]
        end
        applyCamera(); showTab("Camera")
    end)
end

function tabs.Desempenho()
    addLabel("OTIMIZACAO LOCAL")
    addToggle("Graficos reduzidos", "lowGraphics", applyGraphics)
    addToggle("Particulas", "particles", applyGraphics)
    addToggle("Trilhas e beams", "trails", applyGraphics)
    addToggle("Efeitos de pos-processamento", "postEffects", applyGraphics)
    addToggle("Ocultar atmosfera", "removeAtmosphere", applyGraphics)
    addButton("Reaplicar otimizacao", applyGraphics)
end
function tabs.Aparencia()
    addLabel("PERSONALIZACAO DO MENU")
    for _, theme in ipairs({"Roxo", "Azul", "Verde"}) do
        addButton("Tema " .. theme, function() applyTheme(theme) end)
    end
    addSlider("Transparencia do menu (%)", "transparency", 0, 80, applyMenu, 100)
    addToggle("Borda neon", "neonBorder", applyMenu)
    addToggle("Modo compacto", "compact", applyMenu)
    addSlider("Escala do menu (%)", "menuScale", 70, 110, applyMenu, 100)
end
function tabs.Configs()
    addLabel("CONFIGURACOES DA SESSAO")
    addButton("Salvar configuracao", function()
        savedConfig = table.clone(settings)
        notify("Configuracao salva nesta sessao.")
    end)
    addButton("Carregar configuracao", function()
        if not savedConfig then notify("Salve uma configuracao primeiro."); return end
        settings = table.clone(savedConfig)
        applyAll(); showTab("Configs")
        notify("Configuracao carregada.")
    end)
    addButton("Restaurar configuracao padrao", function()
        settings = table.clone(defaults)
        applyAll(); showTab("Configs")
        notify("Padrao restaurado.")
    end)
end
local function setMenu(open)
    menuOpen = open
    main.Visible, reopen.Visible = open, not open
    updateCrosshair()
end

local function destroyHub()
    for _, c in ipairs(connections) do c:Disconnect() end
    settings = table.clone(defaults)
    applyMovement(); applyCamera(); applyGraphics()
    Lighting.Brightness, Lighting.GlobalShadows = originalBrightness, originalShadows
    gui:Destroy()
end
function tabs.Ajustes()
    addLabel("AJUSTES GERAIS")
    addToggle("Notificacoes", "notifications")
    addToggle("Arrastar menu", "draggable")
    addToggle("Atalho RightShift", "keybind")
    addButton("Centralizar menu", function() main.Position = udim(0.5,0,0.5,0) end)
    addButton("Fechar menu", function() setMenu(false) end)
    addButton("Remover NEON HUB", destroyHub)
end
for _, tabName in ipairs({"Combate","Visuais","Movimento","Camera","Desempenho","Aparencia","Configs","Ajustes"}) do
    local b = corner(make("TextButton", {
        Size = udim(1,-8,0,34), BackgroundColor3 = rgb(35,28,48), Text = tabName,
        TextColor3 = rgb(220,205,240), Font = Enum.Font.Gotham, TextSize = 11
    }, sidebar), 6)
    b.Activated:Connect(function() showTab(tabName) end)
end
closeButton.Activated:Connect(function() setMenu(false) end)
reopen.Activated:Connect(function() setMenu(true) end)

header.InputBegan:Connect(function(input)
    if settings.draggable and (input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch) then
        dragStart, startPos = input.Position, main.Position
    end
end)
connect(UIS.InputBegan, function(input, processed)
    if not processed and settings.keybind and input.KeyCode == Enum.KeyCode.RightShift then
        setMenu(not menuOpen)
    end
end)
connect(UIS.InputChanged, function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseMovement
    and input.UserInputType ~= Enum.UserInputType.Touch then return end
    if activeSlider then
        activeSlider(input.Position.X)
    elseif dragStart then
        local d = input.Position - dragStart
        main.Position = udim(startPos.X.Scale, startPos.X.Offset + d.X,
            startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)
connect(UIS.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        activeSlider, dragStart = nil, nil
        content.ScrollingEnabled = true
    end
end)

connect(player.CharacterAdded, function(char)
    char:WaitForChild("Humanoid")
    task.wait(0.2)
    applyMovement(); applyCamera()
end)
local frames, elapsed = 0, 0
connect(RunService.RenderStepped, function(dt)
    if settings.shiftLock then
        UIS.MouseBehavior = menuOpen and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter
    end
    frames, elapsed = frames + 1, elapsed + dt
    if elapsed < 0.25 then return end
    local lines = {}
    local hum, root = getPart("Humanoid"), getRoot()
    if settings.showName then table.insert(lines, player.DisplayName) end
    if settings.showFPS then table.insert(lines, "FPS: " .. math.floor(frames / elapsed + 0.5)) end
    if settings.showClock then table.insert(lines, os.date("%H:%M:%S")) end
    if settings.showHealth and hum then
        table.insert(lines, "Vida: " .. math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth))
    end
    if settings.showCoordinates and root then
        local p = root.Position
        table.insert(lines, string.format("XYZ: %.0f, %.0f, %.0f", p.X, p.Y, p.Z))
    end
    hud.Text = table.concat(lines, "\n")
    frames, elapsed = 0, 0
end)

updateCrosshair()
applyMovement()
applyCamera()
applyMenu()
applyLight()
showTab("Combate")
notify("Carregado. RightShift abre/fecha.")
