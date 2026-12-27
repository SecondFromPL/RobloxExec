local base = "https://raw.githubusercontent.com/SecondFromPL/RobloxExec/main/"
local HttpService = game:GetService("HttpService")

local function fetch(path, limit)
    local body = game:HttpGet(base .. path)
    assert(type(body) == "string" and #body > 0 and #body <= limit, "Błędny plik: " .. path)
    return body
end

local manifest = HttpService:JSONDecode(fetch("manifest.json", 65536))
assert(type(manifest) == "table" and manifest.schema == 1, "Nieobsługiwana wersja manifestu")
assert(type(manifest.scripts) == "table" and #manifest.scripts >= 1 and #manifest.scripts <= 16,
    "Nieprawidłowa liczba skryptów")

local orders, paths = {}, {}
for _, item in ipairs(manifest.scripts) do
    assert(type(item.order) == "number" and item.order % 1 == 0 and not orders[item.order],
        "Nieprawidłowa kolejność skryptów")
    assert(type(item.path) == "string" and item.path:match("^scripts/[%w_/%-]+%.luau$")
        and not paths[item.path], "Nieprawidłowa ścieżka skryptu")
    assert(item.on_error == "stop" or item.on_error == "continue", "Nieprawidłowe on_error")
    orders[item.order] = true
    paths[item.path] = true
end
table.sort(manifest.scripts, function(a, b) return a.order < b.order end)

for _, item in ipairs(manifest.scripts) do
    local okFetch, source = pcall(fetch, item.path, 262144)
    local chunk, compileError
    if okFetch then chunk, compileError = loadstring(source) end
    local ok, errorMessage = false, okFetch and compileError or source
    if chunk then ok, errorMessage = pcall(chunk) end
    if not ok then
        warn("RobloxExec PC: " .. item.path .. ": " .. tostring(errorMessage))
        if item.on_error == "stop" then break end
    end
end
