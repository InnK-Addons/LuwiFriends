---@class LWFDebug
local LWFDebug = LWFLoader:CreateModule("LWFDebug")
local private = LWFDebug.private

private.enabled = false
private.entries = {}
private.count = 0
private.first = 1
private.refreshPending = false
private.MAX_ENTRIES = 500
private.frame = nil
private.linePool = {}
private.LINE_HEIGHT = 14
private.VIEWPORT_LINES = 30

local CATEGORY_COLORS = {
    WOW_EVENT   = "FF00BFFF",
    BUS_FIRE    = "FF98FB98",
    UI          = "FF9370DB",
    ERROR       = "FFFF4444",
    SYSTEM      = "FFCCCCCC",
}

local function timestamp()
    return date("%H:%M:%S") .. format(".%03d", (GetTime() % 1) * 1000)
end

---@param index number
---@return table|nil
function private.get(index)
    if index < 1 or index > private.count then return nil end
    return private.entries[((private.first - 1 + index - 1) % private.MAX_ENTRIES) + 1]
end

function private.scheduleRefresh()
    if private.refreshPending then return end
    if not (private.frame and private.frame:IsShown()) then return end

    private.refreshPending = true
    C_Timer:After(0.1, function()
        private.refreshPending = false
        LWFDebug:RefreshView()
    end)
end

---@param category string
---@param message string
function LWFDebug:Log(category, message)
    if not private.enabled then return end

    local max = private.MAX_ENTRIES
    local slot
    if private.count < max then
        private.count = private.count + 1
        slot = ((private.first - 1 + private.count - 1) % max) + 1
    else
        slot = private.first
        private.first = (private.first % max) + 1
    end

    local entry = private.entries[slot]
    if not entry then
        entry = {}
        private.entries[slot] = entry
    end

    entry.time = timestamp()
    entry.category = category
    entry.color = CATEGORY_COLORS[category] or "FFCCCCCC"
    entry.message = message

    private.scheduleRefresh()
end

function LWFDebug:Toggle()
    private.enabled = not private.enabled
    if private.enabled then
        LWF:Print("|cff00ff00[DEBUG]|r Логирование ВКЛЮЧЕНО")
        self:Log("SYSTEM", "Debug logging enabled")
    else
        LWF:Print("|cffff0000[DEBUG]|r Логирование ВЫКЛЮЧЕНО")
    end
end

---@return boolean
function LWFDebug:IsEnabled()
    return private.enabled
end

function LWFDebug:Clear()
    private.count = 0
    private.first = 1
    if private.frame and private.frame:IsShown() then
        self:RefreshView()
    end
end

function LWFDebug:CreateLogWindow()
    if private.frame then return end

    local f = CreateFrame("Frame", "LWFDebugFrame", UIParent)
    f:SetSize(520, 440)
    f:SetPoint("CENTER", UIParent, "CENTER", 200, 0)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    f:SetBackdropColor(0.05, 0.05, 0.08, 0.95)
    f:SetBackdropBorderColor(0.2, 0.2, 0.25, 1)
    f:Hide()

    f:SetScript("OnMouseDown", function(self, button)
        if button == "LeftButton" then self:StartMoving() end
    end)
    f:SetScript("OnMouseUp", function(self)
        self:StopMovingOrSizing()
    end)

    local title = f:CreateFontString(nil, "OVERLAY")
    title:SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
    title:SetPoint("TOPLEFT", 10, -8)
    title:SetText("|cff00bfffLWF Debug Log|r")

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetSize(24, 24)
    closeBtn:SetPoint("TOPRIGHT", -4, -4)
    closeBtn:SetScript("OnClick", function() f:Hide() end)

    local clearBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    clearBtn:SetSize(60, 18)
    clearBtn:SetPoint("TOPRIGHT", closeBtn, "BOTTOMLEFT", -4, 2)
    clearBtn:SetText("Clear")
    clearBtn:SetScript("OnClick", function()
        LWFDebug:Clear()
    end)

    local scroll = CreateFrame("ScrollFrame", "LWFDebugScroll", f, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -30)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)

    local viewport = CreateFrame("Frame", nil, f)
    viewport:SetPoint("TOPLEFT", 8, -30)
    viewport:SetPoint("BOTTOMRIGHT", -28, 8)
    viewport:SetClipsChildren(true)

    private.frame = f
    private.scroll = scroll
    private.viewport = viewport

    scroll:SetScript("OnVerticalScroll", function(_, offset)
        FauxScrollFrame_OnVerticalScroll(scroll, offset, private.LINE_HEIGHT, function()
            LWFDebug:RefreshView()
        end)
    end)

    for i = 1, private.VIEWPORT_LINES + 2 do
        local line = viewport:CreateFontString(nil, "OVERLAY")
        line:SetFont("Fonts\\ARIALN.TTF", 11, "")
        line:SetJustifyH("LEFT")
        line:SetNonSpaceWrap(false)
        line:SetWordWrap(false)
        line:SetHeight(private.LINE_HEIGHT)
        line:SetPoint("TOPLEFT", viewport, "TOPLEFT", 4, -(i - 1) * private.LINE_HEIGHT)
        private.linePool[i] = line
    end
end

function LWFDebug:RefreshView()
    if not private.frame or not private.frame:IsShown() then return end

    local total = private.count
    local viewLines = private.VIEWPORT_LINES

    FauxScrollFrame_Update(private.scroll, total, viewLines, private.LINE_HEIGHT)
    local offset = FauxScrollFrame_GetOffset(private.scroll)

    for i = 1, viewLines + 2 do
        local line = private.linePool[i]
        local e = private.get(offset + i)
        if e then
            line:SetText("|c" .. e.color .. e.time .. " [" .. e.category .. "]|r " .. e.message)
            line:Show()
        else
            line:Hide()
        end
    end
end

function LWFDebug:Show()
    if not private.frame then
        self:CreateLogWindow()
    end
    private.frame:Show()
    self:RefreshView()
end

function LWFDebug:Hide()
    if private.frame then
        private.frame:Hide()
    end
end

---@return boolean
function LWFDebug:IsShown()
    return private.frame and private.frame:IsShown()
end

function LWFDebug:ToggleWindow()
    if self:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end

---@param count number|nil
function LWFDebug:DumpToChat(count)
    count = count or 20
    local total = private.count
    local start = math.max(1, total - count + 1)
    LWF:Print("|cff00bfff[DEBUG DUMP]|r Последние " .. math.min(count, total) .. " записей:")
    for i = start, total do
        local e = private.get(i)
        if e then
            LWF:Print("  |c" .. e.color .. e.time .. " [" .. e.category .. "]|r " .. e.message)
        end
    end
end

---@param bus LWFMessageBusInstance
function LWFDebug:HookMessageBus(bus)
    local originalFire = bus.Fire
    bus.Fire = function(self, eventName, ...)
        LWFDebug:Log("BUS_FIRE", eventName)
        return originalFire(self, eventName, ...)
    end
end
