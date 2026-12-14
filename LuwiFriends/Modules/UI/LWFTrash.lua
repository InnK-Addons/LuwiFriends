---@class LWFTrash
local LWFTrash = LWFLoader:CreateModule("LWFTrash")
local private = LWFTrash.private

---@type LWFSkin
local LWFSkin = LWFLoader:ImportModule("LWFSkin")
---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")
---@type LWFStore
local LWFStore = LWFLoader:ImportModule("LWFStore")
---@type LWFServer
local LWFServer = LWFLoader:ImportModule("LWFServer")
---@type LWFPresence
local LWFPresence = LWFLoader:ImportModule("LWFPresence")
---@type LWFDialog
local LWFDialog = LWFLoader:ImportModule("LWFDialog")
---@type LWFMessageBus
local LWFMessageBus = LWFLoader:ImportModule("LWFMessageBus")

local PAD = 14
local ROW = 46

private.frame = nil
private.rows = {}

local function restore(index)
    local p, entry = LWFStore:Restore(index)
    if not p then
        if entry then LWFDialog:Info("Все персонажи этого друга уже снова в списке.") end
        return
    end
    local full = false
    for _, name in ipairs(entry.server or {}) do
        local ok, err = LWFServer:Add(name)
        if not ok and err == "full" then full = true end
    end
    if full then LWFDialog:Info("Друг вернулся в список, но на сервер не поместился: там 50 из 50.") end
    LWFPresence:CheckNow(p.chars)
end

local function makeRow(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetHeight(ROW)
    r.name = LWFSkin:Text(r, "name")
    r.name:SetPoint("TOPLEFT", 0, -8)
    r.info = LWFSkin:Text(r, "hint")
    r.info:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -3)
    r.info:SetPoint("RIGHT", -2 * LWFSkin:Size("iconButtonW") - 8, 0)
    r.del = LWFSkin:IconButton(r, "del", nil, function() LWFStore:Forget(r.index) end, "Удалить навсегда")
    r.del:SetPoint("RIGHT", 4, 0)
    r.restore = LWFSkin:IconButton(r, "restore", nil, function() restore(r.index) end, "Вернуть в список")
    r.restore:SetPoint("RIGHT", r.del, "LEFT", 0, 0)
    r.sep = LWFSkin:Line(r, "divider")
    r.sep:SetPoint("TOPLEFT")
    r.sep:SetPoint("TOPRIGHT")
    return r
end

local function create()
    local f = CreateFrame("Frame", "LWFTrashFrame", UIParent)
    f:SetWidth(LWFSkin:Size("panelWidth"))
    f:SetFrameStrata("HIGH")
    f:EnableMouse(true)
    f:Hide()
    LWFSkin:Box(f, "window")
    f.title = LWFSkin:Text(f, "title", "Недавно удалённые")
    f.title:SetPoint("TOPLEFT", PAD, -14)
    local close = LWFSkin:IconButton(f, "close", nil, function() f:Hide() end)
    close:SetPoint("TOPRIGHT", -8, -6)
    f.clear = LWFSkin:IconButton(f, "del", nil, function()
        local n = #LWFStore:Trash()
        LWFDialog:Open({
            title = "Очистить недавно удалённые?",
            text = n .. " " .. LWFLib:Plural(n, "друг удалится", "друга удалятся", "друзей удалятся") .. " навсегда, вернуть их будет нельзя.",
            okText = "Очистить",
            danger = true,
            onOk = function() LWFStore:Forget() end,
        })
    end, "Очистить всё")
    f.clear:SetPoint("RIGHT", close, "LEFT", 0, 0)
    f.list = CreateFrame("Frame", nil, f)
    f.list:SetPoint("TOPLEFT", PAD, -40)
    f.list:SetPoint("RIGHT", -PAD, 0)
    f.hint = LWFSkin:Text(f, "hint", "Удалённые друзья хранятся 7 дней. Серверный друг при возврате снова попадёт на сервер, если там есть место.")
    f.hint:SetWidth(LWFSkin:Size("panelWidth") - PAD * 2)
    f.hint:SetSpacing(3)
    f.empty = LWFSkin:Text(f, "faint", "Корзина пуста")
    private.frame = f
    return f
end

function LWFTrash:Refresh()
    local f = private.frame
    if not f or not f:IsShown() then return end
    for _, r in ipairs(private.rows) do r:Hide() end
    local y = 0
    for i, entry in ipairs(LWFStore:Trash()) do
        local r = private.rows[i] or makeRow(f.list)
        private.rows[i] = r
        local p = entry.person
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, y)
        r:SetPoint("RIGHT", 0, 0)
        r.name:SetText(p.title or p.chars[1])
        local rr, gg, bb = LWFLib:ClassColor(LWFStore:Char(p.chars[1]).class)
        r.name:SetTextColor(rr, gg, bb, 1)
        local info = "удалён " .. LWFLib:Ago(entry.at)
        if entry.server then info = info .. " · был серверным" end
        if #p.chars > 1 then info = info .. " · +" .. (#p.chars - 1) end
        r.info:SetText(info)
        r.sep:SetShown(i > 1)
        r.index = i
        r:Show()
        y = y - ROW
    end
    f.empty:ClearAllPoints()
    f.empty:SetPoint("TOPLEFT", f.list, "TOPLEFT", 0, -6)
    f.empty:SetShown(y == 0)
    f.clear:SetShown(y ~= 0)
    if y == 0 then y = -28 end
    f.list:SetHeight(-y)
    f.hint:ClearAllPoints()
    f.hint:SetPoint("TOPLEFT", f.list, "BOTTOMLEFT", 0, -10)
    f:SetHeight(40 - y + 10 + f.hint:GetStringHeight() + PAD)
end

---@param anchor table
function LWFTrash:Toggle(anchor)
    local f = private.frame or create()
    if f:IsShown() then
        f:Hide()
        return
    end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 12, 0)
    f:Show()
    self:Refresh()
end

function LWFTrash:Hide()
    if private.frame then private.frame:Hide() end
end

function LWFTrash:Initialize()
    LWFMessageBus.shared:RegisterRepeating("DataChanged", function() LWFTrash:Refresh() end)
end

return LWFTrash
