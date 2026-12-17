---@class LWFIgnore
local LWFIgnore = LWFLoader:CreateModule("LWFIgnore")
local private = LWFIgnore.private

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

local MAX_SERVER = 50
local QUIET = 3
local FILTERED = { "CHAT_MSG_WHISPER", "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE", "CHAT_MSG_TEXT_EMOTE",
    "CHAT_MSG_CHANNEL", "CHAT_MSG_AFK", "CHAT_MSG_DND" }
local QUIET_PATTERNS = {}
for _, s in ipairs({ ERR_IGNORE_ADDED_S, ERR_IGNORE_ALREADY_S, ERR_IGNORE_NOT_FOUND, ERR_IGNORE_FULL }) do
    QUIET_PATTERNS[#QUIET_PATTERNS + 1] = "^" .. s:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("|3%%%-%d%%%((.-)%%%)", ".+"):gsub("%%s", ".+") .. "$"
end

private.live = {}
private.own = false
private.quietUntil = 0
private.roster = nil

---@class LWFIgnoreEntry
---@field id number
---@field name string
---@field note string|nil
---@field owner string|nil
---@field added number
---@field tried table|nil

local function changed()
    LWFMessageBus.shared:Fire("DataChanged")
end

local function data()
    local R = LWFStore:Data()
    R.ignores = R.ignores or {}
    return R
end

local function visible(e)
    return e.owner == nil or e.owner == LWFStore:Me()
end

local function serverCall(fn, name)
    private.own = true
    pcall(fn, name)
    private.own = false
end

local function fill()
    local me = LWFStore:Me()
    local n = GetNumIgnores()
    local added = 0
    for _, e in pairs(data().ignores) do
        if n >= MAX_SERVER then break end
        if visible(e) and not private.live[e.name] and not (e.tried and e.tried[me]) then
            e.tried = e.tried or {}
            e.tried[me] = true
            private.quietUntil = GetTime() + QUIET
            serverCall(AddIgnore, e.name)
            n = n + 1
            added = added + 1
        end
    end
    return added
end

local function readLive()
    local live = {}
    for i = 1, GetNumIgnores() do
        local name = GetIgnoreName(i)
        if name and name ~= "" and name ~= UNKNOWN then live[name] = true end
    end
    return live
end

function private.sync()
    local live = readLive()
    private.live = live
    local made = 0
    for name in pairs(live) do
        if not LWFIgnore:Find(name) then
            LWFIgnore:Add(name, { scope = "char", silent = true, noServer = true })
            made = made + 1
        end
    end
    local added = fill()
    LWFDebug:Log("SYSTEM", "ignore sync: " .. LWFLib:Count(live) .. " on server, new " .. made .. ", sent " .. added)
    changed()
end

---@return LWFIgnoreEntry[]
function LWFIgnore:List()
    local list = {}
    for _, e in pairs(data().ignores) do
        if visible(e) then list[#list + 1] = e end
    end
    return list
end

---@param name string
---@return LWFIgnoreEntry|nil
function LWFIgnore:Find(name)
    local key = LWFLib:Lower(LWFLib:NormalizeName(name or ""))
    for _, e in pairs(data().ignores) do
        if visible(e) and LWFLib:Lower(e.name) == key then return e end
    end
    return nil
end

---@param name string
---@return boolean
function LWFIgnore:IsServer(name)
    return private.live[name] == true
end

---@param name string
---@return boolean
function LWFIgnore:Blocks(name)
    if type(name) ~= "string" or name == "" then return false end
    name = name:match("^([^%-]+)") or name
    return not private.live[name] and self:Find(name) ~= nil
end

---@return number, number
function LWFIgnore:Count()
    return GetNumIgnores(), MAX_SERVER
end

---@param name string
---@param opts table|nil
---@return LWFIgnoreEntry|nil, string|nil
function LWFIgnore:Add(name, opts)
    opts = opts or {}
    name = LWFLib:NormalizeName(name)
    if name == "" then return nil, "empty" end
    local me = LWFStore:Me()
    if LWFLib:Lower(name) == LWFLib:Lower(me) then return nil, "self" end
    local existing = self:Find(name)
    if existing then return existing, "exists" end
    local scope = opts.scope or LWFConfig:GetProfileConfig("general.newScope")
    local R = data()
    local e = { id = R.nextId, name = name, note = opts.note ~= "" and opts.note or nil, owner = scope ~= "global" and me or nil, added = time() }
    R.nextId = R.nextId + 1
    R.ignores[e.id] = e
    local full = false
    if not opts.noServer and not private.live[name] then
        if GetNumIgnores() < MAX_SERVER then
            e.tried = { [me] = true }
            serverCall(AddIgnore, name)
        else
            full = true
        end
    end
    if not opts.silent then changed() end
    return e, full and "full" or nil
end

---@param e LWFIgnoreEntry
function LWFIgnore:Remove(e)
    data().ignores[e.id] = nil
    if private.live[e.name] then
        serverCall(DelIgnore, e.name)
        private.live[e.name] = nil
    end
    changed()
end

---@param e LWFIgnoreEntry
---@param note string|nil
function LWFIgnore:SetNote(e, note)
    e.note = note and note ~= "" and note or nil
    changed()
end

---@param e LWFIgnoreEntry
---@param global boolean
function LWFIgnore:SetGlobal(e, global)
    e.owner = not global and LWFStore:Me() or nil
    changed()
end

local function onGameAdd(name)
    if private.own or type(name) ~= "string" or name == "" then return end
    name = LWFLib:NormalizeName(name)
    if LWFIgnore:Find(name) then return end
    local e, err = LWFIgnore:Add(name, { noServer = true })
    if not e or err then return end
    if GetNumIgnores() >= MAX_SERVER then
        LWF:Print("серверный ЧС полон (" .. MAX_SERVER .. "/" .. MAX_SERVER .. ") - " .. name .. " добавлен в ЧС LuwiFriends.")
    else
        e.tried = { [LWFStore:Me()] = true }
    end
end

local function onGameDel(name)
    if private.own or type(name) ~= "string" or name == "" then return end
    local e = LWFIgnore:Find(name)
    if e then

        data().ignores[e.id] = nil
        changed()
    end
end

local function onGameToggle(name)
    if private.own or type(name) ~= "string" or name == "" then return end
    if private.live[LWFLib:NormalizeName(name)] then onGameDel(name) else onGameAdd(name) end
end

local function chatFilter(_, _, _, author)
    return LWFIgnore:Blocks(author)
end

local function quietFilter(_, _, msg)
    if GetTime() > private.quietUntil or type(msg) ~= "string" then return false end
    for _, p in ipairs(QUIET_PATTERNS) do
        if msg:match(p) then return true end
    end
    return false
end

local function declined(what, name)
    LWF:Print(what .. " от " .. name .. " отклонено (ЧС).")
end

local function later(fn) C_Timer:After(0, fn) end

local function rosterNames()
    local set = {}
    local n = GetNumRaidMembers()
    if n > 0 then
        for i = 1, n do
            local name = GetRaidRosterInfo(i)
            if name then set[name] = true end
        end
    else
        for i = 1, GetNumPartyMembers() do
            local name = UnitName("party" .. i)
            if name then set[name] = true end
        end
    end
    return set
end

local function onRoster()
    local now = rosterNames()
    local before = private.roster or {}
    private.roster = now
    if not LWFConfig:GetProfileConfig("ignore.warnGroup") then return end
    local kind = GetNumRaidMembers() > 0 and "рейд" or "группу"
    for name in pairs(now) do
        if not before[name] then
            local e = LWFIgnore:Find(name)
            if e then
                LWF:Print("|cffff6b5bв " .. kind .. " вошёл игрок из вашего ЧС|r - " .. name .. (e.note and (" (" .. e.note .. ")") or "") .. ".")
            end
        end
    end
end

local function tooltip(tt)
    local _, unit = tt:GetUnit()
    if not unit or not UnitIsPlayer(unit) then return end
    local e = LWFIgnore:Find(UnitName(unit))
    if e then tt:AddLine("В чёрном списке" .. (e.note and (": " .. e.note) or ""), 1, .42, .36) end
end

function LWFIgnore:Initialize()
    data()
    hooksecurefunc("AddIgnore", onGameAdd)
    hooksecurefunc("DelIgnore", onGameDel)
    hooksecurefunc("AddOrDelIgnore", onGameToggle)
    for _, ev in ipairs(FILTERED) do ChatFrame_AddMessageEventFilter(ev, chatFilter) end
    ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", quietFilter)
    LWFEventHandler:Subscribe("IGNORELIST_UPDATE", private.sync)
    LWFEventHandler:Subscribe("PARTY_INVITE_REQUEST", function(name)
        if not LWFIgnore:Blocks(name) then return end
        pcall(DeclineGroup)
        later(function() StaticPopup_Hide("PARTY_INVITE") end)
        declined("Приглашение в группу", name)
    end)
    LWFEventHandler:Subscribe("DUEL_REQUESTED", function(name)
        if not LWFIgnore:Blocks(name) then return end
        pcall(CancelDuel)
        later(function() StaticPopup_Hide("DUEL_REQUESTED") end)
        declined("Вызов на дуэль", name)
    end)
    LWFEventHandler:Subscribe("TRADE_SHOW", function()
        local name = UnitName("NPC")
        if not LWFIgnore:Blocks(name) then return end
        pcall(CancelTrade)
        declined("Обмен", name)
    end)
    LWFEventHandler:Subscribe("GUILD_INVITE_REQUEST", function(name)
        if not LWFIgnore:Blocks(name) then return end
        pcall(DeclineGuild)
        later(function() pcall(StaticPopupSpecial_Hide, _G.GuildInviteFrame) end)
        declined("Приглашение в гильдию", name)
    end)
    LWFEventHandler:Subscribe("ARENA_TEAM_INVITE_REQUEST", function(name)
        if not LWFIgnore:Blocks(name) then return end
        pcall(DeclineArenaTeam)
        later(function() StaticPopup_Hide("ARENA_TEAM_INVITE") end)
        declined("Приглашение в команду арены", name)
    end)
    for _, ev in ipairs({ "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "PARTY_MEMBER_ENABLE", "PARTY_MEMBER_DISABLE", "PARTY_LEADER_CHANGED" }) do
        LWFEventHandler:Subscribe(ev, function() LWFMessageBus.shared:Fire("GroupChanged") end)
    end
    LWFMessageBus.shared:RegisterRepeating("GroupChanged", onRoster)
    GameTooltip:HookScript("OnTooltipSetUnit", tooltip)
    private.roster = rosterNames()
    private.live = readLive()
end

return LWFIgnore
