---@class LWFPages
local LWFPages = LWFLoader:CreateModule("LWFPages")
local private = LWFPages.private

---@type LWFSkin
local LWFSkin = LWFLoader:ImportModule("LWFSkin")
---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")
---@type LWFStore
local LWFStore = LWFLoader:ImportModule("LWFStore")
---@type LWFIgnore
local LWFIgnore = LWFLoader:ImportModule("LWFIgnore")
---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFMenu
local LWFMenu = LWFLoader:ImportModule("LWFMenu")
---@type LWFDialog
local LWFDialog = LWFLoader:ImportModule("LWFDialog")
---@type LWFUnitMenu
local LWFUnitMenu = LWFLoader:ImportModule("LWFUnitMenu")
---@type LWFWindow
local LWFWindow = LWFLoader:ImportModule("LWFWindow")

local NAME_MAX = 12

private.pages = {}
private.collapsed = {}

local function whisper(name) ChatFrame_SendTell(name) end

local function friendOf(name)
    return LWFStore:FindByChar(name, LWFStore:Me())
end

---@return boolean
function LWFPages:InGroup()
    return GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0
end

local function roster()
    local list = {}
    local raid = GetNumRaidMembers()
    if raid > 0 then
        for i = 1, raid do
            local name, rank, sub, level, _, class, zone, online, dead = GetRaidRosterInfo(i)
            if name then
                list[#list + 1] = { name = name, rank = rank, group = sub, level = level, class = class, zone = zone, online = online, dead = dead }
            end
        end
        return list, true
    end
    local units = { "player" }
    for i = 1, GetNumPartyMembers() do units[#units + 1] = "party" .. i end
    for _, u in ipairs(units) do
        local name = UnitName(u)
        if name then
            local c = LWFStore:Data().chars[name]
            list[#list + 1] = {
                name = name,
                rank = UnitIsPartyLeader(u) and 2 or 0,
                group = 1,
                level = UnitLevel(u),
                class = select(2, UnitClass(u)),
                zone = u == "player" and GetRealZoneText() or (c and c.status == "online" and c.zone or nil),
                online = UnitIsConnected(u),
                dead = UnitIsDeadOrGhost(u),
            }
        end
    end
    return list, false
end

function LWFPages:OpenIgnoreAdd(name)
    LWFDialog:Open({
        title = "В чёрный список",
        width = 340,
        fields = {
            { key = "name", label = "Имя персонажа", value = name or "", placeholder = "Имя на этом реалме", maxLetters = NAME_MAX },
            { key = "note", label = "Причина", placeholder = "видна только вам", maxLetters = 48 },
            { key = "scope", type = "choice", label = "Где действует", value = LWFConfig:GetProfileConfig("general.newScope"),
                options = { { value = "char", text = "Этому персонажу" }, { value = "global", text = "Всем моим" } } },
        },
        okText = "Добавить",
        onOk = function(v)
            local n = LWFLib:NormalizeName(v.name)
            local bad = LWFLib:NameError(n)
            if bad then
                LWFDialog:Info(bad)
                return false
            end
            local _, err = LWFIgnore:Add(n, { scope = v.scope, note = v.note })
            if err == "self" then
                LWFDialog:Info("Себя добавить нельзя.")
                return false
            elseif err == "exists" then
                LWFDialog:Info(n .. " уже в чёрном списке.")
                return false
            elseif err == "full" then
                LWF:Print("серверный ЧС полон - " .. n .. " добавлен в ЧС LuwiFriends.")
            end
        end,
    })
end

local function ignoreItem(name)
    local e = LWFIgnore:Find(name)
    if e then
        return { text = "Убрать из ЧС", icon = "ignore", onClick = function() LWFIgnore:Remove(e) end }
    end
    return { text = "В чёрный список", icon = "ignore", onClick = function() LWFPages:OpenIgnoreAdd(name) end }
end

---@param items LWFMenuItem[]
---@param name string
function LWFPages:AddSocial(items, name)
    items[#items + 1] = { separator = true }
    if friendOf(name) then
        items[#items + 1] = { text = "Показать в друзьях", icon = "people", onClick = function() LWFWindow:ShowFriend(name) end }
    else
        items[#items + 1] = { text = "Добавить в друзья", icon = "add", onClick = function() LWFWindow:OpenAdd(name) end }
    end
    items[#items + 1] = ignoreItem(name)
end

local function memberMenu(m)
    local items = {
        { text = m.name, title = true },
        { text = "Шёпот", icon = "chat", onClick = function() whisper(m.name) end },
        { text = "Кто", icon = "who", onClick = function() LWFWindow:Who(m.name) end },
    }
    LWFUnitMenu:AddForeign(items, m.name, m.online and true or false)
    LWFPages:AddSocial(items, m.name)
    return items
end

local function entryMenu(e)
    return {
        { text = e.name, title = true },
        { text = "Причина...", icon = "note", onClick = function()
            LWFDialog:Open({
                title = "Причина: " .. e.name,
                fields = { { key = "note", value = e.note or "", placeholder = "видна только вам", maxLetters = 48 } },
                okText = "Сохранить",
                onOk = function(v) LWFIgnore:SetNote(e, v.note) end,
            })
        end },
        { text = "Кто", icon = "who", onClick = function() LWFWindow:Who(e.name) end },
        { text = "На всех моих персонажах", icon = "globe", check = e.owner == nil, onClick = function() LWFIgnore:SetGlobal(e, e.owner ~= nil) end },
        { separator = true },
        { text = "Убрать из ЧС", icon = "del", danger = true, onClick = function() LWFIgnore:Remove(e) end },
    }
end

local function headRow(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(LWFSkin:Size("group"))
    b.chev = LWFSkin:Icon(b, "down", LWFSkin:Size("chevron"), { 1, 1, 1, .75 })
    b.chev:SetPoint("LEFT", 8, -3)
    b.name = LWFSkin:Text(b, "group")
    b.name:SetPoint("LEFT", 23, -3)
    b.count = LWFSkin:Text(b, "count")
    b.count:SetPoint("LEFT", b.name, "RIGHT", 5, 0)
    b:SetScript("OnClick", function(self)
        if self.key and private.search[self.kind] == "" then
            private.collapsed[self.key] = not private.collapsed[self.key]
            LWFPages:Refresh(self.kind)
        end
    end)
    return b
end

local function row(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(LWFSkin:Size("row"))
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.hl = LWFSkin:Fill(b, "BACKGROUND", LWFSkin:Get().radius.row, "hover")
    b.hl.Hide()
    b.dot = LWFSkin:Dot(b, LWFSkin:Size("dot"))
    b.dot:SetPoint("CENTER", b, "LEFT", 12, 0)
    b.name = LWFSkin:Text(b, "name")
    b.level = LWFSkin:Text(b, "level")
    b.level:SetPoint("BOTTOMLEFT", b.name, "BOTTOMRIGHT", 4, 1)
    b.tag = LWFSkin:Pill(b, "", "ignoredBg", "ignoredFg")
    b.line = LWFSkin:Text(b, "sub")
    b.line:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -4)
    b.line:SetPoint("RIGHT", -48, 0)
    b.line:SetHeight(16)
    b.icons = {}
    b:SetScript("OnEnter", function(self) self.hl.Show() end)
    b:SetScript("OnLeave", function(self) self.hl.Hide() end)
    b:SetScript("OnClick", function(self, button)
        if button == "RightButton" and self.menu then LWFMenu:Open(self.menu(self.data)) end
    end)
    b:SetScript("OnDoubleClick", function(self) if self.kind == "raid" then whisper(self.data.name) end end)
    return b
end

local function setIcons(b, list)
    for _, t in ipairs(b.icons) do t:Hide() end
    local x = -8
    for i, it in ipairs(list) do
        local t = b.icons[i]
        if not t then
            t = LWFSkin:Icon(b, it[1], LWFSkin:Size("iconSmall"), "iconSub")
            b.icons[i] = t
        end
        LWFSkin:SetIcon(t, it[1])
        local c = LWFSkin:Color(it[2] or "iconSub")
        t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        t:ClearAllPoints()
        t:SetPoint("RIGHT", x, 0)
        t:Show()
        x = x - 16
    end
end

local function setTag(b, text, bg, fg)
    if not text then
        b.tag:Hide()
        return
    end
    b.tag.text:SetText(text)
    LWFSkin:SetTextColor(b.tag.text, fg)
    b.tag.bg.SetColor(bg)
    b.tag:SetWidth(math.floor(b.tag.text:GetStringWidth() + 12.5))
    b.tag:ClearAllPoints()
    b.tag:SetPoint("LEFT", b.level, "RIGHT", 6, 0)
    b.tag:Show()
end

local function paintName(b, name, class, dim)
    b.name:SetText(name)
    if dim then
        LWFSkin:SetTextColor(b.name, "textDim")
    else
        local r, g, bl = LWFLib:ClassColor(class)
        b.name:SetTextColor(r, g, bl, 1)
    end
end

local function raidItems(q)
    local list, isRaid = roster()
    local me = LWFStore:Me()
    local groups, online, friends, ignored = {}, 0, 0, 0
    for _, m in ipairs(list) do
        if m.online then online = online + 1 end
        if m.name ~= me and friendOf(m.name) then friends = friends + 1 end
        if LWFIgnore:Find(m.name) then ignored = ignored + 1 end
        if q == "" or LWFLib:Lower(m.name):find(q, 1, true) or (m.zone and LWFLib:Lower(m.zone):find(q, 1, true)) then
            groups[m.group] = groups[m.group] or {}
            table.insert(groups[m.group], m)
        end
    end
    local items = {}
    for g = 1, 8 do
        local ms = groups[g]
        if ms then
            local key = "g" .. g
            local collapsed = q == "" and private.collapsed[key]
            items[#items + 1] = { head = true, key = key, name = isRaid and ("Группа " .. g) or "Группа", count = #ms .. "/5", collapsed = collapsed }
            if not collapsed then
                for _, m in ipairs(ms) do items[#items + 1] = { member = m } end
            end
        end
    end
    local foot = { "В сети |cffffffff" .. online .. "|r из " .. #list,
        "Друзей |cffffffff" .. friends .. "|r" .. (ignored > 0 and (" · из ЧС |cffff8f84" .. ignored .. "|r") or "") }
    return items, foot, #list
end

local function paintMember(b, m)
    local me = LWFStore:Me()
    b.dot:SetShown(true)
    b.dot:SetOnline(m.online and not m.dead)
    b.name:ClearAllPoints()
    b.name:SetPoint("TOPLEFT", 26, -6)
    paintName(b, m.name, m.class, not m.online)
    b.level:SetText(m.level and m.level > 0 and tostring(m.level) or "")
    if LWFIgnore:Find(m.name) then
        setTag(b, "в ЧС", "ignoredBg", "ignoredFg")
    elseif m.name == me then
        setTag(b, "вы", "accentSoft", "accent")
    else
        setTag(b)
    end
    local line
    if not m.online then
        line = "не в сети"
    elseif m.dead then
        line = "мёртв" .. (m.zone and (" · " .. m.zone) or "")
    else
        line = m.zone or "в сети"
    end
    b.line:SetText(line)
    local icons = {}
    if m.name ~= me and friendOf(m.name) then icons[#icons + 1] = { "heart", "accent" } end
    if m.rank == 2 then icons[#icons + 1] = { "star", "lead" } elseif m.rank == 1 then icons[#icons + 1] = { "starO", "lead" } end
    setIcons(b, icons)
    b.data, b.kind = m, "raid"
    b.menu = m.name ~= me and memberMenu or nil
end

local function ignoreItems(q)
    local server, own = {}, {}
    local all = LWFIgnore:List()
    for _, e in ipairs(all) do
        if q == "" or LWFLib:Lower(e.name):find(q, 1, true) or (e.note and LWFLib:Lower(e.note):find(q, 1, true)) then
            table.insert(LWFIgnore:IsServer(e.name) and server or own, e)
        end
    end
    local function byAdded(a, b) return (a.added or 0) > (b.added or 0) end
    table.sort(server, byAdded)
    table.sort(own, byAdded)
    local n, max = LWFIgnore:Count()
    local items = {}
    local function section(key, name, count, list)
        if #list == 0 then return end
        local collapsed = q == "" and private.collapsed[key]
        items[#items + 1] = { head = true, key = key, name = name, count = count, collapsed = collapsed }
        if not collapsed then
            for _, e in ipairs(list) do items[#items + 1] = { entry = e } end
        end
    end
    section("server", "На сервере", n .. "/" .. max, server)
    section("own", "Только в LuwiFriends", tostring(#own), own)
    return items, { "Серверный ЧС |cffffffff" .. n .. "|r/" .. max, "Всего |cffffffff" .. #all .. "|r" }, #all
end

local function paintEntry(b, e)
    b.dot:SetShown(false)
    b.name:ClearAllPoints()
    b.name:SetPoint("TOPLEFT", 12, -6)
    local c = LWFStore:Data().chars[e.name]
    paintName(b, e.name, c and c.class, c == nil or c.class == nil)
    b.level:SetText("")
    setTag(b)
    b.line:SetText((e.note and ("|cff8a8a8f" .. e.note .. "|r · ") or "") .. "добавлен " .. LWFLib:Ago(e.added))
    local icons = {}
    if e.owner == nil then icons[#icons + 1] = { "globe" } end
    if LWFIgnore:IsServer(e.name) then icons[#icons + 1] = { "server" } end
    setIcons(b, icons)
    b.data, b.kind = e, "ignore"
    b.menu = entryMenu
end

private.search = { raid = "", ignore = "" }
local EMPTY = {
    raid = { "Никого не нашлось", "" },
    ignore = { "Никого не нашлось", "Чёрный список пуст. Добавить - кнопкой +\nили «Игнорировать» в меню игрока" },
}
local PLACEHOLDER = { raid = "Имя или зона", ignore = "Имя или причина" }

---@param kind string
---@param page table
function LWFPages:Attach(kind, page)
    local P = { kind = kind, page = page, heads = {}, rows = {} }
    local sb = LWFSkin:Input(page, {
        icon = "search",
        placeholder = PLACEHOLDER[kind],
        maxLetters = 40,
        onChange = function(text)
            private.search[kind] = LWFLib:Lower(text)
            LWFPages:Refresh(kind)
        end,
        onEscape = function(edit)
            edit:SetText("")
            edit:ClearFocus()
        end,
    })
    sb:SetPoint("TOPLEFT", 13, -2)
    sb:SetPoint("RIGHT", -13, 0)
    P.search = sb.edit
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
    P.scroll = LWFSkin:Scroll(body)
    P.empty = LWFSkin:Text(body, "faint", "")
    P.empty:SetPoint("TOP", 0, -40)
    P.empty:SetJustifyH("CENTER")
    P.empty:SetSpacing(4)
    page:HookScript("OnHide", function() P.search:ClearFocus() end)
    private.pages[kind] = P
end

---@param kind string
---@return number
function LWFPages:Count(kind)
    if kind == "raid" then return math.max(GetNumRaidMembers(), GetNumPartyMembers() > 0 and GetNumPartyMembers() + 1 or 0) end
    return #LWFIgnore:List()
end

---@param kind string
---@return string|nil, string|nil
function LWFPages:Refresh(kind)
    local P = private.pages[kind]
    if not P or not P.page:IsShown() then return nil, nil end
    local q = private.search[kind]
    local items, foot, total
    if kind == "raid" then items, foot, total = raidItems(q) else items, foot, total = ignoreItems(q) end
    for _, b in ipairs(P.heads) do b:Hide() end
    for _, b in ipairs(P.rows) do b:Hide() end
    local child = P.scroll.child
    local nh, nr, y = 0, 0, -6
    for _, it in ipairs(items) do
        local b
        if it.head then
            nh = nh + 1
            b = P.heads[nh] or headRow(child)
            P.heads[nh] = b
            b.key, b.kind = it.key, kind
            b.name:SetText(it.name)
            b.count:SetText(it.count)
            LWFSkin:SetIcon(b.chev, it.collapsed and "right" or "down")
        else
            nr = nr + 1
            b = P.rows[nr] or row(child)
            P.rows[nr] = b
            if it.member then paintMember(b, it.member) else paintEntry(b, it.entry) end
        end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", child, "TOPLEFT", 6, y)
        b:SetPoint("RIGHT", child, "RIGHT", -6, 0)
        b:Show()
        y = y - b:GetHeight()
    end
    child:SetHeight(-y + 8)
    P.empty:SetShown(#items == 0)
    P.empty:SetText(EMPTY[kind][(total == 0 and EMPTY[kind][2] ~= "") and 2 or 1])
    P.scroll.Set(P.scroll.value)
    return foot[1], foot[2]
end

---@param kind string
function LWFPages:ClearSearch(kind)
    local P = private.pages[kind]
    if P then P.search:SetText("") end
end

return LWFPages
