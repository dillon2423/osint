-- Velocity PC compatible script for “Steal a Brainrot”
-- Purpose: continuously scan for Secret brainrots; if none found, server hop.
-- Uses queue_on_teleport() for auto-reexecution.
-- WARNING: Use a Bot token (Discord Developer Portal). Do NOT use a user token.

local HttpService    = game:GetService("HttpService")
local Players        = game:GetService("Players")
local TeleportService= game:GetService("TeleportService")
local Workspace      = game:GetService("Workspace")
local RunService     = game:GetService("RunService")

-- <<-- EDIT THESE -->> --
local botToken       = "PUT_YOUR_BOT_TOKEN_HERE"    -- Discord Bot token
local channelId      = "PUT_CHANNEL_ID_HERE"        -- Discord channel to send results
local gameId         = 109983668079237              -- PlaceId for Steal a Brainrot (confirmed)
local scanInterval   = 5                             -- seconds between scans
-- <<-- END EDIT -->> --

if not botToken or botToken == "" or botToken == "PUT_YOUR_BOT_TOKEN_HERE" then
    warn("Please set botToken and channelId at the top of the script.")
    return
end

-- Secret brainrots only (your list)
local secretBrainrots = {
    "Las Sis","La Vacca Saturno Saturnita","La Vacca Staturno Saturnita",
    "Chimpanzini Spiderini","Extinct Tralalero","Extinct Matteo","Los Tralaleirtos",
    "La Karkerkar Combinasion","Karker Sahur","Las Tralaleritas","Job Job Job Sahur",
    "Los Spyderinis","Perrito Burrito","Graipuss Medussi","Los Jobcitos",
    "La Grande Combinasion","Tacorita Bicicleta","Nuclearo Dinossauro","Los 67",
    "Money Money Puggy","Chillin Chili","La Extinct Grande","Los Tacoritos",
    "Los Tortus","Tang Tang Kelentang","Garama and Madundung","La Secret Combinasion",
    "Tortuginni Dragonfruitini","Pot Hotspot","To to to Sahur","Las Vaquitas Saturnitas",
    "Chicleteira Bicicleteira","Agarrini la Palini","Mariachi Corazoni","Dragon Cannelloni",
    "Los Combinasionas","La Cucaracha","Karkerkar Kurkur","Los Hotspotsitos",
    "La Sahur Combinasion","Quesadilla Crocodila","Esok Sekolah","Lost Matteos",
    "Dul Dul Dul","Blackhole Goat","Nooo My Hotspot","Sammyini Spyderini",
    "Spaghetti Tualetti","67 Brainrot","Los Noo My Hotspotsitos","Celularcini Viciosini",
    "Tralaledon","Tictac Sahur","La Supreme Combinasion","Ketupat Kepat","Ketchuru and Musturu",
    "Burguro and Fryuro","Strawberry Elephant"
}

-- Normalize Bot header for Discord
local function normalized_auth(token)
    if token:match("^%s*Bot%s+") then
        return token:gsub("^%s*Bot%s+", "Bot ")
    else
        return "Bot " .. token
    end
end
local authHeader = normalized_auth(botToken)
local discordUrl = ("https://discord.com/api/v10/channels/%s/messages"):format(channelId)

-- HTTP request finder for Velocity
local function find_request_fns()
    local fns = {}
    if syn and syn.request then table.insert(fns, function(r) return syn.request(r) end) end
    if request then table.insert(fns, function(r) return request(r) end) end
    if http_request then table.insert(fns, function(r) return http_request(r) end) end
    if http and http.request then table.insert(fns, function(r) return http.request(r) end) end
    if httprequest then table.insert(fns, function(r) return httprequest(r) end) end
    return fns
end

local function send_request(reqTable)
    local fns = find_request_fns()
    if #fns == 0 then
        return false, "No HTTP request function found."
    end
    for _, fn in ipairs(fns) do
        local ok, res = pcall(fn, reqTable)
        if ok and res then
            local status = res.StatusCode or res.status or res.code
            local body   = res.Body or res.body or res.data
            return true, { status = status, body = body, raw = res }
        end
    end
    return false, "All request attempts failed."
end

-- Detect secrets in workspace
local function detectSecrets()
    local found = {}
    for _, inst in ipairs(Workspace:GetDescendants()) do
        if inst:IsA("Model") then
            local name = inst.Name
            for _, sName in ipairs(secretBrainrots) do
                if name:lower():match(sName:lower()) then
                    table.insert(found, sName)
                    break
                end
            end
        end
    end
    return found
end

-- Send list to Discord
local function sendToDiscord(foundList)
    if #foundList == 0 then return end
    local messageText = "Detected SECRET Brainrots (" .. #foundList .. "):\n" .. table.concat(foundList, "\n")
    local wrapped = "```text\n" .. messageText .. "\n```"
    local payload = HttpService:JSONEncode({ content = wrapped })
    local headers = {
        ["Content-Type"]  = "application/json",
        ["Authorization"] = authHeader
    }
    local req = { Url = discordUrl, Method = "POST", Headers = headers, Body = payload }
    local ok, result = send_request(req)
    if ok then
        print("Secret brainrot list sent! HTTP status: " .. tostring(result.status))
    else
        warn("Failed to send secret brainrot list: " .. tostring(result))
    end
end

-- Hop to another server
local function hopServer()
    local success, servers = pcall(function()
        return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. gameId .. "/servers/Public?sortOrder=Asc&limit=100"))
    end)
    if success and servers and servers.data then
        local serverList = servers.data
        if #serverList > 0 then
            local chosen = serverList[math.random(1, #serverList)]
            if chosen and chosen.id then
                print("Teleporting to server: " .. tostring(chosen.id))
                TeleportService:TeleportToPlaceInstance(gameId, chosen.id, Players.LocalPlayer)
            end
        end
    end
end

-- Setup queue_on_teleport to auto re-execute this script after teleport
queue_on_teleport(
    "-- Auto-run script after teleport\n" ..
    "loadstring(game:HttpGet(\"<PASTE_THE_SCRIPT_URL_OR_CODE_HERE>\"))()"
)
-- Note: In Velocity you need the script hosted or encoded & loaded; replace the loadstring line with your method of auto-reload.

-- Main loop
while true do
    RunService.Heartbeat:Wait()
    local found = detectSecrets()
    if #found > 0 then
        sendToDiscord(found)
        print("Secret(s) found: " .. table.concat(found, ", "))
        -- stay in server
    else
        print("No Secret brainrots found. Hopping server...")
        hopServer()
        break  -- break loop since teleport will occur
    end
    wait(scanInterval)
end  its not reexecuting on teleport please fix or kill myself
