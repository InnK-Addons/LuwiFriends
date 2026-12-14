---@class LWFMenu
local LWFMenu = LWFLoader:CreateModule("LWFMenu")
local private = LWFMenu.private

---@type LWFSkin
local LWFSkin = LWFLoader:ImportModule("LWFSkin")

---@class LWFMenuItem
---@field text string|nil
---@field icon string|nil
---@field right string|nil
---@field check boolean|nil
---@field danger boolean|nil
---@field disabled boolean|nil
---@field title boolean|nil
---@field separator boolean|nil
---@field sub LWFMenuItem[]|nil
---@field onClick function|nil

private.levels = {}
private.catcher = nil

local PAD = 5

local function closeFrom(level)
    for i = level, #private.levels do
        local m = private.levels[i]
        if m then m:Hide() end
    end
end

local function ensureCatcher()
    if private.catcher then return private.catcher end
    local c = CreateFrame("Button", "LWFMenuCatcher", UIParent)
    c:SetAllPoints(UIParent)
    c:SetFrameStrata("FULLSCREEN_DIALOG")
    c:SetFrameLevel(1)
    c:RegisterForClicks("AnyUp")
    c:SetScript("OnClick", function() LWFMenu:Close() end)
    c:Hide()
    private.catcher = c
    return c
end

local function makeLevel(level)
    local m = CreateFrame("Frame", "LWFMenuLevel" .. level, UIParent)
    m:SetFrameStrata("FULLSCREEN_DIALOG")
    m:SetFrameLevel(10 + level * 5)
    m:SetClampedToScreen(true)
    m:EnableMouse(true)
    m:Hide()
    LWFSkin:Box(m, "menu")
    m.items = {}
    m.seps = {}
    m.level = level
    m:SetScript("OnHide", function()
        if level == 1 then
            closeFrom(2)
            if private.catcher then private.catcher:Hide() end
        end
    end)
    if level == 1 then tinsert(UISpecialFrames, m:GetName()) end
    private.levels[level] = m
    return m
end

local function makeItem(m)
    local b = CreateFrame("Button", nil, m)
    b:SetHeight(LWFSkin:Size("menuItem"))
    b.hl = LWFSkin:Fill(b, "BACKGROUND", LWFSkin:Get().radius.button, "btnHover")
    b.hl.Hide()
    b.icon = LWFSkin:Icon(b, "check", LWFSkin:Size("icon"), "icon")
    b.icon:SetPoint("LEFT", 10, 0)
    b.dot = LWFSkin:Dot(b, 9)
    b.dot:SetPoint("CENTER", b, "LEFT", 17, 0)
    b.text = LWFSkin:Text(b, "menu")
    b.text:SetPoint("LEFT", 34, 0)
    b.right = LWFSkin:Text(b, "menuRight")
    b.right:SetPoint("RIGHT", -10, 0)
    b.chev = LWFSkin:Icon(b, "right", LWFSkin:Size("chevron"), "iconFaint")
    b.chev:SetPoint("RIGHT", -10, 0)
    b.mark = LWFSkin:Icon(b, "check", LWFSkin:Size("icon"), "accent")
    b.mark:SetPoint("RIGHT", -10, 0)
    b:SetScript("OnEnter", function(self)
        if self.item.title or self.item.disabled then return end
        self.hl.Show()
        closeFrom(m.level + 1)
        if self.item.sub then LWFMenu:OpenLevel(m.level + 1, self.item.sub, self) end
    end)
    b:SetScript("OnLeave", function(self) self.hl.Hide() end)
    b:SetScript("OnClick", function(self)
        local item = self.item
        if item.title or item.disabled or item.sub then return end
        LWFMenu:Close()
        if item.onClick then
            local ok, err = pcall(item.onClick)
            if not ok then geterrorhandler()(err) end
        end
    end)
    return b
end

---@param level number
---@param items LWFMenuItem[]
---@param anchor table|nil
---@param below table|nil
---@param above table|nil
function LWFMenu:OpenLevel(level, items, anchor, below, above)
    local m = private.levels[level] or makeLevel(level)
    for _, b in ipairs(m.items) do b:Hide() end
    for _, s in ipairs(m.seps) do s:Hide() end
    local y, nItem, nSep, width = -PAD, 0, 0, LWFSkin:Size("menuWidth")
    if below then width = math.max(below:GetWidth() + 2 * PAD - 4, 160) end
    local itemH = LWFSkin:Size("menuItem")
    for _, item in ipairs(items) do
        if item.separator then
            nSep = nSep + 1
            local s = m.seps[nSep]
            if not s then
                s = LWFSkin:Line(m, "divider")
                m.seps[nSep] = s
            end
            s:ClearAllPoints()
            s:SetPoint("TOPLEFT", 11, y - 4)
            s:SetPoint("TOPRIGHT", -11, y - 4)
            s:Show()
            y = y - 9
        else
            nItem = nItem + 1
            local b = m.items[nItem]
            if not b then
                b = makeItem(m)
                m.items[nItem] = b
            end
            b.item = item
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", PAD, y)
            b:SetPoint("RIGHT", -PAD, 0)
            b.hl.Hide()
            b.text:SetText(item.text or "")
            if item.title then
                LWFSkin:SetTextColor(b.text, "accent")
                b.text:SetPoint("LEFT", 10, 0)
            else
                LWFSkin:SetTextColor(b.text, item.danger and "danger" or (item.disabled and "textFaint" or "text"))
                b.text:SetPoint("LEFT", (item.icon or item.status) and 34 or 12, 0)
            end
            if item.status then b.dot:SetStatus(item.status, "menuBg") end
            b.dot:SetShown(item.status ~= nil)
            if item.icon then
                LWFSkin:SetIcon(b.icon, item.icon)
                local c = LWFSkin:Color(item.danger and "danger" or "icon")
                b.icon:SetVertexColor(c[1], c[2], c[3], item.disabled and .35 or .8)
                b.icon:Show()
            else
                b.icon:Hide()
            end
            b.right:SetText(item.right or "")
            b.right:SetShown(item.right ~= nil and not item.sub and not item.check)
            b.chev:SetShown(item.sub ~= nil)
            b.mark:SetShown(item.check and true or false)
            local left = item.title and 10 or ((item.icon or item.status) and 34 or 12)
            local right = (item.sub or item.check) and 42 or (item.right and (b.right:GetStringWidth() + 26) or 14)
            width = math.max(width, math.ceil(left + b.text:GetStringWidth() + right + 2 * PAD))
            b:Show()
            y = y - itemH
        end
    end
    m:SetSize(width, -y + PAD)
    m:ClearAllPoints()
    if anchor then
        m:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 6, PAD)
    elseif below then
        m:SetPoint("TOPLEFT", below, "BOTTOMLEFT", -PAD + 2, -2)
    elseif above then
        m:SetPoint("BOTTOMLEFT", above, "TOPLEFT", -PAD + 2, 4)
    else
        local scale = UIParent:GetEffectiveScale()
        local x, cy = GetCursorPosition()
        m:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale + 2, cy / scale - 2)
    end
    m:Show()
end

---@param items LWFMenuItem[]
---@param below table|nil
---@param above table|nil
function LWFMenu:Open(items, below, above)
    self:Close()
    ensureCatcher():Show()
    self:OpenLevel(1, items, nil, below, above)
end

function LWFMenu:Close()
    closeFrom(1)
    if private.catcher then private.catcher:Hide() end
end

return LWFMenu
