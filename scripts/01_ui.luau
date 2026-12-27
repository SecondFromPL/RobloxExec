local Players = game:GetService("Players")
local player = Players.LocalPlayer
if not player then
    error("LocalPlayer is unavailable")
end

local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then
    error("PlayerGui is unavailable")
end

local existing = playerGui:FindFirstChild("RobloxExecUI")
if existing then
    existing:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "RobloxExecUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "OpenButton"
button.AnchorPoint = Vector2.new(1, 0.5)
button.Position = UDim2.new(1, -16, 0.5, 0)
button.Size = UDim2.fromOffset(52, 52)
button.BackgroundColor3 = Color3.fromRGB(34, 39, 49)
button.TextColor3 = Color3.fromRGB(255, 255, 255)
button.Text = "R"
button.TextSize = 22
button.Font = Enum.Font.GothamBold
button.ZIndex = 2
button.Parent = gui

local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(1, 0)
buttonCorner.Parent = button

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(1, 0.5)
panel.Position = UDim2.new(1, -76, 0.5, 0)
panel.Size = UDim2.fromOffset(240, 132)
panel.BackgroundColor3 = Color3.fromRGB(27, 31, 40)
panel.Visible = false
panel.Parent = gui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Position = UDim2.fromOffset(16, 12)
title.Size = UDim2.new(1, -32, 0, 30)
title.BackgroundTransparency = 1
title.Text = "RobloxExec"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 20
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local description = Instance.new("TextLabel")
description.Name = "Description"
description.Position = UDim2.fromOffset(16, 48)
description.Size = UDim2.new(1, -32, 0, 64)
description.BackgroundTransparency = 1
description.Text = "Skrypty z SecondFromPL/RobloxExec"
description.TextWrapped = true
description.TextColor3 = Color3.fromRGB(207, 213, 223)
description.TextSize = 14
description.Font = Enum.Font.Gotham
description.TextXAlignment = Enum.TextXAlignment.Left
description.TextYAlignment = Enum.TextYAlignment.Top
description.Parent = panel

button.Activated:Connect(function()
    panel.Visible = not panel.Visible
end)
