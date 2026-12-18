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
    pcall(SetWhoToUI, q.chat and 0 or 1)
    pcall(SendWho, q.name)
    C_Timer:After(TIMEOUT, function()
        if private.busy == q then
            LWFDebug:Log("SYSTEM", "who timeout: " .. q.name)
            finish(nil)
        end
    end)
end

local function category(id)
    if not id or id == 0 then return nil end
    local ok, name = pcall(C_CategorySpell.GetCategoryInfo, id)
    return ok and name and (name:gsub("%s*Категория$", "")) or nil
end

local function snapshot()
    local n, total = GetNumWhoResults()
    local list = { total = total or n }
    for i = 1, n do
        local name, guild, level, race, class, zone, classFile, ilvl, rating, cat = GetWhoInfo(i)
        if name and name ~= "" then
            list[#list + 1] = {
                name = name, guild = guild ~= "" and guild or nil, level = level or 0, race = race, className = class,
                zone = zone, class = classFile, ilvl = ilvl or 0, rating = rating or 0, cat = cat or 0, catName = category(cat),
            }
        end
    end
    return list
end

local function onWhoUpdate()
    local q = private.busy
    if not q then return end
    if q.search then
        finish(snapshot())
        return
    end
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
        if q.name == name and not q.search then return end
    end
    private.queue[#private.queue + 1] = { name = name, cb = cb }
    private.pump()
end

---@param query string
---@param cb fun(list: table|nil)
---@param chat boolean|nil
function LWFWho:Search(query, cb, chat)
    for i = #private.queue, 1, -1 do
        if private.queue[i].search then table.remove(private.queue, i) end
    end
    table.insert(private.queue, 1, { name = query, cb = cb, search = true, chat = chat })
    private.pump()
end

---@param name string
function LWFWho:ShowInChat(name)
    pcall(SetWhoToUI, 0)
    pcall(SendWho, name)
end

return LWFWho
