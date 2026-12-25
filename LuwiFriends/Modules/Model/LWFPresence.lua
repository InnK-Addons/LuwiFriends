---@class LWFPresence
local LWFPresence = LWFLoader:CreateModule("LWFPresence")
local private = LWFPresence.private

---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")
---@type LWFStore
local LWFStore = LWFLoader:ImportModule("LWFStore")
---@type LWFServer
local LWFServer = LWFLoader:ImportModule("LWFServer")
---@type LWFWho
local LWFWho = LWFLoader:ImportModule("LWFWho")
---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFEventHandler
local LWFEventHandler = LWFLoader:ImportModule("LWFEventHandler")
---@type LWFMessageBus
local LWFMessageBus = LWFLoader:ImportModule("LWFMessageBus")
---@type LWFDebug
local LWFDebug = LWFLoader:ImportModule("LWFDebug")

local PREFIX = "LWF"
local SILENCE = 2
local HIDE_WINDOW = 1

local NOT_FOUND = ERR_CHAT_PLAYER_NOT_FOUND_S
    and "^" .. ERR_CHAT_PLAYER_NOT_FOUND_S:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)") .. "$"

private.pending = {}
private.answered = {}
private.targets = {}
private.cursor = 0
private.budget = 0
private.urgent = {}
private.dirty = true

local function setStatus(name, status, info)
    local c = LWFStore:Char(name)
    local old = c.status
    c.checked = time()
    if status == "online" then
        c.lastSeen = time()
        if info then
            if info.class then c.class = info.class end
            if info.level and info.level > 0 then c.level = info.level end
            if info.zone then c.zone = info.zone end
            c.guild = info.guild ~= "" and info.guild or nil
        end
    end
    c.status = status
    if old ~= status or status == "online" then
        LWFMessageBus.shared:Fire("PresenceChanged", name, status, old)
    end
end

local function checkSilent(name)
    LWFWho:Query(name, function(info)
        if info then
            setStatus(name, "online", info)
        elseif LWFStore:Char(name).status == nil then
            setStatus(name, "offline")
        end
    end)
end

local function ping(name)
    private.pending[name] = GetTime()
    pcall(SendAddonMessage, PREFIX, "p", "WHISPER", name)
end

local function rebuildTargets()
    local me = LWFStore:Me()
    local list = {}
    for _, p in ipairs(LWFStore:People(me)) do
        for _, c in ipairs(p.chars) do
            if c ~= me and not LWFServer:IsServer(c) then list[#list + 1] = c end
        end
    end
    private.targets = list
    private.dirty = false
end

local function matchNotFound(msg)
    return NOT_FOUND and type(msg) == "string" and msg:match(NOT_FOUND) or nil
end

local function onSystem(msg)
    local name = matchNotFound(msg)
    if not name or not private.pending[name] then return end
    private.pending[name] = nil
    private.answered[name] = GetTime()
    setStatus(name, "offline")
end

local function justPinged()
    local now = GetTime()
    for _, t in pairs(private.pending) do
        if now - t < HIDE_WINDOW then return true end
    end
    return false
end

local function filter(_, _, msg)
    if msg and msg == ERR_CHAT_WRONG_FACTION then return justPinged() end
    local name = matchNotFound(msg)
    if not name then return false end
    local t = private.pending[name] or private.answered[name]
    return t ~= nil and GetTime() - t < HIDE_WINDOW
end

local function tick()
    local now = GetTime()
    for name, t in pairs(private.pending) do
        if now - t > SILENCE then
            private.pending[name] = nil
            checkSilent(name)
        end
    end
    for name, t in pairs(private.answered) do
        if now - t > HIDE_WINDOW then private.answered[name] = nil end
    end
    if not LWFConfig:GetProfileConfig("presence.enabled") then return end
    for _ = 1, 5 do
        local name = table.remove(private.urgent, 1)
        if not name then break end
        if not private.pending[name] then ping(name) end
    end
    if private.dirty then rebuildTargets() end
    local n = #private.targets
    if n == 0 then return end
    local interval = math.max(10, LWFConfig:GetProfileConfig("presence.interval") or 60)
    private.budget = math.min(n, private.budget + n / interval)
    while private.budget >= 1 do
        private.budget = private.budget - 1
        private.cursor = private.cursor % n + 1
        local name = private.targets[private.cursor]
        if name and not private.pending[name] then ping(name) end
    end
end

local function markDirty()
    private.dirty = true
end

function LWFPresence:Initialize()
    local registerPrefix = _G.RegisterAddonMessagePrefix
    if registerPrefix then registerPrefix(PREFIX) end
    local me = LWFStore:Me()
    for _, p in ipairs(LWFStore:People(me)) do
        for _, c in ipairs(p.chars) do
            local info = LWFStore:Char(c)
            info.status = nil
            info.miss = nil
        end
    end
    ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", filter)
    LWFEventHandler:Subscribe("CHAT_MSG_SYSTEM", onSystem)
    LWFMessageBus.shared:RegisterRepeating("DataChanged", markDirty)
    LWFMessageBus.shared:RegisterRepeating("ServerListChanged", markDirty)
    local function myStatusChanged(unit)
        if unit == nil or unit == "player" then LWFMessageBus.shared:Fire("MyStatusChanged") end
    end
    LWFEventHandler:Subscribe("PLAYER_FLAGS_CHANGED", myStatusChanged)
    LWFEventHandler:Subscribe("PLAYER_INVISIBLE_STATE", myStatusChanged)
    private.ticker = C_Timer:NewTicker(1, tick)
    LWFDebug:Log("SYSTEM", "presence started")
end

local function invisible()
    local ok, v = pcall(function() return C_FriendList and C_FriendList.IsInvisible() end)
    return ok and v and true or false
end

local function toggleInvisible()
    pcall(function() C_FriendList.ToggleInvisible() end)
end

local function chatFlag(flag)
    pcall(SendChatMessage, "", flag)
end

---@return string
function LWFPresence:MyStatus()
    if invisible() then return "invisible" end
    if UnitIsAFK("player") then return "away" end
    if UnitIsDND("player") then return "dnd" end
    return "online"
end

---@return boolean
function LWFPresence:CanBeInvisible()
    local ok, v = pcall(function() return C_FriendList and C_FriendList.CanChangeInvisibility() end)
    return ok and v and true or false
end

---@param status string
function LWFPresence:SetMyStatus(status)
    local cur = self:MyStatus()
    if status == cur then return end
    if status == "online" then
        if cur == "away" then chatFlag("AFK")
        elseif cur == "dnd" then chatFlag("DND")
        elseif cur == "invisible" then toggleInvisible() end
    elseif status == "invisible" then
        if cur == "away" then chatFlag("AFK")
        elseif cur == "dnd" then chatFlag("DND") end
        toggleInvisible()
    else
        if cur == "invisible" then toggleInvisible() end
        chatFlag(status == "away" and "AFK" or "DND")
    end
end

---@param names string[]
function LWFPresence:CheckNow(names)
    for _, name in ipairs(names) do
        if name ~= LWFStore:Me() then private.urgent[#private.urgent + 1] = name end
    end
end

---@param name string
---@return string|nil
function LWFPresence:Status(name)
    local live = LWFServer:Live(name)
    if live then return live.connected and "online" or "offline" end
    return LWFStore:Char(name).status
end

return LWFPresence
