local HttpService = game:GetService("HttpService")
local repository = "SecondFromPL/RobloxExec"
local cachePath = "robloxexec/cache.json"
local pendingPath = "robloxexec/cache.pending.json"

local function get(url, limit)
    local response = request({
        Url = url,
        Method = "GET",
        Headers = { ["User-Agent"] = "RobloxExec/1" },
    })
    assert(response and response.Success and type(response.Body) == "string",
        "HTTP request failed: " .. url)
    assert(#response.Body > 0 and #response.Body <= limit, "Invalid response size: " .. url)
    return response.Body
end

local function validate_manifest(manifest)
    assert(type(manifest) == "table" and manifest.schema == 1, "Unsupported manifest schema")
    assert(type(manifest.scripts) == "table" and #manifest.scripts >= 1 and #manifest.scripts <= 16,
        "Expected 1 to 16 scripts")

    local seenOrders = {}
    local seenPaths = {}
    local scripts = {}
    for _, item in ipairs(manifest.scripts) do
        assert(type(item) == "table", "Invalid script entry")
        assert(type(item.order) == "number" and item.order % 1 == 0
            and item.order >= 0 and item.order <= 10000 and not seenOrders[item.order],
            "Invalid or repeated script order")
        assert(type(item.path) == "string" and #item.path <= 120
            and item.path:match("^scripts/[%w_/%-]+%.luau$") and not seenPaths[item.path],
            "Invalid or repeated script path")
        assert(item.on_error == "stop" or item.on_error == "continue", "Invalid on_error value")
        seenOrders[item.order] = true
        seenPaths[item.path] = true
        scripts[#scripts + 1] = {
            order = item.order,
            path = item.path,
            on_error = item.on_error,
        }
    end
    table.sort(scripts, function(a, b) return a.order < b.order end)
    return scripts
end

local function validate_bundle(bundle)
    assert(type(bundle) == "table" and type(bundle.revision) == "string"
        and #bundle.revision == 40 and bundle.revision:match("^[0-9a-f]+$"),
        "Invalid cache revision")
    local scripts = validate_manifest(bundle)
    for _, item in ipairs(scripts) do
        local source = bundle.sources and bundle.sources[item.path]
        assert(type(source) == "string" and #source > 0 and #source <= 262144,
            "Missing or invalid script: " .. item.path)
    end
    return scripts
end

local function fetch_bundle()
    local commitUrl = "https://api.github.com/repos/" .. repository .. "/commits/main"
    local commit = HttpService:JSONDecode(get(commitUrl, 65536))
    local revision = commit.sha
    assert(type(revision) == "string" and #revision == 40
        and revision:match("^[0-9a-f]+$"), "Invalid commit revision")

    local raw = "https://raw.githubusercontent.com/" .. repository .. "/" .. revision .. "/"
    local manifest = HttpService:JSONDecode(get(raw .. "manifest.json", 65536))
    local scripts = validate_manifest(manifest)
    local bundle = { schema = 1, revision = revision, scripts = scripts, sources = {} }
    for _, item in ipairs(scripts) do
        bundle.sources[item.path] = get(raw .. item.path, 262144)
    end
    validate_bundle(bundle)
    return bundle, scripts
end

local function read_cache()
    local bundle = HttpService:JSONDecode(readfile(cachePath))
    local scripts = validate_bundle(bundle)
    return bundle, scripts
end

local online, bundle, scripts = pcall(fetch_bundle)
if online then
    local saved, problem = pcall(function()
        writefile(pendingPath, HttpService:JSONEncode(bundle))
        renamefile(pendingPath, cachePath)
    end)
    if not saved then warn("RobloxExec: cache write failed: " .. tostring(problem)) end
else
    warn("RobloxExec: download failed: " .. tostring(bundle))
    local cached, oldBundle, oldScripts = pcall(read_cache)
    if not cached then
        warn("RobloxExec: no valid offline cache: " .. tostring(oldBundle))
        return
    end
    bundle, scripts = oldBundle, oldScripts
end

for _, item in ipairs(scripts) do
    local chunk, compileError = loadstring(bundle.sources[item.path], "@" .. item.path)
    local ok, problem
    if chunk then
        ok, problem = xpcall(chunk, debug.traceback)
    else
        ok, problem = false, compileError
    end
    if not ok then
        warn("RobloxExec: " .. item.path .. ": " .. tostring(problem))
        if item.on_error == "stop" then break end
    end
end
