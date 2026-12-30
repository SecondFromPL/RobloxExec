local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local localPlayer = assert(Players.LocalPlayer, "LocalPlayer jest niedostępny")
local shared = (type(getgenv) == "function" and getgenv()) or _G
local shell = assert(shared.RobloxExecUI or _G.RobloxExecUI, "Najpierw załaduj scripts/01_ui.luau")
local ui = shell:section("ja", "Ja", 10)
local connections = {}
local speedValue, jumpValue = nil, nil
local infiniteJump, noclip, aura, flying = false, false, false, false
local originals = {}
local collisions = {}
local flightBody, flightGyro, flightStep, auraAttachment
local flightSpeed = 60
local upHeld, downHeld = false, false
local controls
local oldPlatformStand, oldAutoRotate
local flightHumanoid
local flightMotors = {}
local flyButton
local moveHeld = {forward = false, back = false, left = false, right = false}

local function characterParts()
    local character = localPlayer.Character
    if not character then return end
    return character, character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart")
end

local function stopFlight()
    local wasFlying = flying
    flying = false
    if flightStep then flightStep:Disconnect(); flightStep = nil end
    if flightBody then flightBody:Destroy(); flightBody = nil end
    if flightGyro then flightGyro:Destroy(); flightGyro = nil end
    if controls then controls.Visible = false end
    if flightHumanoid and flightHumanoid.Parent and wasFlying then
        flightHumanoid.PlatformStand = oldPlatformStand
        flightHumanoid.AutoRotate = oldAutoRotate
    end
    flightHumanoid = nil
    for _, entry in ipairs(flightMotors) do
        if entry.motor.Parent then entry.motor.Transform = entry.original end
    end
    flightMotors = {}
    if flyButton then flyButton.Text = "Lot Superman: wył." end
    upHeld, downHeld = false, false
    for key in pairs(moveHeld) do moveHeld[key] = false end
end

local function startFlight()
    local character, humanoid, root = characterParts()
    if not (character and humanoid and root) then ui:status("Postać nie jest gotowa"); return end
    stopFlight()
    flying = true
    flightHumanoid = humanoid
    oldPlatformStand, oldAutoRotate = humanoid.PlatformStand, humanoid.AutoRotate
    for _, item in ipairs(character:GetDescendants()) do
        if item:IsA("Motor6D") then
            local basis = item.C0.Rotation
            table.insert(flightMotors, {
                motor = item, original = item.Transform, name = item.Name:lower(),
                basis = basis, inverseBasis = basis:Inverse()
            })
        end
    end
    humanoid.PlatformStand = true
    humanoid.AutoRotate = false
    flightBody = Instance.new("BodyVelocity")
    flightBody.Name = "BrookhavenFlightVelocity"
    flightBody.MaxForce = Vector3.new(1000000, 1000000, 1000000)
    flightBody.P = 18000
    flightBody.Parent = root
    flightGyro = Instance.new("BodyGyro")
    flightGyro.Name = "BrookhavenFlightDirection"
    flightGyro.MaxTorque = Vector3.new(1000000, 1000000, 1000000)
    flightGyro.P = 12000
    flightGyro.D = 500
    flightGyro.Parent = root
    if controls then controls.Visible = true end
    local heading = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
    if heading.Magnitude < 0.05 then heading = Vector3.new(0, 0, -1) else heading = heading.Unit end
    flightStep = RunService.PreSimulation:Connect(function()
        if not flying or localPlayer.Character ~= character or not root.Parent then stopFlight(); return end
        local camera = workspace.CurrentCamera
        if not camera then return end
        local lookFlat = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
        if lookFlat.Magnitude > 0.05 then heading = lookFlat.Unit end
        local move = humanoid.MoveDirection
        if move.Magnitude < 0.05 then
            local forward = heading
            local right = Vector3.new(-forward.Z, 0, forward.X)
            move = forward * ((moveHeld.forward and 1 or 0) - (moveHeld.back and 1 or 0))
                + right * ((moveHeld.right and 1 or 0) - (moveHeld.left and 1 or 0))
        end
        local vertical = (upHeld and 1 or 0) - (downHeld and 1 or 0)
        local direction = move + Vector3.new(0, vertical, 0)
        flightBody.Velocity = direction.Magnitude > 0 and direction.Unit * flightSpeed or Vector3.new()
        flightGyro.CFrame = CFrame.lookAt(root.Position, root.Position + heading) * CFrame.Angles(-math.pi / 2, 0, 0)
        local sway = math.sin(os.clock() * 3) * 0.025
        for _, entry in ipairs(flightMotors) do
            local motor, name = entry.motor, entry.name
            if motor.Parent then
                if name:find("right") and name:find("shoulder") then
                    motor.Transform = entry.inverseBasis * CFrame.Angles(0, 0, math.rad(170) + sway) * entry.basis
                elseif name:find("left") and name:find("shoulder") then
                    motor.Transform = entry.inverseBasis * CFrame.Angles(0, 0, math.rad(-155) - sway) * entry.basis
                elseif name == "neck" then
                    motor.Transform = entry.inverseBasis * CFrame.Angles(math.rad(70), 0, 0) * entry.basis
                else
                    motor.Transform = CFrame.new()
                end
            end
        end
    end)
    ui:status("Lot włączony. Ruch: joystick/WASD; góra/dół: przyciski lub E/Q")
end

local function setAura(enabled)
    aura = enabled
    if auraAttachment then auraAttachment:Destroy(); auraAttachment = nil end
    if not enabled then return end
    local _, _, root = characterParts()
    if not root then return end
    local attachment = Instance.new("Attachment")
    attachment.Name = "BrookhavenLocalAura"
    attachment.Parent = root
    local emitter = Instance.new("ParticleEmitter")
    emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    emitter.Color = ColorSequence.new(Color3.fromRGB(90, 225, 235), Color3.fromRGB(220, 255, 255))
    emitter.Size = NumberSequence.new(0.65, 0)
    emitter.Transparency = NumberSequence.new(0.1, 1)
    emitter.Lifetime = NumberRange.new(0.6, 1.2)
    emitter.Speed = NumberRange.new(2, 4)
    emitter.SpreadAngle = Vector2.new(180, 180)
    emitter.Rate = 28
    emitter.LightEmission = 0.7
    emitter.Parent = attachment
    auraAttachment = attachment
end

local function applyCharacter()
    stopFlight()
    collisions = {}
    local character, humanoid = characterParts()
    if not humanoid then return end
    originals[humanoid] = {speed = humanoid.WalkSpeed, jump = humanoid.JumpPower, useJumpPower = humanoid.UseJumpPower}
    if speedValue then humanoid.WalkSpeed = speedValue end
    if jumpValue then humanoid.UseJumpPower = true; humanoid.JumpPower = jumpValue end
    if aura then setAura(true) end
end

ui:label("Aura i poza Supermana są lokalne. Replikacja lotu zależy od gry")
local speedBox = ui:field("Prędkość ruchu: 0–150", "32")
ui:button("Ustaw prędkość", function()
    local value = tonumber(speedBox.Text)
    if not value then ui:status("Wpisz liczbę dla prędkości"); return end
    speedValue = math.clamp(value, 0, 150)
    local _, humanoid = characterParts()
    if humanoid then humanoid.WalkSpeed = speedValue end
    ui:status("Prędkość: " .. speedValue)
end)
local jumpBox = ui:field("Moc skoku: 0–250", "85")
ui:button("Ustaw moc skoku", function()
    local value = tonumber(jumpBox.Text)
    if not value then ui:status("Wpisz liczbę dla skoku"); return end
    jumpValue = math.clamp(value, 0, 250)
    local _, humanoid = characterParts()
    if humanoid then humanoid.UseJumpPower = true; humanoid.JumpPower = jumpValue end
    ui:status("Moc skoku: " .. jumpValue)
end)
ui:button("Reset prędkości i skoku", function()
    speedValue, jumpValue = nil, nil
    local _, humanoid = characterParts()
    local old = humanoid and originals[humanoid]
    if old then
        humanoid.WalkSpeed = old.speed
        humanoid.UseJumpPower = old.useJumpPower
        humanoid.JumpPower = old.jump
    end
    ui:status("Przywrócono ustawienia postaci")
end)
local jumpButton
jumpButton = ui:button("Infinite jump: wył.", function()
    infiniteJump = not infiniteJump
    jumpButton.Text = "Infinite jump: " .. (infiniteJump and "wł." or "wył.")
end)
flyButton = ui:button("Lot Superman: wył.", function()
    if flying then stopFlight(); ui:status("Lot wyłączony") else startFlight() end
    flyButton.Text = "Lot Superman: " .. (flying and "wł." or "wył.")
end)
local auraButton
auraButton = ui:button("Aura: wył. (lokalna)", function()
    setAura(not aura)
    auraButton.Text = "Aura: " .. (aura and "wł." or "wył.") .. " (lokalna)"
end)
local noclipButton
noclipButton = ui:button("Noclip: wył.", function()
    noclip = not noclip
    if not noclip then
        for part, value in pairs(collisions) do
            if part.Parent then part.CanCollide = value end
        end
        collisions = {}
    end
    noclipButton.Text = "Noclip: " .. (noclip and "wł." or "wył.")
end)

controls = Instance.new("Frame")
controls.Name = "SterowanieLotem"
controls.AnchorPoint = Vector2.new(0, 1)
controls.Position = UDim2.new(0, 12, 1, -60)
controls.Size = UDim2.fromOffset(168, 162)
controls.BackgroundTransparency = 1
controls.Visible = false
controls.Parent = ui.gui
ui:own(controls)
local function holdButton(text, index, setter)
    local button = Instance.new("TextButton")
    button.Position = UDim2.fromOffset(((index - 1) % 2) * 84, math.floor((index - 1) / 2) * 54)
    button.Size = UDim2.fromOffset(80, 50)
    button.BackgroundColor3 = Color3.fromRGB(98, 118, 128)
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 14
    button.Text = text
    button.Parent = controls
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then setter(true) end
    end)
    button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then setter(false) end
    end)
end
holdButton("Przód", 1, function(value) moveHeld.forward = value end)
holdButton("Góra", 2, function(value) upHeld = value end)
holdButton("Lewo", 3, function(value) moveHeld.left = value end)
holdButton("Prawo", 4, function(value) moveHeld.right = value end)
holdButton("Tył", 5, function(value) moveHeld.back = value end)
holdButton("Dół", 6, function(value) downHeld = value end)

table.insert(connections, UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Space then upHeld = true end
    if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.LeftControl then downHeld = true end
    if input.KeyCode == Enum.KeyCode.W then moveHeld.forward = true end
    if input.KeyCode == Enum.KeyCode.S then moveHeld.back = true end
    if input.KeyCode == Enum.KeyCode.A then moveHeld.left = true end
    if input.KeyCode == Enum.KeyCode.D then moveHeld.right = true end
end))
table.insert(connections, UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Space then upHeld = false end
    if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.LeftControl then downHeld = false end
    if input.KeyCode == Enum.KeyCode.W then moveHeld.forward = false end
    if input.KeyCode == Enum.KeyCode.S then moveHeld.back = false end
    if input.KeyCode == Enum.KeyCode.A then moveHeld.left = false end
    if input.KeyCode == Enum.KeyCode.D then moveHeld.right = false end
end))
table.insert(connections, UserInputService.JumpRequest:Connect(function()
    if not infiniteJump then return end
    local _, humanoid = characterParts()
    if humanoid and not flying then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
end))
table.insert(connections, RunService.Stepped:Connect(function()
    if not noclip then return end
    local character = localPlayer.Character
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            if collisions[part] == nil then collisions[part] = true end
            part.CanCollide = false
        end
    end
end))
table.insert(connections, localPlayer.CharacterAdded:Connect(function()
    task.defer(applyCharacter)
end))
applyCharacter()

ui:onDestroy(function()
    stopFlight()
    setAura(false)
    for part, value in pairs(collisions) do if part.Parent then part.CanCollide = value end end
    for _, connection in ipairs(connections) do connection:Disconnect() end
end)
