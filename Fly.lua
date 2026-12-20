--[[
    Minimal Mobile Fly
    Executor script for Roblox
    Controls: Fly toggle, Up/Down, speed +/-.
    Camera-relative movement; cleanup-safe on respawn/re-execution.
]]

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then return end

-- Clean up a previous copy.
if getgenv and getgenv().MinimalFlyCleanup then
    pcall(getgenv().MinimalFlyCleanup)
end

local SPEED_MIN, SPEED_MAX = 20, 180
local speed = 70
local flying = false
local vertical = 0
local connections = {}
local bodyVelocity, bodyGyro
local character, humanoid, root
local gui, panel

local function track(connection)
    table.insert(connections, connection)
    return connection
end

local function disconnectAll()
    for _, connection in ipairs(connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(connections)
end

local function getCharacter()
    character = LocalPlayer.Character
    humanoid = character and character:FindFirstChildOfClass("Humanoid")
    root = character and character:FindFirstChild("HumanoidRootPart")
    return humanoid ~= nil and root ~= nil
end

local function stopFly()
    flying = false
    vertical = 0
    if bodyVelocity then pcall(function() bodyVelocity:Destroy() end) end
    if bodyGyro then pcall(function() bodyGyro:Destroy() end) end
    bodyVelocity, bodyGyro = nil, nil
    if humanoid then
        pcall(function()
            humanoid.PlatformStand = false
            humanoid.AutoRotate = true
            humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        end)
    end
end

local function startFly()
    if not getCharacter() then return false end
    stopFly()

    bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.Name = "MinimalFlyVelocity"
    bodyVelocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    bodyVelocity.P = 12500
    bodyVelocity.Velocity = Vector3.zero
    bodyVelocity.Parent = root

    bodyGyro = Instance.new("BodyGyro")
    bodyGyro.Name = "MinimalFlyGyro"
    bodyGyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    bodyGyro.P = 18000
    bodyGyro.D = 900
    bodyGyro.CFrame = workspace.CurrentCamera.CFrame
    bodyGyro.Parent = root

    humanoid.AutoRotate = false
    humanoid.PlatformStand = true
    flying = true
    return true
end

local function cleanup()
    stopFly()
    disconnectAll()
    if gui then pcall(function() gui:Destroy() end) end
end

if getgenv then getgenv().MinimalFlyCleanup = cleanup end

local function make(className, props, parent)
    local object = Instance.new(className)
    for key, value in pairs(props) do object[key] = value end
    object.Parent = parent
    return object
end

local parent
pcall(function() parent = gethui() end)
if not parent then
    parent = CoreGui
end

gui = make("ScreenGui", {
    Name = "MinimalFlyGui",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, parent)

panel = make("Frame", {
    Name = "Panel",
    Size = UDim2.fromOffset(206, 164),
    Position = UDim2.new(0.5, -103, 0.58, -82),
    BackgroundColor3 = Color3.fromRGB(20, 22, 28),
    BorderSizePixel = 0,
    Active = true,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, panel)
make("UIStroke", {Color = Color3.fromRGB(58, 64, 78), Thickness = 1}, panel)

local title = make("TextLabel", {
    Size = UDim2.new(1, -42, 0, 34),
    Position = UDim2.fromOffset(12, 2),
    BackgroundTransparency = 1,
    Text = "  F L Y",
    TextColor3 = Color3.fromRGB(235, 239, 247),
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local close = make("TextButton", {
    Size = UDim2.fromOffset(28, 28),
    Position = UDim2.new(1, -34, 0, 5),
    BackgroundColor3 = Color3.fromRGB(43, 47, 57),
    Text = "×",
    TextColor3 = Color3.fromRGB(230, 230, 235),
    TextSize = 20,
    Font = Enum.Font.Gotham,
    AutoButtonColor = true,
}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, close)

local status = make("TextLabel", {
    Size = UDim2.new(1, -24, 0, 18),
    Position = UDim2.fromOffset(12, 35),
    BackgroundTransparency = 1,
    Text = "STATUS  •  OFF",
    TextColor3 = Color3.fromRGB(145, 151, 164),
    TextSize = 10,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local function button(text, x, y, w, h, color)
    local b = make("TextButton", {
        Size = UDim2.fromOffset(w, h),
        Position = UDim2.fromOffset(x, y),
        BackgroundColor3 = color or Color3.fromRGB(42, 47, 59),
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = Color3.fromRGB(240, 242, 247),
        TextSize = 12,
        Font = Enum.Font.GothamSemibold,
        AutoButtonColor = true,
    }, panel)
    make("UICorner", {CornerRadius = UDim.new(0, 8)}, b)
    return b
end

local toggle = button("START FLY", 12, 59, 182, 34, Color3.fromRGB(52, 112, 220))
local slower = button("−", 12, 103, 34, 30)
local faster = button("+", 160, 103, 34, 30)
local speedLabel = make("TextLabel", {
    Size = UDim2.fromOffset(104, 30),
    Position = UDim2.fromOffset(51, 103),
    BackgroundTransparency = 1,
    Text = "SPEED  " .. speed,
    TextColor3 = Color3.fromRGB(220, 225, 235),
    TextSize = 11,
    Font = Enum.Font.GothamMedium,
}, panel)
local up = button("▲", 12, 139, 84, 20)
local down = button("▼", 110, 139, 84, 20)

local function refresh()
    status.Text = flying and "STATUS  •  ON" or "STATUS  •  OFF"
    status.TextColor3 = flying and Color3.fromRGB(88, 210, 145) or Color3.fromRGB(145, 151, 164)
    toggle.Text = flying and "STOP FLY" or "START FLY"
    toggle.BackgroundColor3 = flying and Color3.fromRGB(180, 67, 75) or Color3.fromRGB(52, 112, 220)
    speedLabel.Text = "SPEED  " .. speed
end

track(toggle.Activated:Connect(function()
    if flying then
        stopFly()
    else
        startFly()
    end
    refresh()
end))

track(slower.Activated:Connect(function()
    speed = math.max(SPEED_MIN, speed - 10)
    refresh()
end))

track(faster.Activated:Connect(function()
    speed = math.min(SPEED_MAX, speed + 10)
    refresh()
end))

local function bindVertical(buttonObject, value)
    track(buttonObject.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            vertical = value
        end
    end))
    track(buttonObject.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            if vertical == value then vertical = 0 end
        end
    end))
end
bindVertical(up, 1)
bindVertical(down, -1)

-- Drag the panel using its header.
local dragging, dragInput, dragStart, startPosition
track(title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPosition = panel.Position
        dragInput = input
    end
end))
track(title.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement then
        dragInput = input
    end
end))
track(UserInputService.InputChanged:Connect(function(input)
    if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end))
track(UserInputService.InputEnded:Connect(function(input)
    if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end))

track(close.Activated:Connect(cleanup))

track(RunService.Heartbeat:Connect(function()
    if not flying then return end
    if not root or not root.Parent or not humanoid or humanoid.Health <= 0 then
        stopFly()
        refresh()
        return
    end

    local camera = workspace.CurrentCamera
    if not camera then return end

    local move = humanoid.MoveDirection
    local velocity = Vector3.zero
    if move.Magnitude > 0 then
        velocity = move.Unit * speed
    end
    velocity = velocity + Vector3.new(0, vertical * speed, 0)

    bodyVelocity.Velocity = velocity
    bodyGyro.CFrame = camera.CFrame
end))

track(LocalPlayer.CharacterAdded:Connect(function()
    stopFly()
    task.wait(0.35)
    getCharacter()
    refresh()
end))

refresh()
