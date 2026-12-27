local Players = game:GetService("Players")
local localPlayer = assert(Players.LocalPlayer, "LocalPlayer jest niedostępny")
local shared = (type(getgenv) == "function" and getgenv()) or _G
local shell = assert(shared.RobloxExecUI or _G.RobloxExecUI, "Najpierw załaduj scripts/01_ui.luau")
local ui = shell:section("teleport", "Teleport", 20)
local selectedPlayer
local playerList
local bookmarks = {}
local bookmarkList
local previousPosition

local function myRoot()
    local character = localPlayer.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function moveTo(target)
    local root = myRoot()
    if not root then ui:status("Postać nie jest gotowa"); return end
    previousPosition = root.CFrame
    root.CFrame = target
    root.AssemblyLinearVelocity = Vector3.new()
    task.delay(0.5, function()
        if root.Parent then
            local distance = (root.Position - target.Position).Magnitude
            ui:status(distance < 15 and "Teleport wykonany lokalnie" or "Gra cofnęła teleport")
        end
    end)
end

ui:label("Wybierz gracza z aktualnego serwera")
local selectedLabel = ui:label("Gracz: brak")
local function refreshPlayers()
    if playerList then playerList:Destroy() end
    local items = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= localPlayer then
            table.insert(items, {label = player.DisplayName .. " (@" .. player.Name .. ")", player = player})
        end
    end
    table.sort(items, function(a, b) return a.label < b.label end)
    if #items == 0 then
        ui:status("Na serwerze nie ma innych graczy")
    else
        playerList = ui:list(items, function(item)
            selectedPlayer = item.player
            selectedLabel.Text = "Gracz: @" .. selectedPlayer.Name
        end)
    end
end
ui:button("Odśwież listę graczy", refreshPlayers)
ui:button("Teleport do wybranego gracza", function()
    local target = selectedPlayer
    if not target or target.Parent ~= Players then ui:status("Wybierz gracza z listy"); return end
    local character = target.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then ui:status("Postać gracza jest niedostępna"); return end
    moveTo(root.CFrame * CFrame.new(0, 3, 5))
end)
ui:button("Wróć do poprzedniej pozycji", function()
    if not previousPosition then ui:status("Brak poprzedniej pozycji"); return end
    moveTo(previousPosition)
end)
refreshPlayers()

ui:label("Lokalizacje: szukane po nazwach obiektów na bieżącej mapie")
local locations = {
    {label = "Szpital", names = {"Hospital"}},
    {label = "Bank", names = {"Bank"}},
    {label = "Komisariat", names = {"PoliceStation", "Police Station"}},
    {label = "Szkoła", names = {"School"}},
    {label = "Lotnisko", names = {"Airport"}},
    {label = "Straż pożarna", names = {"FireStation", "Fire Station"}},
    {label = "Sklep", names = {"Grocery", "Supermarket"}},
}
local function locate(names)
    for _, name in ipairs(names) do
        local object = workspace:FindFirstChild(name, true)
        if object then
            if object:IsA("BasePart") then return object.CFrame end
            if object:IsA("Model") then return object:GetPivot() end
        end
    end
end
ui:list(locations, function(item)
    local target = locate(item.names)
    if not target then ui:status("Nie znaleziono: " .. item.label .. " na tej mapie"); return end
    moveTo(target + Vector3.new(0, 5, 0))
end)

ui:label("Własne zapisane miejsca działają w tej sesji")
local nameBox = ui:field("Nazwa miejsca", "Moje miejsce")
local function refreshBookmarks()
    if bookmarkList then bookmarkList:Destroy() end
    local items = {}
    for index, item in ipairs(bookmarks) do
        items[index] = {label = item.label, cframe = item.cframe}
    end
    bookmarkList = ui:list(items, function(item) moveTo(item.cframe) end)
end
ui:button("Zapisz moją pozycję", function()
    local root = myRoot()
    if not root then ui:status("Postać nie jest gotowa"); return end
    if #bookmarks >= 12 then ui:status("Limit 12 zapisanych miejsc"); return end
    local name = nameBox.Text:sub(1, 32)
    if name == "" then name = "Miejsce " .. tostring(#bookmarks + 1) end
    table.insert(bookmarks, {label = name, cframe = root.CFrame})
    refreshBookmarks()
    ui:status("Zapisano: " .. name)
end)
refreshBookmarks()
