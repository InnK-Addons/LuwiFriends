---@class LWFWhoPage
local LWFWhoPage = LWFLoader:CreateModule("LWFWhoPage")
local private = LWFWhoPage.private

---@type LWFSkin
local LWFSkin = LWFLoader:ImportModule("LWFSkin")
---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")
---@type LWFStore
local LWFStore = LWFLoader:ImportModule("LWFStore")
---@type LWFIgnore
local LWFIgnore = LWFLoader:ImportModule("LWFIgnore")
---@type LWFWho
local LWFWho = LWFLoader:ImportModule("LWFWho")
---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFMenu
local LWFMenu = LWFLoader:ImportModule("LWFMenu")
---@type LWFUnitMenu
local LWFUnitMenu = LWFLoader:ImportModule("LWFUnitMenu")
---@type LWFPages
local LWFPages = LWFLoader:ImportModule("LWFPages")
---@type LWFWindow
local LWFWindow = LWFLoader:ImportModule("LWFWindow")

local ROW = 24
local HEAD = 28
local COLUMNS = {
    { id = "zone", text = "Зона" },
    { id = "guild", text = "Гильдия" },
    { id = "cat", text = "Категория" },
    { id = "rating", text = "Рейтинг М+" },
}
local NUMERIC = { level = true, ilvl = true, rating = true, cat = true }

private.P = nil
private.sort = { key = "ilvl", desc = true }

local function column()
    return LWFConfig:GetProfileConfig("who.column") or "zone"
end

local function columnText(id)
    for _, c in ipairs(COLUMNS) do
        if c.id == id then return c.text end
    end
    return id
end

local function cell(e, id)
    if id == "guild" then return e.guild and ("<" .. e.guild .. ">") or "-" end
    if id == "cat" then return e.catName or "-" end
    if id == "rating" then return e.rating > 0 and tostring(e.rating) or "-" end
    return e.zone or "-"
end

local function sortValue(e, key)
    if key == "cat" then return e.cat end
    if key == "guild" then return LWFLib:Lower(e.guild or "") end
    if key == "zone" then return LWFLib:Lower(e.zone or "") end
    if key == "name" then return LWFLib:Lower(e.name) end
    return e[key] or 0
end

local function sorted(list)
    local out = {}
    for i, e in ipairs(list) do out[i] = e end
    local key, desc = private.sort.key, private.sort.desc
    table.sort(out, function(a, b)
        local va, vb = sortValue(a, key), sortValue(b, key)
        if va == vb then return a.name < b.name end
        if desc then return va > vb end
        return va < vb
    end)
    return out
end

local function ilvlColor(v)
    local ok, c = pcall(GetItemLevelColor, v)
    if ok and c and c.GetRGB then return c:GetRGB() end
    return 1, 1, 1
end

local function setSort(key)
    if private.sort.key == key then
        private.sort.desc = not private.sort.desc
    else
        private.sort.key, private.sort.desc = key, NUMERIC[key] and true or false
    end
    LWFWindow:Refresh()
end

local function search(query)
    LWFWhoPage:Search(strtrim(query or ""))
end

local function myLevelRange()
    local l = UnitLevel("player") or 80
    return math.max(1, l - 2) .. "-" .. math.min(80, l + 2)
end

local function rowMenu(e)
    local items = {
        { text = e.name, title = true },
        { text = "Шёпот", icon = "chat", onClick = function() ChatFrame_SendTell(e.name) end },
        { text = "Пригласить в группу", icon = "invite", onClick = function() pcall(InviteUnit, e.name) end },
    }
    LWFUnitMenu:AddForeign(items, e.name, true)
    items[#items + 1] = { separator = true }
    if e.zone and e.zone ~= "" then
        items[#items + 1] = { text = "Искать в зоне «" .. e.zone .. "»", icon = "search", onClick = function() search(e.zone) end }
    end
    if e.guild then
        items[#items + 1] = { text = "Искать гильдию «" .. e.guild .. "»", icon = "search", onClick = function() search('g-"' .. e.guild .. '"') end }
    end
    LWFPages:AddSocial(items, e.name)
    return items
end

local function tooltip(b)
    local e = b.e
    GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
    local r, g, bl = LWFLib:ClassColor(e.class)
    GameTooltip:AddLine(e.name, r, g, bl)
    GameTooltip:AddLine(e.level .. " ур. " .. (e.race or "") .. " " .. (e.className or ""), 1, 1, 1)
    if e.guild then GameTooltip:AddLine("<" .. e.guild .. ">", .5, .85, .55) end
    if e.zone then GameTooltip:AddLine(e.zone, .8, .8, .8) end
    if e.ilvl > 0 then GameTooltip:AddDoubleLine("Уровень предметов", e.ilvl, .7, .7, .7, ilvlColor(e.ilvl)) end
    if e.catName then GameTooltip:AddDoubleLine("Категория", e.catName, .7, .7, .7, 1, 1, 1) end
    if e.rating > 0 then GameTooltip:AddDoubleLine("Рейтинг М+", e.rating, .7, .7, .7, 1, 1, 1) end
    GameTooltip:Show()
end

local function makeRow(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(ROW)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.hl = LWFSkin:Fill(b, "BACKGROUND", 4, "hover")
    b.hl.Hide()
    b.name = LWFSkin:Text(b, "name")
    b.name:SetPoint("LEFT", 8, 0)
    b.mark = LWFSkin:Icon(b, "heart", 10, "accent")
    b.mark:SetPoint("LEFT", b.name, "RIGHT", 4, 0)
    b.level = LWFSkin:Text(b, "level")
    b.level:SetPoint("RIGHT", -178, 0)
    b.level:SetJustifyH("RIGHT")
    b.ilvl = LWFSkin:Text(b, "name")
    b.ilvl:SetPoint("RIGHT", -134, 0)
    b.ilvl:SetJustifyH("RIGHT")
    b.var = LWFSkin:Text(b, "label")
    b.var:SetPoint("LEFT", b, "RIGHT", -114, 0)
    b.var:SetPoint("RIGHT", -6, 0)
    b.var:SetHeight(ROW)
    b:SetScript("OnEnter", function(self)
        self.hl.Show()
        tooltip(self)
    end)
    b:SetScript("OnLeave", function(self)
        self.hl.Hide()
        GameTooltip:Hide()
    end)
    b:SetScript("OnClick", function(self, button)
        if button == "RightButton" then LWFMenu:Open(rowMenu(self.e)) end
    end)
    b:SetScript("OnDoubleClick", function(self) ChatFrame_SendTell(self.e.name) end)
    return b
end

local function paintRow(b, e)
    b.e = e
    b.name:SetText(e.name)
    local r, g, bl = LWFLib:ClassColor(e.class)
    b.name:SetTextColor(r, g, bl, 1)
    b.name:SetWidth(math.min(b.name:GetStringWidth() + 1, 150))
    local ign = LWFIgnore:Find(e.name)
    local fr = not ign and LWFStore:FindByChar(e.name, LWFStore:Me())
    if ign or fr then
        LWFSkin:SetIcon(b.mark, ign and "ignore" or "heart")
        local c = LWFSkin:Color(ign and "ignoredFg" or "accent")
        b.mark:SetVertexColor(c[1], c[2], c[3], 1)
        b.mark:Show()
    else
        b.mark:Hide()
    end
    b.level:SetText(e.level > 0 and e.level or "")
    b.ilvl:SetText(e.ilvl > 0 and e.ilvl or "-")
    b.ilvl:SetTextColor(ilvlColor(e.ilvl))
    b.var:SetText(cell(e, column()))
end

local function headCell(parent, text, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(HEAD - 6)
    b.hl = LWFSkin:Fill(b, "BACKGROUND", 4, "btnHover")
    b.hl.Hide()
    b.text = LWFSkin:Text(b, "label", text)
    b:SetScript("OnEnter", b.hl.Show)
    b:SetScript("OnLeave", b.hl.Hide)
    b:SetScript("OnClick", onClick)
    return b
end

local function columnMenu()
    local items = { { text = "Колонка", title = true } }
    for _, c in ipairs(COLUMNS) do
        items[#items + 1] = { text = c.text, check = c.id == column(), onClick = function()
            LWFConfig:UpdateProfileConfig("who.column", c.id)
            private.sort.key, private.sort.desc = c.id, NUMERIC[c.id] and true or false
            LWFWindow:Refresh()
        end }
    end
    return items
end

local function buildHeader(P, body)
    local h = CreateFrame("Frame", nil, body)
    h:SetPoint("TOPLEFT", 6, -3)
    h:SetPoint("RIGHT", -6, 0)
    h:SetHeight(HEAD - 4)
    local line = LWFSkin:Line(body, "divider", "BORDER")
    line:SetPoint("TOPLEFT", 6, -HEAD)
    line:SetPoint("TOPRIGHT", -6, -HEAD)
    local cols = {}
    cols.name = headCell(h, "Имя", function() setSort("name") end)
    cols.name:SetPoint("LEFT", 2, 0)
    cols.name:SetWidth(60)
    cols.name.text:SetPoint("LEFT", 6, 0)
    cols.level = headCell(h, "Ур.", function() setSort("level") end)
    cols.level:SetPoint("RIGHT", -172, 0)
    cols.level:SetWidth(30)
    cols.level.text:SetPoint("RIGHT", -6, 0)
    cols.ilvl = headCell(h, "iLvl", function() setSort("ilvl") end)
    cols.ilvl:SetPoint("RIGHT", -128, 0)
    cols.ilvl:SetWidth(40)
    cols.ilvl.text:SetPoint("RIGHT", -6, 0)
    local var = CreateFrame("Button", nil, h)
    var:SetHeight(HEAD - 6)
    var:SetPoint("LEFT", h, "RIGHT", -122, 0)
    var:SetPoint("RIGHT", 0, 0)
    LWFSkin:Box(var, "dropdown")
    var.hl = LWFSkin:Fill(var, "OVERLAY", 4, { 1, 1, 1, .04 })
    var.hl.Hide()
    var.text = LWFSkin:Text(var, "label")
    var.text:SetPoint("LEFT", 8, 0)
    LWFSkin:Icon(var, "down", LWFSkin:Size("chevron"), "iconFaint"):SetPoint("RIGHT", -8, 0)
    var:SetScript("OnEnter", var.hl.Show)
    var:SetScript("OnLeave", var.hl.Hide)
    var:SetScript("OnClick", function(self) LWFMenu:Open(columnMenu(), self) end)
    cols.var = var
    P.cols = cols
end

local function field(parent, label, opts)
    local t = LWFSkin:Text(parent, "label", label)
    local box = LWFSkin:Input(parent, opts)
    box:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -4)
    return t, box
end

local function parse(q)
    local f = { word = "", lo = "", hi = "", guild = "" }
    q = q:gsub('g%-"([^"]*)"', function(g) f.guild = g return "" end)
    q = q:gsub("(%d+)%-(%d+)", function(a, b) f.lo, f.hi = a, b return "" end)
    q = q:gsub("^%s*(%d+)%s*$", function(a) f.lo = a return "" end)
    f.word = strtrim((q:gsub("%s+", " ")))
    return f
end

local function compose(f)
    local parts = {}
    if f.lo ~= "" and f.hi ~= "" then
        parts[#parts + 1] = f.lo .. "-" .. f.hi
    elseif f.lo ~= "" or f.hi ~= "" then
        parts[#parts + 1] = f.lo ~= "" and f.lo or f.hi
    end
    if f.word ~= "" then parts[#parts + 1] = f.word end
    if f.guild ~= "" then parts[#parts + 1] = 'g-"' .. f.guild .. '"' end
    return table.concat(parts, " ")
end

local function buildBuilder(P, page)
    local pop = CreateFrame("Frame", nil, page)
    pop:SetSize(280, 228)
    pop:SetPoint("TOPRIGHT", P.box, "BOTTOMRIGHT", 0, -4)
    pop:SetFrameLevel(page:GetFrameLevel() + 30)
    pop:EnableMouse(true)
    LWFSkin:Box(pop, "menu")
    pop:Hide()
    local f, filling = { word = "", lo = "", hi = "", guild = "" }, false
    local function sync()
        if filling then return end
        P.search:SetText(compose(f))
    end
    local function bind(key)
        return function(text)
            f[key] = strtrim(text or "")
            sync()
        end
    end
    local t1, word = field(pop, "Имя или зона", { maxLetters = 40, onChange = bind("word"), onEnter = function() P.find() end })
    t1:SetPoint("TOPLEFT", 14, -14)
    word:SetPoint("RIGHT", -14, 0)
    local t2 = LWFSkin:Text(pop, "label", "Уровень")
    t2:SetPoint("TOPLEFT", word, "BOTTOMLEFT", 0, -10)
    local lo = LWFSkin:Input(pop, { maxLetters = 2, onChange = bind("lo"), onEnter = function() P.find() end })
    lo:SetPoint("TOPLEFT", t2, "BOTTOMLEFT", 0, -4)
    lo:SetWidth(110)
    lo.edit:SetNumeric(true)
    local dash = LWFSkin:Text(pop, "label", "-")
    dash:SetPoint("LEFT", lo, "RIGHT", 10, 0)
    local hi = LWFSkin:Input(pop, { maxLetters = 2, onChange = bind("hi"), onEnter = function() P.find() end })
    hi:SetPoint("LEFT", lo, "RIGHT", 26, 0)
    hi:SetPoint("RIGHT", word, "RIGHT", 0, 0)
    hi.edit:SetNumeric(true)
    local t3, guild = field(pop, "Гильдия (точное название)", { maxLetters = 24, onChange = bind("guild"), onEnter = function() P.find() end })
    t3:SetPoint("TOPLEFT", lo, "BOTTOMLEFT", 0, -10)
    guild:SetPoint("RIGHT", word, "RIGHT", 0, 0)
    local go = LWFSkin:Button(pop, "Найти", "buttonPrimary", function() P.find() end)
    go:SetPoint("BOTTOMRIGHT", -14, 14)
    local reset = LWFSkin:Button(pop, "Сбросить", "button", function()
        P.search:SetText("")
        pop.Fill()
    end)
    reset:SetPoint("RIGHT", go, "LEFT", -8, 0)
    function pop.Fill()
        filling = true
        f = parse(P.search:GetText() or "")
        word.edit:SetText(f.word)
        lo.edit:SetText(f.lo)
        hi.edit:SetText(f.hi)
        guild.edit:SetText(f.guild)
        filling = false
    end
    page:HookScript("OnHide", function() pop:Hide() end)
    P.pop = pop
end

local function buildEmpty(P, body)
    P.empty = LWFSkin:Text(body, "faint", "")
    P.empty:SetPoint("TOP", 0, -70)
    P.empty:SetJustifyH("CENTER")
    local chips = CreateFrame("Frame", nil, body)
    chips:SetSize(10, LWFSkin:Size("button"))
    chips:SetPoint("TOP", P.empty, "BOTTOM", 0, -14)
    local function chip(text, query)
        local b = LWFSkin:Button(chips, text, "button", function() search(query()) end)
        b.query = query
        return b
    end
    P.chips = {
        chip("Моя гильдия", function() local g = GetGuildInfo("player") return g and ('g-"' .. g .. '"') or "" end),
        chip("Моя зона", function() return GetRealZoneText() or "" end),
        chip("Мой уровень ±2", myLevelRange),
    }
    P.chipBox = chips
end

local function layoutChips(P)
    local shown, w = {}, 0
    for _, b in ipairs(P.chips) do
        local ok = b.query() ~= ""
        b:SetShown(ok)
        if ok then
            shown[#shown + 1] = b
            w = w + b:GetWidth()
        end
    end
    w = w + math.max(0, #shown - 1) * 6
    P.chipBox:SetWidth(math.max(w, 10))
    local x = 0
    for _, b in ipairs(shown) do
        b:ClearAllPoints()
        b:SetPoint("LEFT", x, 0)
        x = x + b:GetWidth() + 6
    end
end

---@param page table
function LWFWhoPage:Attach(page)
    local P = { page = page, rows = {}, state = "idle" }
    local box = LWFSkin:Input(page, {
        icon = "search",
        placeholder = "Имя, зона, гильдия или 70-80",
        maxLetters = 60,
        onEnter = function(edit)
            edit:ClearFocus()
            P.find()
        end,
        onEscape = function(edit) edit:ClearFocus() end,
    })
    box:SetPoint("TOPLEFT", 13, -2)
    P.box, P.search = box, box.edit
    local go = LWFSkin:Button(page, "Найти", "buttonPrimary", function() P.find() end)
    go:SetPoint("TOPRIGHT", -13, -2)
    box:SetPoint("RIGHT", go, "LEFT", -8, 0)
    local fb = CreateFrame("Button", nil, box)
    fb:SetSize(22, 20)
    fb:SetPoint("RIGHT", -5, 0)
    local fhl = LWFSkin:Fill(fb, "BACKGROUND", 4, "btnHover")
    fhl.Hide()
    LWFSkin:Icon(fb, "filter", LWFSkin:Size("iconSmall"), "iconFaint"):SetPoint("CENTER")
    fb:SetScript("OnEnter", function(self)
        fhl.Show()
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Конструктор запроса", 1, 1, 1)
        GameTooltip:Show()
    end)
    fb:SetScript("OnLeave", function()
        fhl.Hide()
        GameTooltip:Hide()
    end)
    fb:SetScript("OnClick", function()
        if P.pop:IsShown() then
            P.pop:Hide()
        else
            P.pop.Fill()
            P.pop:Show()
        end
    end)
    box:SetRightPad(22)
    function P.find()
        P.pop:Hide()
        search(P.search:GetText())
    end

    local body = CreateFrame("Frame", nil, page)
    body:SetPoint("TOPLEFT", 0, -(LWFSkin:Size("tools") - LWFSkin:Size("header")))
    body:SetPoint("BOTTOMRIGHT")
    local bg = body:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    local c = LWFSkin:Color("bodyBg")
    bg:SetVertexColor(c[1], c[2], c[3], c[4])
    bg:SetAllPoints()
    local top = LWFSkin:Line(body, "divider", "BORDER")
    top:SetPoint("TOPLEFT")
    top:SetPoint("TOPRIGHT")
    buildHeader(P, body)
    local list = CreateFrame("Frame", nil, body)
    list:SetPoint("TOPLEFT", 0, -HEAD - 2)
    list:SetPoint("BOTTOMRIGHT", 0, 4)
    P.scroll = LWFSkin:Scroll(list)
    buildEmpty(P, body)
    buildBuilder(P, page)
    page:HookScript("OnHide", function() P.search:ClearFocus() end)
    private.P = P
end

---@param query string
---@param list table|nil
function LWFWhoPage:SetResult(query, list)
    local P = private.P
    if not P then return end
    P.query, P.list, P.state, P.fresh = query, list or { total = 0 }, "done", true
    P.search:SetText(query)
    LWFWindow:Refresh()
end

---@param query string
---@param chat boolean|nil
---@param onResult fun(list: table|nil)|nil
function LWFWhoPage:Search(query, chat, onResult)
    local P = private.P
    if P and not chat then
        P.query, P.state = query, "busy"
        P.search:SetText(query)
        LWFWindow:Refresh()
    end
    LWFWho:Search(query, function(list)
        if onResult then
            onResult(list)
        elseif P and P.query == query then
            P.list, P.state, P.fresh = list or { total = 0 }, "done", true
            LWFWindow:Refresh()
        end
    end, chat)
end

---@return string|nil, string|nil
function LWFWhoPage:Refresh()
    local P = private.P
    if not P or not P.page:IsShown() then return nil, nil end
    for _, b in ipairs(P.rows) do b:Hide() end
    local items = P.state == "done" and sorted(P.list) or {}
    local child = P.scroll.child
    local y = -2
    for i, e in ipairs(items) do
        local b = P.rows[i] or makeRow(child)
        P.rows[i] = b
        paintRow(b, e)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", child, "TOPLEFT", 6, y)
        b:SetPoint("RIGHT", child, "RIGHT", -6, 0)
        b:Show()
        y = y - ROW
    end
    child:SetHeight(-y + 6)
    P.scroll.Set(P.fresh and 0 or P.scroll.value)
    P.fresh = nil
    local cols, key = P.cols, private.sort.key
    for id, b in pairs(cols) do
        local on = id == key or (id == "var" and key == column())
        LWFSkin:SetTextColor(b.text, on and "text" or "textLabel")
    end
    cols.var.text:SetText(columnText(column()))
    local idle = P.state == "idle"
    if P.state == "busy" then
        P.empty:SetText(P.query == "" and "Поиск..." or ("Поиск «" .. P.query .. "»..."))
    elseif idle then
        P.empty:SetText("Поиск игроков")
    else
        P.empty:SetText("Никого не нашлось")
    end
    P.empty:SetShown(#items == 0)
    P.chipBox:SetShown(idle)
    if idle then layoutChips(P) end
    if P.state ~= "done" then return "", "" end
    local total = P.list.total or #P.list
    if total > #P.list then
        return "Найдено |cffffffff" .. total .. "|r, показаны первые " .. #P.list, ""
    end
    return "Найдено |cffffffff" .. total .. "|r", ""
end

return LWFWhoPage
