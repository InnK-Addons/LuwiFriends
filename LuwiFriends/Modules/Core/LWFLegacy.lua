---@class LWFLegacy
local LWFLegacy = LWFLoader:CreateModule("LWFLegacy")
local private = LWFLegacy.private

---@type LWFSkin
local LWFSkin = LWFLoader:ImportModule("LWFSkin")
---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")

local PAD = 16

---@return boolean
function LWFLegacy:IsLegacy()
    return _G.EditModeManagerFrame == nil
end

function LWFLegacy:Warn()
    DEFAULT_CHAT_FRAME:AddMessage("|c" .. LWFSkin:AccentHex() .. "LuwiFriends|r |cffff4040работает только с Dragonflight UI и не запущен.|r")
end

local function create()
    local f = CreateFrame("Frame", "LWFLegacyFrame", UIParent)
    f:SetWidth(420)
    f:SetPoint("CENTER", 0, 120)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:EnableMouse(true)
    f:Hide()
    LWFSkin:Box(f, "legacy")
    local icon = LWFSkin:Icon(f, "warn", 18, "dangerTitle")
    icon:SetPoint("TOPLEFT", PAD, -14)
    local title = LWFSkin:Text(f, "dangerTitle", "Нужен Dragonflight UI")
    title:SetPoint("LEFT", icon, "RIGHT", 10, 0)
    local text = LWFSkin:Text(f, "paragraph",
        "|c" .. LWFSkin:AccentHex() .. "LuwiFriends|r работает только с интерфейсом Dragonflight UI. Сейчас включён классический интерфейс, поэтому аддон не запущен.\n\n"
        .. "В лаунчере откройте Настройки -> Эксперт -> Канал патчей, выберите «Dragonflight UI», обновите клиент и перезапустите игру.")
    text:SetPoint("TOPLEFT", PAD, -46)
    text:SetWidth(420 - PAD * 2)
    text:SetSpacing(4)
    local closeBtn = LWFSkin:Button(f, "Закрыть", "buttonPrimary", function() f:Hide() end)
    closeBtn:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    local off = LWFSkin:Button(f, "Отключить аддон", "buttonDanger", function()
        DisableAddOn(LWFLib.AddonName)
        f:Hide()
        DEFAULT_CHAT_FRAME:AddMessage("|c" .. LWFSkin:AccentHex() .. "LuwiFriends|r выключен, со следующего входа в игру его не будет.")
    end)
    off:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
    f:SetHeight(46 + text:GetStringHeight() + 20 + LWFSkin:Size("button") + PAD)
    tinsert(UISpecialFrames, f:GetName())
    private.frame = f
    return f
end

function LWFLegacy:ShowWindow()
    local f = private.frame or create()
    f:Show()
end

return LWFLegacy
