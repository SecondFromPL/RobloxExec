-- Run in Brookhaven, place one prop using the game's Props menu, then call
-- getgenv().BrookhavenPropProbe:stop() from the executor.
-- The probe records outgoing remotes. It never invokes a game remote itself.

local env = (getgenv and getgenv()) or _G
if env.BrookhavenPropProbe then
    pcall(function() env.BrookhavenPropProbe:stop() end)
end

local hook = hookmetamethod
local methodName = getnamecallmethod
if type(hook) ~= "function" or type(methodName) ~= "function" then
    warn("[PropProbe] Executor needs hookmetamethod and getnamecallmethod")
    return
end

local probe = { records = {}, active = true }
env.BrookhavenPropProbe = probe
local oldNamecall
local MAX_RECORDS = 100

local function valueText(value, depth)
    local kind = typeof(value)
    if kind == "Instance" then
        local ok, path = pcall(function() return value:GetFullName() end)
        return ok and path or tostring(value)
    end
    if kind == "string" then
        return string.format("%q", value:sub(1, 120))
    end
    if kind == "table" then
        if depth >= 2 then return "{...}" end
        local entries = {}
        local count = 0
        for key, item in pairs(value) do
            count = count + 1
            if count > 12 then
                table.insert(entries, "...")
                break
            end
            table.insert(entries, valueText(key, depth + 1) .. "=" .. valueText(item, depth + 1))
        end
        return "{" .. table.concat(entries, ", ") .. "}"
    end
    if kind == "CFrame" or kind == "Vector3" or kind == "Color3" then
        return kind .. "(" .. tostring(value) .. ")"
    end
    return tostring(value)
end

local function saveCall(remote, method, args)
    if not probe.active or #probe.records >= MAX_RECORDS then return end
    local ok, line = pcall(function()
        local parts = {}
        for index = 1, math.min(args.n, 12) do
            parts[index] = valueText(args[index], 0)
        end
        if args.n > 12 then table.insert(parts, "...") end
        return string.format("%03d %s %s(%s)", #probe.records + 1,
            remote:GetFullName(), method, table.concat(parts, ", "))
    end)
    if ok then
        table.insert(probe.records, line)
        print("[PropProbe] " .. line)
    end
end

function probe:dump()
    local output = table.concat(self.records, "\n")
    print("[PropProbe] " .. #self.records .. " remote calls:\n" .. output)
    if type(setclipboard) == "function" then
        pcall(setclipboard, output)
        print("[PropProbe] Copied to clipboard")
    end
    return output
end

function probe:stop()
    if not self.active then return self:dump() end
    self.active = false
    if oldNamecall then
        pcall(hook, game, "__namecall", oldNamecall)
    end
    return self:dump()
end

local replacement = function(remote, ...)
    local method = methodName()
    if probe.active and (method == "FireServer" or method == "InvokeServer") then
        local args = table.pack(...)
        task.defer(saveCall, remote, method, args)
    end
    return oldNamecall(remote, ...)
end

if type(newcclosure) == "function" then
    replacement = newcclosure(replacement)
end

oldNamecall = hook(game, "__namecall", replacement)
print("[PropProbe] Started. Place exactly one fence/wall prop, then run:")
print("getgenv().BrookhavenPropProbe:stop()")
task.delay(180, function()
    if probe.active then probe:stop() end
end)
