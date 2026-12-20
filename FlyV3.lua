--[[
    Minimal Fly V3 | Mobile Executor
    Camera-directed flight: look up to fly up, look down to fly down.
    UI: only Fly, speed -/+, and close buttons.
]]

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
if not player then return end

if getgenv and getgenv().MinimalFlyCleanup then
    pcall(getgenv().MinimalFlyCleanup)
end

local speed = 70
local MIN_SPEED, MAX_SPEED, STEP = 20, 180, 10
local flying = false
local character, humanoid, root
local velocity, gyro
local connection
local gui

local function getCharacter()
    character = player.Character
    humanoid = character and character:FindFirstChildOfClass("Humanoid")
    root = character and character:FindFirstChild("HumanoidRootPart")
    return humanoid ~= nil and root ~= nil and humanoid.Health > 0
end

local function stopFly()
    flying = false
    if velocity then pcall(function() velocity:Destroy() end) end
    if gyro then pcall(function() gyro:Destroy() end) end
    velocity, gyro = nil, nil

    if humanoid and humanoid.Parent then
        pcall(function()
            humanoid.PlatformStand = false
            humanoid.AutoRotate = true
            humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        end)
    end
end

local function startFly()
    if not getCharacter() then return end
    stopFly()

    velocity = Instance.new("BodyVelocity")
    velocity.Name = "MinimalFlyVelocity"
    velocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    velocity.P = 14000
    velocity.Velocity = Vector3.zero
    velocity.Parent = root

    gyro = Instance.new("BodyGyro")
    gyro.Name = "MinimalFlyGyro"
    gyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    gyro.P = 16000
    gyro.D = 800
    gyro.CFrame = workspace.CurrentCamera and workspace.CurrentCamera.CFrame or root.CFrame
    gyro.Parent = root

    humanoid.AutoRotate = false
    -- Keep the Humanoid in a controllable state so the mobile joystick
    -- continues updating Humanoid.MoveDirection.
    humanoid.PlatformStand = false
    flying = true
end

local function cleanup()
    stopFly()
    if connection then connection:Disconnect(); connection = nil end
    if gui then pcall(function() gui:Destroy() end); gui = nil end
end

if getgenv then getgenv().MinimalFlyCleanup = cleanup end

local parent
pcall(function() parent = gethui() end)
if not parent then parent = CoreGui end

gui = Instance.new("ScreenGui")
gui.Name = "MinimalFlyGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = parent

local panel = Instance.new("Frame")
panel.Name = "Controls"
panel.Size = UDim2.fromOffset(166, 42)
panel.Position = UDim2.new(0.5, -83, 0.72, 0)
panel.BackgroundColor3 = Color3.fromRGB(47, 43, 52)
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 13)
corner.Parent = panel

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(112, 103, 116)
stroke.Transparency = 0.55
stroke.Thickness = 1
stroke.Parent = panel

local function makeButton(text, size, position, color)
    local button = Instance.new("TextButton")
    button.Size = size
    button.Position = position
    button.BackgroundColor3 = color
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(239, 231, 235)
    button.TextSize = 14
    button.Font = Enum.Font.GothamSemibold
    button.AutoButtonColor = true
    button.Parent = panel

    local round = Instance.new("UICorner")
    round.CornerRadius = UDim.new(0, 9)
    round.Parent = button
    return button
end

-- Muted plum, dusty mauve and warm taupe; no vivid primary colors.
local flyButton = makeButton("FLY", UDim2.fromOffset(66, 30), UDim2.fromOffset(6, 6), Color3.fromRGB(119, 98, 119))
local minusButton = makeButton("−", UDim2.fromOffset(27, 30), UDim2.fromOffset(76, 6), Color3.fromRGB(82, 74, 83))
local plusButton = makeButton("+", UDim2.fromOffset(27, 30), UDim2.fromOffset(107, 6), Color3.fromRGB(82, 74, 83))
local closeButton = makeButton("×", UDim2.fromOffset(20, 30), UDim2.fromOffset(140, 6), Color3.fromRGB(92, 78, 86))

local function refresh()
    flyButton.Text = flying and ("ON " .. speed) or ("FLY " .. speed)
    flyButton.BackgroundColor3 = flying and Color3.fromRGB(145, 119, 139) or Color3.fromRGB(119, 98, 119)
end

flyButton.Activated:Connect(function()
    if flying then stopFly() else startFly() end
    refresh()
end)

minusButton.Activated:Connect(function()
    speed = math.max(MIN_SPEED, speed - STEP)
    refresh()
end)

plusButton.Activated:Connect(function()
    speed = math.min(MAX_SPEED, speed + STEP)
    refresh()
end)

closeButton.Activated:Connect(cleanup)

connection = RunService.Heartbeat:Connect(function()
    if not flying then return end

    if not root or not root.Parent or not humanoid or humanoid.Health <= 0 then
        stopFly()
        refresh()
        return
    end

    local camera = workspace.CurrentCamera
    if not camera or not velocity or not gyro then return end

    -- The mobile joystick is the ONLY movement input.
    -- MoveDirection is a world-space vector supplied by Roblox controls.
    local move = humanoid.MoveDirection
    local horizontal = Vector3.new(move.X, 0, move.Z)

    if horizontal.Magnitude < 0.05 then
        -- No joystick input: hover in place; camera movement never moves the player.
        velocity.Velocity = Vector3.zero
    else
        local look = camera.CFrame.LookVector
        local right = camera.CFrame.RightVector

        local forwardFlat = Vector3.new(look.X, 0, look.Z)
        local rightFlat = Vector3.new(right.X, 0, right.Z)

        if forwardFlat.Magnitude < 0.001 then
            forwardFlat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
        end
        if rightFlat.Magnitude < 0.001 then
            rightFlat = Vector3.new(root.CFrame.RightVector.X, 0, root.CFrame.RightVector.Z)
        end

        forwardFlat = forwardFlat.Unit
        rightFlat = rightFlat.Unit

        -- Convert joystick direction into camera-relative forward/strafe input.
        local forwardInput = horizontal:Dot(forwardFlat)
        local strafeInput = horizontal:Dot(rightFlat)

        -- Forward/back follows the camera's full LookVector, including its pitch.
        -- Strafing stays level. Releasing the joystick always returns velocity to zero.
        local direction = (look * forwardInput) + (rightFlat * strafeInput)
        if direction.Magnitude > 1 then
            direction = direction.Unit
        end

        velocity.Velocity = direction * speed

        local faceDirection = Vector3.new(direction.X, 0, direction.Z)
        if faceDirection.Magnitude > 0.01 then
            gyro.CFrame = CFrame.lookAt(root.Position, root.Position + faceDirection.Unit, Vector3.yAxis)
        end
    end
end)

player.CharacterAdded:Connect(function()
    stopFly()
    task.wait(0.4)
    getCharacter()
    refresh()
end)

refresh()
