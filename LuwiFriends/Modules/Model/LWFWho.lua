---@class LWFWho
local LWFWho = LWFLoader:CreateModule("LWFWho")
local private = LWFWho.private

---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")
---@type LWFEventHandler
local LWFEventHandler = LWFLoader:ImportModule("LWFEventHandler")
---@type LWFDebug
local LWFDebug = LWFLoader:ImportModule("LWFDebug")

local TIMEOUT = 3
local GAP = 0.3

private.queue = {}
private.busy = nil
private.restoreEvent = false

local function userWhoOpen()
    return WhoFrame and WhoFrame:IsShown()
end

local function restore()
    if private.restoreEvent and FriendsFrame then FriendsFrame:RegisterEvent("WHO_LIST_UPDATE") end
    private.restoreEvent = false
    pcall(SetWhoToUI, userWhoOpen() and 1 or 0)
end

local function finish(info)
    local q = private.busy
    if not q then return end
    private.busy = nil
    restore()
    local ok, err = pcall(q.cb, info)
    if not ok then geterrorhandler()(err) end
    C_Timer:After(GAP, private.pump)
end

function private.pump()
    if private.busy or #private.queue == 0 then return end
    if userWhoOpen() then
        C_Timer:After(2, private.pump)
        return
    end
    local q = table.remove(private.queue, 1)
    private.busy = q
    if FriendsFrame and FriendsFrame:IsEventRegistered("WHO_LIST_UPDATE") then
        FriendsFrame:UnregisterEvent("WHO_LIST_UPDATE")
        private.restoreEvent = true
    end
    pcall(SetWhoToUI, 1)
    pcall(SendWho, q.name)
    C_Timer:After(TIMEOUT, function()
        if private.busy == q then
            LWFDebug:Log("SYSTEM", "who timeout: " .. q.name)
            finish(nil)
        end
    end)
end

local function onWhoUpdate()
    local q = private.busy
    if not q then return end
    local key = LWFLib:Lower(q.name)
    local found
    for i = 1, (GetNumWhoResults()) do
        local name, guild, level, _, _, zone, classFile = GetWhoInfo(i)
        if name and LWFLib:Lower(name) == key then
            found = { name = name, guild = guild, level = level, zone = zone, class = classFile }
            break
        end
    end
    if found then finish(found) end
end

function LWFWho:Initialize()
    LWFEventHandler:Subscribe("WHO_LIST_UPDATE", onWhoUpdate)
end

---@param name string
---@param cb fun(info: table|false|nil)
function LWFWho:Query(name, cb)
    for _, q in ipairs(private.queue) do
        if q.name == name then return end
    end
    private.queue[#private.queue + 1] = { name = name, cb = cb }
    private.pump()
end

---@param name string
function LWFWho:ShowInChat(name)
    pcall(SetWhoToUI, 0)
    pcall(SendWho, name)
end

return LWFWho
