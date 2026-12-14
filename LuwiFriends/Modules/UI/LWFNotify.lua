---@class LWFNotify
local LWFNotify = LWFLoader:CreateModule("LWFNotify")
local private = LWFNotify.private

---@type LWFStore
local LWFStore = LWFLoader:ImportModule("LWFStore")
---@type LWFServer
local LWFServer = LWFLoader:ImportModule("LWFServer")
---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFSkin
local LWFSkin = LWFLoader:ImportModule("LWFSkin")
---@type LWFMessageBus
local LWFMessageBus = LWFLoader:ImportModule("LWFMessageBus")

local MAX = 4
local GAP = 8
local SLIDE = 24
local SIRUS_CVAR = "toastShowSocial"

private.active = {}
private.pool = {}
private.anchor = nil

local function anchor()
    if private.anchor then return private.anchor end
    local a = CreateFrame("Frame", "LWFToastAnchor", UIParent)
    a:SetSize(300, 10)
    a:SetFrameStrata("HIGH")
    local pos = LWFConfig:GetProfileConfig("notify.toastPos") or {}
    a:SetPoint(pos.point or "BOTTOMRIGHT", UIParent, pos.point or "BOTTOMRIGHT", pos.x or -24, pos.y or 240)
    private.anchor = a
    return a
end

local function layout()
    local y = 0
    for i = #private.active, 1, -1 do
        local t = private.active[i]
        t.targetY = y
        y = y + t:GetHeight() + GAP
    end
end

local function release(t)
    t:Hide()
    t:SetScript("OnUpdate", nil)
    local list = private.pool[t.style] or {}
    private.pool[t.style] = list
    list[#list + 1] = t
end

local function remove(t)
    for i, x in ipairs(private.active) do
        if x == t then
            table.remove(private.active, i)
            break
        end
    end
    release(t)
    layout()
end

local function fadeOut(t)
    if t.leaving then return end
    t.leaving = true
    local start = GetTime()
    t:SetScript("OnUpdate", function(self)
        local p = math.min(1, (GetTime() - start) / .25)
        self:SetAlpha(1 - p)
        if p >= 1 then
            self:SetScript("OnUpdate", nil)
            remove(self)
        end
    end)
end

---@param data table
function LWFNotify:Toast(data)
    local style = LWFConfig:GetProfileConfig("notify.toast")
    if not style or style == "off" then return end
    local skin = LWFSkin:Get()
    if not skin.toasts then return end
    local key = skin.toasts[style] and style or "card"
    local builder = skin.toasts[key]
    if not builder then return end
    local t = private.pool[key] and table.remove(private.pool[key])
    if not t then
        t = CreateFrame("Button", nil, anchor())
        t:SetFrameStrata("HIGH")
        t:RegisterForClicks("RightButtonUp")
        t:SetScript("OnClick", fadeOut)
    end
    t.style = key
    t.leaving = nil
    t.targetY = nil
    local actions = {
        whisper = function() ChatFrame_SendTell(data.char) end,
        invite = function() pcall(InviteUnit, data.char) end,
        close = function() fadeOut(t) end,
    }
    local ok, res = pcall(builder, LWFSkin, t, data, actions)
    if not ok then
        t:Hide()
        geterrorhandler()(res)
        return
    end
    local duration = res and res.duration or 5
    local lifeFn = res and res.life
    table.insert(private.active, t)
    while #private.active > MAX do
        release(table.remove(private.active, 1))
    end
    t:SetAlpha(0)
    layout()
    local born, left, last = GetTime(), duration, GetTime()
    t:SetScript("OnUpdate", function(self)
        local now = GetTime()
        local dt = now - last
        last = now
        local p = math.min(1, (now - born) / .22)
        local ease = 1 - (1 - p) * (1 - p)
        self:SetAlpha(ease)
        self:ClearAllPoints()
        self:SetPoint("BOTTOMRIGHT", anchor(), "BOTTOMRIGHT", -SLIDE * (1 - ease), self.targetY or 0)
        if not MouseIsOver(self) then left = left - dt end
        if lifeFn then lifeFn(math.max(0, left / duration)) end
        if left <= 0 then fadeOut(self) end
    end)
    t:Show()
end

local DEFAULT_POS = { point = "BOTTOMRIGHT", x = -24, y = 240 }

local function placeAnchor(pos)
    local a = anchor()
    a:ClearAllPoints()
    a:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", pos.x or DEFAULT_POS.x, pos.y or DEFAULT_POS.y)
end

local function savePos(m)
    local pos = {
        point = "BOTTOMRIGHT",
        x = math.floor(m:GetRight() - UIParent:GetRight() + .5),
        y = math.floor(m:GetBottom() + .5),
    }
    LWFConfig:UpdateProfileConfig("notify.toastPos", pos)
    placeAnchor(pos)
end

local function createMover()
    local m = CreateFrame("Button", "LWFToastMover", UIParent)
    m:SetSize(300, 124)
    m:SetFrameStrata("DIALOG")
    m:SetClampedToScreen(true)
    m:SetMovable(true)
    m:EnableMouse(true)
    m:RegisterForDrag("LeftButton")
    m:RegisterForClicks("RightButtonUp")
    m:Hide()
    LWFSkin:Fill(m, "BACKGROUND", 8, { 0, 0, 0, .35 }, -2)
    LWFSkin:Fill(m, "BORDER", 8, "accent")
    LWFSkin:Fill(m, "ARTWORK", 7, { .125, .125, .141, .88 }, 1)
    LWFSkin:Fill(m, "ARTWORK", 7, "accentSoft", 1)
    local title = LWFSkin:Text(m, "title", "Всплывашки LuwiFriends")
    title:SetPoint("TOP", 0, -22)
    local hint = LWFSkin:Text(m, "sub", "Перетащите мышью. ПКМ или Esc - готово")
    hint:SetPoint("TOP", title, "BOTTOM", 0, -6)
    local done = LWFSkin:Button(m, "Готово", "buttonPrimary", function() m:Hide() end)
    done:SetPoint("BOTTOMRIGHT", -12, 12)
    local reset = LWFSkin:Button(m, "Сброс", "button", function()
        LWFConfig:UpdateProfileConfig("notify.toastPos", nil)
        placeAnchor(DEFAULT_POS)
        m:ClearAllPoints()
        m:SetPoint("BOTTOMRIGHT", anchor(), "BOTTOMRIGHT", 0, 0)
    end)
    reset:SetPoint("RIGHT", done, "LEFT", -8, 0)
    m:SetScript("OnDragStart", m.StartMoving)
    m:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        savePos(self)
    end)
    m:SetScript("OnClick", function(self) self:Hide() end)
    tinsert(UISpecialFrames, m:GetName())
    private.mover = m
    return m
end

function LWFNotify:ToggleMover()
    local m = private.mover or createMover()
    if m:IsShown() then
        m:Hide()
        return
    end
    m:ClearAllPoints()
    m:SetPoint("BOTTOMRIGHT", anchor(), "BOTTOMRIGHT", 0, 0)
    m:Show()
end

function LWFNotify:Example()
    local me = UnitName("player")
    local _, class = UnitClass("player")
    self:Toast({ char = me, title = me, class = class, online = true, zone = GetRealZoneText() })
    C_Timer:After(.5, function()
        self:Toast({ char = me, title = me, class = class, online = false })
    end)
end

local function dataFor(name, status)
    local p = LWFStore:FindByChar(name, LWFStore:Me())
    local c = LWFStore:Char(name)
    return {
        char = name,
        title = p and LWFStore:Title(p) or name,
        class = c.class,
        online = status == "online",
        zone = c.zone,
    }, p
end

local function onPresence(name, status, old)
    if not old or old == status or LWFServer:IsServer(name) then return end
    if status ~= "online" and status ~= "offline" then return end
    if old ~= "online" and status ~= "online" then return end
    local data, p = dataFor(name, status)
    if not p then return end
    if LWFConfig:GetProfileConfig("notify.chat") then
        local who = "|Hplayer:" .. name .. "|h[" .. name .. "]|h" .. (data.title ~= name and (" (" .. data.title .. ")") or "")
        local text = status == "online" and (who .. " входит в игру.") or (who .. " выходит из игры.")
        DEFAULT_CHAT_FRAME:AddMessage("|c" .. LWFSkin:AccentHex() .. "[LuwiFriends]|r " .. text, 1, 1, 0)
    end
    LWFNotify:Toast(data)
    if status == "online" and LWFConfig:GetProfileConfig("notify.sound") then
        pcall(PlaySound, "FriendJoinGame")
    end
end

local function onServerPresence(name, status)
    if not LWFConfig:GetProfileConfig("notify.replaceSirus") then return end
    LWFNotify:Toast((dataFor(name, status)))
end

function LWFNotify:ApplySirusToast()
    if not GetCVar(SIRUS_CVAR) then return end
    local replace = LWFConfig:GetProfileConfig("notify.replaceSirus")
    local saved = LWFConfig:GetGlobalConfig("sirusToastSaved")
    if replace then
        if saved == nil then LWFConfig:UpdateGlobalConfig("sirusToastSaved", GetCVar(SIRUS_CVAR)) end
        SetCVar(SIRUS_CVAR, "0")
    elseif saved ~= nil then
        SetCVar(SIRUS_CVAR, saved)
        LWFConfig:UpdateGlobalConfig("sirusToastSaved", nil)
    end
end

function LWFNotify:Initialize()
    LWFMessageBus.shared:RegisterRepeating("PresenceChanged", onPresence)
    LWFMessageBus.shared:RegisterRepeating("ServerPresenceChanged", onServerPresence)
    LWFMessageBus.shared:RegisterRepeating("ConfigChanged", function(path)
        if path == nil or path == "notify.replaceSirus" then LWFNotify:ApplySirusToast() end
        if path == nil and private.anchor then placeAnchor(LWFConfig:GetProfileConfig("notify.toastPos") or DEFAULT_POS) end
    end)
    self:ApplySirusToast()
end

return LWFNotify
