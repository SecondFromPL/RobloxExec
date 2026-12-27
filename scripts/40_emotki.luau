local Players = game:GetService("Players")
local localPlayer = assert(Players.LocalPlayer, "LocalPlayer jest niedostępny")
local shared = (type(getgenv) == "function" and getgenv()) or _G
local shell = assert(shared.RobloxExecUI or _G.RobloxExecUI, "Najpierw załaduj scripts/01_ui.luau")
local ui = shell:section("emotki", "Emotki", 40)
local emoteList
local defaultEmotes = {"wave", "point", "cheer", "laugh", "dance", "dance2", "dance3"}

local function humanoid()
    local character = localPlayer.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function refresh()
    if emoteList then emoteList:Destroy(); emoteList = nil end
    local names, seen = {}, {}
    for _, name in ipairs(defaultEmotes) do
        table.insert(names, name)
        seen[name:lower()] = true
    end
    local current = humanoid()
    if current then
        local ok, description = pcall(function() return current:GetAppliedDescription() end)
        if ok and description then
            local loaded, emotes = pcall(function() return description:GetEmotes() end)
            if loaded then
                for name in pairs(emotes) do
                    if not seen[name:lower()] then
                        seen[name:lower()] = true
                        table.insert(names, name)
                    end
                end
            end
        end
    end
    table.sort(names, function(a, b) return a:lower() < b:lower() end)
    emoteList = ui:list(names, function(name)
        local actor = humanoid()
        if not actor then ui:status("Postać nie jest gotowa"); return end
        local ok, played = pcall(function() return actor:PlayEmote(name) end)
        if ok and played then
            ui:status("Emotka uruchomiona: " .. name)
        else
            ui:status("Emotka niedostępna w tej grze: " .. name)
        end
    end)
    ui:status("Lista: " .. tostring(#names) .. " emotek; dostępność sprawdza gra")
end

ui:label("Domyślne emotki Roblox i emotki przypisane do twojego awatara")
ui:button("Odśwież listę emotek", refresh)
refresh()
local connection = localPlayer.CharacterAdded:Connect(function() task.defer(refresh) end)
ui:onDestroy(function()
    connection:Disconnect()
end)
