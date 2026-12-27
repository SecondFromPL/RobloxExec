local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local localPlayer = assert(Players.LocalPlayer, "LocalPlayer jest niedostępny")
local playerGui = assert(localPlayer:WaitForChild("PlayerGui", 10), "PlayerGui jest niedostępny")
local shared = (type(getgenv) == "function" and getgenv()) or _G

if type(shared.RobloxExecUI) == "table" and type(shared.RobloxExecUI.destroy) == "function" then
    shared.RobloxExecUI:destroy()
end
if _G.RobloxExecUI and _G.RobloxExecUI ~= shared.RobloxExecUI and type(_G.RobloxExecUI.destroy) == "function" then
    _G.RobloxExecUI:destroy()
end
for _, key in ipairs({"BrookhavenJaCleanup", "BrookhavenTeleportCleanup", "BrookhavenPojazdyCleanup", "BrookhavenEmotkiCleanup"}) do
    if type(shared[key]) == "function" then
        pcall(shared[key])
        shared[key] = nil
    end
end
local old = playerGui:FindFirstChild("RobloxExecUI")
if old then old:Destroy() end

local colors = {
    canvas = Color3.fromRGB(22, 28, 34),
    surface = Color3.fromRGB(32, 42, 49),
    control = Color3.fromRGB(98, 118, 128),
    text = Color3.fromRGB(255, 255, 255),
    muted = Color3.fromRGB(214, 221, 225),
    accent = Color3.fromRGB(234, 210, 146),
}

local gui = Instance.new("ScreenGui")
gui.Name = "RobloxExecUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 120
gui.Parent = playerGui

local opener = Instance.new("TextButton")
opener.Name = "OpenButton"
opener.AnchorPoint = Vector2.new(1, 0.5)
opener.Position = UDim2.new(1, -12, 0.5, 0)
opener.Size = UDim2.fromOffset(52, 52)
opener.BackgroundColor3 = colors.canvas
opener.TextColor3 = colors.text
opener.Font = Enum.Font.GothamBold
opener.TextSize = 21
opener.Text = "R"
opener.Parent = gui
Instance.new("UICorner", opener).CornerRadius = UDim.new(1, 0)
local openerBorder = Instance.new("UIStroke")
openerBorder.Color = colors.accent
openerBorder.Thickness = 2
openerBorder.Parent = opener

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.9, 0, 0.76, 0)
panel.BackgroundColor3 = colors.canvas
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
local panelLimit = Instance.new("UISizeConstraint")
panelLimit.MaxSize = Vector2.new(520, 650)
panelLimit.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Position = UDim2.fromOffset(16, 5)
title.Size = UDim2.new(1, -64, 0, 46)
title.BackgroundTransparency = 1
title.Text = "RobloxExec"
title.TextColor3 = colors.text
title.Font = Enum.Font.GothamBold
title.TextSize = 20
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local close = Instance.new("TextButton")
close.Name = "CloseButton"
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -4, 0, 4)
close.Size = UDim2.fromOffset(48, 48)
close.BackgroundTransparency = 1
close.TextColor3 = colors.text
close.Font = Enum.Font.GothamBold
close.TextSize = 20
close.Text = "×"
close.Parent = panel

local tabs = Instance.new("ScrollingFrame")
tabs.Name = "Tabs"
tabs.Position = UDim2.fromOffset(12, 55)
tabs.Size = UDim2.new(1, -24, 0, 54)
tabs.BackgroundTransparency = 1
tabs.BorderSizePixel = 0
tabs.ScrollBarThickness = 3
tabs.ScrollingDirection = Enum.ScrollingDirection.X
tabs.AutomaticCanvasSize = Enum.AutomaticSize.X
tabs.CanvasSize = UDim2.new()
tabs.Parent = panel
local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Padding = UDim.new(0, 6)
tabLayout.Parent = tabs

local content = Instance.new("Frame")
content.Name = "Content"
content.Position = UDim2.fromOffset(12, 116)
content.Size = UDim2.new(1, -24, 1, -128)
content.BackgroundColor3 = colors.surface
content.Parent = panel
Instance.new("UICorner", content).CornerRadius = UDim.new(0, 8)

local empty = Instance.new("TextLabel")
empty.Name = "EmptyState"
empty.Size = UDim2.new(1, -24, 1, -24)
empty.Position = UDim2.fromOffset(12, 12)
empty.BackgroundTransparency = 1
empty.TextColor3 = colors.muted
empty.Font = Enum.Font.Gotham
empty.TextSize = 15
empty.TextWrapped = true
empty.Text = "Ładowanie sekcji z manifestu..."
empty.Parent = content

local api = {gui = gui, sections = {}, selected = nil, destroyed = false}

function api:select(id)
    if not self.sections[id] then return end
    self.selected = id
    for key, section in pairs(self.sections) do
        local active = key == id
        section.page.Visible = active
        section.tab.BackgroundColor3 = active and colors.accent or colors.control
        section.tab.TextColor3 = active and colors.canvas or colors.text
    end
    empty.Visible = false
end

function api:section(id, label, order)
    assert(not self.destroyed, "Panel został zamknięty")
    assert(type(id) == "string" and id:match("^[%w_]+$"), "Nieprawidłowe ID sekcji")
    assert(type(label) == "string" and #label > 0, "Brak nazwy sekcji")
    if self.sections[id] then self.sections[id]:destroy() end

    local tab = Instance.new("TextButton")
    tab.Name = "Tab_" .. id
    tab.LayoutOrder = order or 100
    tab.Size = UDim2.fromOffset(math.max(92, math.min(140, #label * 10 + 32)), 48)
    tab.BackgroundColor3 = colors.control
    tab.TextColor3 = colors.text
    tab.Font = Enum.Font.GothamMedium
    tab.TextSize = 15
    tab.Text = label
    tab.Parent = tabs
    Instance.new("UICorner", tab).CornerRadius = UDim.new(0, 7)

    local page = Instance.new("ScrollingFrame")
    page.Name = "Section_" .. id
    page.Size = UDim2.new(1, -16, 1, -16)
    page.Position = UDim2.fromOffset(8, 8)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 5
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.new()
    page.Visible = false
    page.Parent = content
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = page

    local section = {gui = gui, scroll = page, tab = tab, page = page, owned = {}, cleanup = nil, removed = false}
    self.sections[id] = section

    function section:label(value)
        local labelObject = Instance.new("TextLabel")
        labelObject.Size = UDim2.new(1, -6, 0, 42)
        labelObject.AutomaticSize = Enum.AutomaticSize.Y
        labelObject.BackgroundTransparency = 1
        labelObject.TextWrapped = true
        labelObject.TextXAlignment = Enum.TextXAlignment.Left
        labelObject.TextYAlignment = Enum.TextYAlignment.Center
        labelObject.TextColor3 = colors.muted
        labelObject.Font = Enum.Font.Gotham
        labelObject.TextSize = 14
        labelObject.Text = value
        labelObject.Parent = page
        return labelObject
    end

    function section:button(value, callback)
        local button = Instance.new("TextButton")
        button.Size = UDim2.new(1, -6, 0, 48)
        button.BackgroundColor3 = colors.control
        button.TextColor3 = colors.text
        button.Font = Enum.Font.GothamMedium
        button.TextSize = 15
        button.TextWrapped = true
        button.Text = value
        button.Parent = page
        Instance.new("UICorner", button).CornerRadius = UDim.new(0, 7)
        button.Activated:Connect(callback)
        return button
    end

    function section:field(placeholder, initial)
        local box = Instance.new("TextBox")
        box.Size = UDim2.new(1, -6, 0, 48)
        box.BackgroundColor3 = colors.canvas
        box.TextColor3 = colors.text
        box.PlaceholderColor3 = colors.muted
        box.Font = Enum.Font.Gotham
        box.TextSize = 15
        box.ClearTextOnFocus = false
        box.PlaceholderText = placeholder
        box.Text = initial or ""
        box.Parent = page
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 7)
        local border = Instance.new("UIStroke")
        border.Color = colors.muted
        border.Thickness = 1.5
        border.Parent = box
        box.Focused:Connect(function()
            if UserInputService.TouchEnabled then
                panel.AnchorPoint = Vector2.new(0.5, 0)
                panel.Position = UDim2.new(0.5, 0, 0, 12)
                panel.Size = UDim2.new(0.9, 0, 0.45, 0)
                task.defer(function()
                    if box.Parent then
                        page.CanvasPosition = Vector2.new(0, math.max(0, box.AbsolutePosition.Y - page.AbsolutePosition.Y + page.CanvasPosition.Y - 48))
                    end
                end)
            end
        end)
        box.FocusLost:Connect(function()
            panel.AnchorPoint = Vector2.new(0.5, 0.5)
            panel.Position = UDim2.fromScale(0.5, 0.5)
            panel.Size = UDim2.new(0.9, 0, 0.76, 0)
        end)
        return box
    end

    function section:list(items, callback)
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(1, -6, 0, #items * 52)
        frame.BackgroundTransparency = 1
        frame.Parent = page
        for index, item in ipairs(items) do
            local button = Instance.new("TextButton")
            button.Position = UDim2.fromOffset(0, (index - 1) * 52)
            button.Size = UDim2.new(1, 0, 0, 48)
            button.BackgroundColor3 = colors.control
            button.TextColor3 = colors.text
            button.Font = Enum.Font.GothamMedium
            button.TextSize = 14
            button.Text = (type(item) == "table" and item.label) or tostring(item)
            button.Parent = frame
            Instance.new("UICorner", button).CornerRadius = UDim.new(0, 7)
            button.Activated:Connect(function() callback(item) end)
        end
        return frame
    end

    local status = section:label("Gotowe")
    status.TextColor3 = colors.accent
    function section:status(message)
        if not self.removed and status.Parent then status.Text = message end
    end
    function section:own(instance) table.insert(self.owned, instance); return instance end
    function section:onDestroy(callback) self.cleanup = callback end
    function section:destroy()
        if self.removed then return end
        self.removed = true
        if self.cleanup then
            local ok, err = pcall(self.cleanup)
            if not ok then warn("RobloxExec UI: " .. id .. ": " .. tostring(err)) end
        end
        for _, instance in ipairs(self.owned) do if instance.Parent then instance:Destroy() end end
        page:Destroy()
        tab:Destroy()
        api.sections[id] = nil
        if api.selected == id then
            api.selected = nil
            local firstId, firstOrder
            for key, remaining in pairs(api.sections) do
                if not firstOrder or remaining.tab.LayoutOrder < firstOrder then
                    firstId, firstOrder = key, remaining.tab.LayoutOrder
                end
            end
            if firstId then api:select(firstId) else empty.Visible = true end
        end
    end

    tab.Activated:Connect(function() api:select(id) end)
    if not self.selected then self:select(id) end
    return section
end

function api:destroy()
    if self.destroyed then return end
    self.destroyed = true
    local all = {}
    for _, section in pairs(self.sections) do table.insert(all, section) end
    for _, section in ipairs(all) do section:destroy() end
    gui:Destroy()
    if shared.RobloxExecUI == self then shared.RobloxExecUI = nil end
    if _G.RobloxExecUI == self then _G.RobloxExecUI = nil end
end

opener.Activated:Connect(function() panel.Visible = not panel.Visible end)
close.Activated:Connect(function() panel.Visible = false end)
shared.RobloxExecUI = api
_G.RobloxExecUI = api
