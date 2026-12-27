local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local localPlayer = assert(Players.LocalPlayer, "LocalPlayer jest niedostępny")
local shared = (type(getgenv) == "function" and getgenv()) or _G
local shell = assert(shared.RobloxExecUI or _G.RobloxExecUI, "Najpierw załaduj scripts/01_ui.luau")
local ui = shell:section("pojazdy", "Pojazdy", 30)
local connections = {}
local carChoice = "Jeep"
local flyEnabled, rainbowEnabled = false, false
local flyVelocity, flyGyro, flyConnection, controls
local flySpeed = 75
local held = {forward = false, back = false, left = false, right = false, up = false, down = false}
local speedOriginals = {}

local function remote(name)
    local folder = ReplicatedStorage:FindFirstChild("RE")
    local event = folder and folder:FindFirstChild(name)
    return event and event:IsA("RemoteEvent") and event or nil
end
local function myHumanoid()
    local character = localPlayer.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end
local function mySeat()
    local humanoid = myHumanoid()
    local seat = humanoid and humanoid.SeatPart
    if seat and seat:IsA("VehicleSeat") then return seat end
end
local function ownCar()
    local folder = workspace:FindFirstChild("Vehicles")
    if not folder then return nil end
    return folder:FindFirstChild(localPlayer.Name .. "Car")
end
local function sendCarEvent(name, ...)
    local event = remote(name)
    if not event then ui:status("Brak RemoteEvent " .. name .. " w tej wersji gry"); return false end
    local ok, err = pcall(function(...) event:FireServer(...) end, ...)
    if not ok then ui:status("Błąd RemoteEvent: " .. tostring(err)); return false end
    return true
end

ui:label("Spawn: żądanie do Brookhaven; serwer może wymagać gamepassa")
local carNames = {"Jeep", "SmartCar", "FarmTruck", "Cadillac", "TowTruck", "Snowplow", "FireTruck", "Limo", "SchoolBus", "Semi", "MilitaryTruck", "Tank"}
local choices = {}
for _, name in ipairs(carNames) do table.insert(choices, {label = name, name = name}) end
local carLabel = ui:label("Wybrany pojazd: Jeep")
ui:list(choices, function(item)
    carChoice = item.name
    carLabel.Text = "Wybrany pojazd: " .. carChoice
end)
ui:button("Spawn wybranego pojazdu", function()
    local previous = ownCar()
    if not sendCarEvent("1Ca1r", "PickingCar", carChoice) then return end
    ui:status("Wysłano żądanie spawnu: " .. carChoice)
    task.delay(3, function()
        local current = ownCar()
        if current and current ~= previous then
            ui:status("Pojazd pojawił się: " .. carChoice)
        elseif current and previous then
            ui:status("Pojazd istnieje; nie potwierdzono nowego spawnu")
        else
            ui:status("Nie potwierdzono spawnu; możliwa blokada serwera lub gamepass")
        end
    end)
end)

ui:button("Wejdź do najbliższego wolnego auta", function()
    local character = localPlayer.Character
    local humanoid = myHumanoid()
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not (humanoid and root) then ui:status("Postać nie jest gotowa"); return end
    local best, distance = nil, math.huge
    for _, object in ipairs(workspace:GetDescendants()) do
        if object:IsA("VehicleSeat") and not object.Occupant then
            local d = (object.Position - root.Position).Magnitude
            if d < distance then best, distance = object, d end
        end
    end
    if not best then ui:status("Brak wolnego fotela pojazdu"); return end
    local originalDisabled = best.Disabled
    best.Disabled = false
    root.CFrame = best.CFrame * CFrame.new(0, 3, 0)
    local ok = pcall(function() best:Sit(humanoid) end)
    task.delay(1, function()
        if best.Parent then best.Disabled = originalDisabled end
        if ok and humanoid.SeatPart == best then
            ui:status("Zajęto fotel; blokada gry może później usunąć postać")
        else
            ui:status("Gra nie pozwoliła zająć fotela (może być zamknięty)")
        end
    end)
end)

local speedBox = ui:field("Prędkość pojazdu: 10–300", "120")
ui:button("Ustaw prędkość pojazdu", function()
    local seat = mySeat()
    if not seat then ui:status("Najpierw usiądź za kierownicą"); return end
    local value = tonumber(speedBox.Text)
    if not value then ui:status("Wpisz liczbę dla prędkości"); return end
    value = math.clamp(value, 10, 300)
    if speedOriginals[seat] == nil then speedOriginals[seat] = seat.MaxSpeed end
    seat.MaxSpeed = value
    local event = remote("1Player1sCa1r")
    if event then pcall(function() event:FireServer("PlayerGiveSpeedLower", value) end) end
    ui:status("Prędkość ustawiona lokalnie; efekt serwera niezweryfikowany")
end)
ui:button("Przywróć prędkość pojazdu", function()
    local seat = mySeat()
    if seat and speedOriginals[seat] then
        seat.MaxSpeed = speedOriginals[seat]
        speedOriginals[seat] = nil
        ui:status("Przywrócono prędkość fotela")
    else
        ui:status("Brak zapisanej prędkości")
    end
end)

local function stopFly()
    flyEnabled = false
    if flyConnection then flyConnection:Disconnect(); flyConnection = nil end
    if flyVelocity then flyVelocity:Destroy(); flyVelocity = nil end
    if flyGyro then flyGyro:Destroy(); flyGyro = nil end
    if controls then controls.Visible = false end
    for key in pairs(held) do held[key] = false end
end
local function startFly()
    local seat = mySeat()
    if not seat then ui:status("Najpierw usiądź za kierownicą"); return end
    stopFly()
    flyEnabled = true
    flyVelocity = Instance.new("BodyVelocity")
    flyVelocity.MaxForce = Vector3.new(100000000, 100000000, 100000000)
    flyVelocity.P = 22000
    flyVelocity.Parent = seat
    flyGyro = Instance.new("BodyGyro")
    flyGyro.MaxTorque = Vector3.new(100000000, 100000000, 100000000)
    flyGyro.P = 16000
    flyGyro.Parent = seat
    if controls then controls.Visible = true end
    flyConnection = RunService.Stepped:Connect(function()
        if not flyEnabled or mySeat() ~= seat or not seat.Parent then stopFly(); return end
        local camera = workspace.CurrentCamera
        if not camera then return end
        local look = camera.CFrame.LookVector
        local forward = Vector3.new(look.X, 0, look.Z)
        if forward.Magnitude < 0.1 then return end
        forward = forward.Unit
        local right = Vector3.new(-forward.Z, 0, forward.X)
        local direction = forward * ((held.forward and 1 or 0) - (held.back and 1 or 0))
            + right * ((held.right and 1 or 0) - (held.left and 1 or 0))
            + Vector3.new(0, (held.up and 1 or 0) - (held.down and 1 or 0), 0)
        flyVelocity.Velocity = direction.Magnitude > 0 and direction.Unit * flySpeed or Vector3.new()
        flyGyro.CFrame = CFrame.lookAt(seat.Position, seat.Position + forward)
    end)
    ui:status("Lot auta: WASD + E/Q lub przyciski; widoczność dla innych zależy od gry")
end
local flyButton
flyButton = ui:button("Latanie pojazdu: wył.", function()
    if flyEnabled then stopFly(); ui:status("Lot pojazdu wyłączony") else startFly() end
    flyButton.Text = "Latanie pojazdu: " .. (flyEnabled and "wł." or "wył.")
end)

ui:label("Kolor pojazdu: żądanie do serwera Brookhaven")
local colors = {
    {label = "Czerwony", value = Color3.fromRGB(220, 45, 50)},
    {label = "Niebieski", value = Color3.fromRGB(35, 95, 220)},
    {label = "Czarny", value = Color3.fromRGB(15, 15, 20)},
    {label = "Biały", value = Color3.fromRGB(245, 245, 245)},
    {label = "Złoty", value = Color3.fromRGB(220, 170, 45)},
}
ui:list(colors, function(item)
    if sendCarEvent("1Player1sCa1r", "PickingCarColor", item.value) then
        ui:status("Wysłano zmianę koloru: " .. item.label .. "; sprawdź pojazd")
    end
end)
local colorBox = ui:field("Własny kolor HEX, np. #33AACC", "#33AACC")
ui:button("Ustaw własny kolor", function()
    local red, green, blue = colorBox.Text:match("^#?(%x%x)(%x%x)(%x%x)$")
    if not red then ui:status("Podaj sześć znaków HEX, np. #33AACC"); return end
    local color = Color3.fromRGB(tonumber(red, 16), tonumber(green, 16), tonumber(blue, 16))
    if sendCarEvent("1Player1sCa1r", "PickingCarColor", color) then
        ui:status("Wysłano własny kolor; sprawdź pojazd")
    end
end)
local rainbowButton
rainbowButton = ui:button("Zmiana kolorów: wył.", function()
    rainbowEnabled = not rainbowEnabled
    rainbowButton.Text = "Zmiana kolorów: " .. (rainbowEnabled and "wł." or "wył.")
    if not rainbowEnabled then return end
    task.spawn(function()
        local index = 1
        while rainbowEnabled and ui.gui.Parent do
            local event = remote("1Player1sCa1r")
            if not event then rainbowEnabled = false; ui:status("Brak RemoteEvent zmiany koloru"); break end
            pcall(function() event:FireServer("PickingCarColor", colors[index].value) end)
            index = index % #colors + 1
            task.wait(1.5)
        end
        rainbowButton.Text = "Zmiana kolorów: wył."
    end)
end)
ui:button("Postaw auto na koła", function()
    if sendCarEvent("1Player1sCa1r", "Flip") then ui:status("Wysłano żądanie obrócenia własnego pojazdu") end
end)
ui:button("Turbo przez 5 sekund (lokalne)", function()
    local seat = mySeat()
    if not seat then ui:status("Najpierw usiądź za kierownicą"); return end
    local before = seat.MaxSpeed
    seat.MaxSpeed = math.min(before * 2, 400)
    ui:status("Turbo aktywne lokalnie")
    task.delay(5, function()
        if seat.Parent and seat.MaxSpeed == math.min(before * 2, 400) then seat.MaxSpeed = before end
    end)
end)

controls = Instance.new("Frame")
controls.Name = "SterowanieAutem"
controls.AnchorPoint = Vector2.new(0, 1)
controls.Position = UDim2.new(0, 12, 1, -60)
controls.Size = UDim2.fromOffset(168, 162)
controls.BackgroundTransparency = 1
controls.Visible = false
controls.Parent = ui.gui
ui:own(controls)
local buttons = {{"Przód", "forward"}, {"Góra", "up"}, {"Lewo", "left"}, {"Prawo", "right"}, {"Tył", "back"}, {"Dół", "down"}}
for index, pair in ipairs(buttons) do
    local button = Instance.new("TextButton")
    button.Position = UDim2.fromOffset(((index - 1) % 2) * 84, math.floor((index - 1) / 2) * 54)
    button.Size = UDim2.fromOffset(80, 50)
    button.BackgroundColor3 = Color3.fromRGB(98, 118, 128)
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Font = Enum.Font.GothamMedium
    button.TextSize = 14
    button.Text = pair[1]
    button.Parent = controls
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 7)
    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then held[pair[2]] = true end
    end)
    button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then held[pair[2]] = false end
    end)
end
local keys = {
    [Enum.KeyCode.W] = "forward", [Enum.KeyCode.S] = "back",
    [Enum.KeyCode.A] = "left", [Enum.KeyCode.D] = "right",
    [Enum.KeyCode.E] = "up", [Enum.KeyCode.Space] = "up",
    [Enum.KeyCode.Q] = "down", [Enum.KeyCode.LeftControl] = "down",
}
table.insert(connections, UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and keys[input.KeyCode] then held[keys[input.KeyCode]] = true end
end))
table.insert(connections, UserInputService.InputEnded:Connect(function(input)
    if keys[input.KeyCode] then held[keys[input.KeyCode]] = false end
end))
table.insert(connections, localPlayer.CharacterAdded:Connect(stopFly))

ui:onDestroy(function()
    rainbowEnabled = false
    stopFly()
    for seat, value in pairs(speedOriginals) do if seat.Parent then seat.MaxSpeed = value end end
    for _, connection in ipairs(connections) do connection:Disconnect() end
end)
