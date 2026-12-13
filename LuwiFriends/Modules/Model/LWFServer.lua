---@class LWFServer
local LWFServer = LWFLoader:CreateModule("LWFServer")
local private = LWFServer.private

---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")
---@type LWFStore
local LWFStore = LWFLoader:ImportModule("LWFStore")
---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFEventHandler
local LWFEventHandler = LWFLoader:ImportModule("LWFEventHandler")
---@type LWFMessageBus
local LWFMessageBus = LWFLoader:ImportModule("LWFMessageBus")
---@type LWFDebug
local LWFDebug = LWFLoader:ImportModule("LWFDebug")

local MAX_FRIENDS = 50

private.live = {}
private.synced = false

function private.sync()
    local me = LWFStore:Me()
    local live, list, changes = {}, {}, {}
    for i = 1, GetNumFriends() do
        local name, level, class, area, connected, _, note = GetFriendInfo(i)
        if name and name ~= "" then
            local token = LWFLib:ClassToken(class)
            live[name] = { connected = connected and true or false, level = level, class = token, area = area, note = note }
            local before = private.live[name]
            if private.synced and before and before.connected ~= live[name].connected then
                changes[#changes + 1] = { name, connected and "online" or "offline" }
            end
            list[#list + 1] = { name = name, note = note, class = token, level = level }
            local c = LWFStore:Char(name)
            if token then c.class = token end
            if level and level > 0 then c.level = level end
            if connected then
                c.status = "online"
                c.zone = area
                c.lastSeen = time()
            else
                c.status = "offline"
            end
        end
    end
    private.live = live
    LWFStore:SetSnapshot(me, list)
    local global = LWFConfig:GetProfileConfig("general.serverGlobal")
    local added = 0
    for name, info in pairs(live) do
        local p = LWFStore:FindByChar(name, me)
        if not p then
            LWFStore:Add(name, { scope = global and "global" or "char", note = info.note, silent = true })
            added = added + 1
        elseif info.note and info.note ~= "" and p.note ~= info.note then
            p.note = info.note
        end
    end
    private.synced = true
    LWFDebug:Log("SYSTEM", "server sync: " .. LWFLib:Count(live) .. " friends, added " .. added)
    LWFMessageBus.shared:Fire("ServerListChanged")
    LWFMessageBus.shared:Fire("DataChanged")
    for _, ch in ipairs(changes) do
        LWFMessageBus.shared:Fire("ServerPresenceChanged", ch[1], ch[2])
    end
end

function LWFServer:Initialize()
    LWFEventHandler:Subscribe("FRIENDLIST_UPDATE", private.sync)
    LWFEventHandler:Subscribe("PLAYER_ENTERING_WORLD", function()
        pcall(ShowFriends)
    end)
    pcall(ShowFriends)
end

---@param name string
---@return boolean
function LWFServer:IsServer(name)
    return private.live[name] ~= nil
end

---@param name string
---@return table|nil
function LWFServer:Live(name)
    return private.live[name]
end

---@param p LWFPerson
---@return string[]
function LWFServer:ServerChars(p)
    local list = {}
    for _, c in ipairs(p.chars) do
        if private.live[c] then list[#list + 1] = c end
    end
    return list
end

---@return number, number
function LWFServer:Count()
    return GetNumFriends(), MAX_FRIENDS
end

---@param p LWFPerson
---@param note string|nil
function LWFServer:SetNote(p, note)
    LWFStore:SetNote(p, note)
    for _, c in ipairs(self:ServerChars(p)) do
        pcall(SetFriendNotes, c, note or "")
    end
end

---@param name string
---@return boolean, string|nil
function LWFServer:Add(name)
    if private.live[name] then return true end
    if GetNumFriends() >= MAX_FRIENDS then return false, "full" end
    return (pcall(AddFriend, name))
end

---@param p LWFPerson
function LWFServer:RemovePerson(p)
    for _, c in ipairs(self:ServerChars(p)) do
        pcall(RemoveFriend, c)
    end
end

return LWFServer
