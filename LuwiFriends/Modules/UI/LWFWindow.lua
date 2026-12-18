---@class LWFWindow
local LWFWindow = LWFLoader:CreateModule("LWFWindow")
local private = LWFWindow.private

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
---@type LWFWho
local LWFWho = LWFLoader:ImportModule("LWFWho")
---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFMessageBus
local LWFMessageBus = LWFLoader:ImportModule("LWFMessageBus")
---@type LWFMenu
local LWFMenu = LWFLoader:ImportModule("LWFMenu")
---@type LWFDialog
local LWFDialog = LWFLoader:ImportModule("LWFDialog")
---@type LWFTrash
local LWFTrash = LWFLoader:ImportModule("LWFTrash")
---@type LWFFriendsHook
local LWFFriendsHook = LWFLoader:ImportModule("LWFFriendsHook")
---@type LWFSettings
local LWFSettings = LWFLoader:ImportModule("LWFSettings")
---@type LWFUnitMenu
local LWFUnitMenu = LWFLoader:ImportModule("LWFUnitMenu")
---@type LWFPages
local LWFPages = LWFLoader:ImportModule("LWFPages")
---@type LWFWhoPage
local LWFWhoPage = LWFLoader:ImportModule("LWFWhoPage")

local LONG_AWAY = 60 * 86400
local NONE = 0
local NEVER_SEEN = "не в сети, либо не существует"
local NAME_MAX = 12
local STATUS_ORDER = { "online", "away", "dnd", "invisible" }
local STATUS_TEXT = { online = "В сети", away = "Отсутствует", dnd = "Не беспокоить", invisible = "Невидимый" }

private.frame = nil
private.viewer = nil
private.search = ""
private.selected = nil
private.pools = { group = {}, person = {}, alt = {} }
private.scroll = 0
private.pending = false
private.tab = "friends"

local TABS = {
    { id = "friends", text = "Друзья", icon = "people" },
    { id = "raid", text = "Рейд", icon = "raid" },
    { id = "ignore", text = "ЧС", icon = "ignore" },
    { id = "who", text = "Кто", icon = "search" },
}
local RAIL = 44
local NAV = 34

local function me()
    return LWFStore:Me()
end

local function isMine()
    return private.viewer == me()
end

local function charStatus(c)
    if isMine() then return LWFPresence:Status(c) end
    return LWFStore:Char(c).status
end

local function personView(p, snapSet)
    local onlineChar, lastSeen, server = nil, nil, false
    for _, c in ipairs(p.chars) do
        if not onlineChar and charStatus(c) == "online" then onlineChar = c end
        local ls = LWFStore:Char(c).lastSeen
        if ls and (not lastSeen or ls > lastSeen) then lastSeen = ls end
        if isMine() then
            if LWFServer:IsServer(c) then server = true end
        elseif snapSet and snapSet[c] then
            server = true
        end
    end
    local longAway = not onlineChar and lastSeen ~= nil and time() - lastSeen > LONG_AWAY
    return {
        p = p,
        online = onlineChar ~= nil,
        char = onlineChar or p.chars[1],
        lastSeen = lastSeen,
        server = server,
        longAway = longAway,
        dim = longAway,
        title = LWFStore:Title(p),
    }
end

local function matches(v, q)
    if q == "" then return true end
    if LWFLib:Lower(v.title):find(q, 1, true) then return true end
    if v.p.note and LWFLib:Lower(v.p.note):find(q, 1, true) then return true end
    for _, c in ipairs(v.p.chars) do
        if LWFLib:Lower(c):find(q, 1, true) then return true end
    end
    return false
end

local function rank(v)
    if v.online then return 0 end
    if v.dim then return 2 end
    return 1
end

local function sorter(a, b)
    local ra, rb = rank(a), rank(b)
    if ra ~= rb then return ra < rb end
    if ra == 1 and (a.lastSeen or 0) ~= (b.lastSeen or 0) then return (a.lastSeen or 0) > (b.lastSeen or 0) end
    return LWFLib:Lower(a.title) < LWFLib:Lower(b.title)
end

local function build()
    local viewer = private.viewer
    local snapSet
    local views = {}
    if not isMine() then
        snapSet = {}
        local snap = LWFStore:Snapshot(viewer)
        for _, s in ipairs(snap and snap.list or {}) do snapSet[s.name] = s end
    end
    for _, p in ipairs(LWFStore:People(viewer)) do views[#views + 1] = personView(p, snapSet) end
    if snapSet then
        for name, s in pairs(snapSet) do
            if not LWFStore:FindByChar(name, viewer) then
                local pseudo = { id = "s:" .. name, chars = { name }, note = s.note ~= "" and s.note or nil, pseudo = true }
                views[#views + 1] = personView(pseudo, snapSet)
            end
        end
    end
    local q = LWFLib:Lower(private.search or "")
    local buckets, online, total = {}, 0, 0
    local filter = private.filter
    local counts = { all = #views, server = 0 }
    for _, v in ipairs(views) do
        if v.server then counts.server = counts.server + 1 end
    end
    counts.own = counts.all - counts.server
    private.counts = counts
    for _, v in ipairs(views) do
        if not filter or (filter == "server") == v.server then
            total = total + 1
            if v.online then online = online + 1 end
            if matches(v, q) then
                local g = v.p.group and LWFStore:Data().groups[v.p.group] and v.p.group or NONE
                buckets[g] = buckets[g] or {}
                table.insert(buckets[g], v)
            end
        end
    end
    local items = {}
    local function addGroup(id, name)
        local list = buckets[id] or {}
        if #list == 0 and (q ~= "" or filter) then return end
        table.sort(list, sorter)
        local on = 0
        for _, v in ipairs(list) do if v.online then on = on + 1 end end
        local collapsed = q == "" and LWFStore:IsGroupCollapsed(id ~= NONE and id or nil)
        items[#items + 1] = { type = "group", id = id, name = name, online = on, total = #list, collapsed = collapsed }
        if collapsed then return end
        for _, v in ipairs(list) do
            items[#items + 1] = { type = "person", v = v }
            if v.p.expanded and #v.p.chars > 1 then
                for i, c in ipairs(v.p.chars) do
                    items[#items + 1] = { type = "alt", v = v, char = c, last = i == #v.p.chars }
                end
            end
        end
    end
    for _, g in ipairs(LWFStore:Groups()) do addGroup(g.id, g.name) end
    if (buckets[NONE] and #buckets[NONE] > 0) or #LWFStore:Groups() == 0 then addGroup(NONE, "Без группы") end
    return items, online, total
end

local function whisper(name) ChatFrame_SendTell(name) end
local function invite(name) pcall(InviteUnit, name) end

function LWFWindow:OpenAdd(name)
    local groups = { { value = NONE, text = "Без группы" } }
    for _, g in ipairs(LWFStore:Groups()) do groups[#groups + 1] = { value = g.id, text = g.name } end
    LWFDialog:Open({
        title = "Добавить друга",
        width = 340,
        fields = {
            { key = "name", label = "Имя персонажа", value = name or "", placeholder = "Имя на этом реалме", maxLetters = NAME_MAX },
            { key = "group", type = "select", label = "Группа", options = groups, value = NONE },
            { key = "scope", type = "choice", label = "Друг виден", value = LWFConfig:GetProfileConfig("general.newScope"),
                options = { { value = "char", text = "Этому персонажу" }, { value = "global", text = "Всем моим" } } },
            { key = "note", label = "Заметка", placeholder = "необязательно" },
        },
        okText = "Добавить",
        onOk = function(v)
            local bad = LWFLib:NameError(LWFLib:NormalizeName(v.name))
            if bad then
                LWFDialog:Info(bad)
                return false
            end
            local p, err = LWFStore:Add(v.name, { scope = v.scope, group = v.group ~= NONE and v.group or nil, note = v.note })
            if err == "self" then
                LWFDialog:Info("Себя добавить нельзя.")
                return false
            elseif err == "exists" then
                LWFDialog:Info(LWFLib:NormalizeName(v.name) .. " уже есть в списке.")
                return false
            end
            if p then LWFPresence:CheckNow({ p.chars[1] }) end
        end,
    })
end

local function newGroupDialog(onCreated)
    LWFDialog:Open({
        title = "Новая группа",
        fields = { { key = "name", label = "Название", placeholder = "Например, Рейд", maxLetters = LWFStore.GROUP_NAME_MAX } },
        okText = "Создать",
        onOk = function(v)
            local g = LWFStore:CreateGroup(v.name)
            if not g then return false end
            if onCreated then onCreated(g) end
        end,
    })
end

local function groupSub(p)
    local items = {}
    for _, g in ipairs(LWFStore:Groups()) do
        items[#items + 1] = { text = g.name, check = p.group == g.id, onClick = function() LWFStore:SetGroup(p, g.id) end }
    end
    items[#items + 1] = { text = "Без группы", check = p.group == nil, onClick = function() LWFStore:SetGroup(p, nil) end }
    items[#items + 1] = { separator = true }
    items[#items + 1] = { text = "Новая группа...", icon = "add", onClick = function()
        newGroupDialog(function(g) LWFStore:SetGroup(p, g.id) end)
    end }
    return items
end

local function altSub(v)
    local p = v.p
    local items = {
        { text = "Добавить персонажа...", icon = "add", onClick = function()
            LWFDialog:Open({
                title = "Персонаж для " .. v.title,
                fields = { { key = "name", label = "Имя персонажа", maxLetters = NAME_MAX } },
                okText = "Добавить",
                onOk = function(val)
                    local bad = LWFLib:NameError(LWFLib:NormalizeName(val.name))
                    if bad then
                        LWFDialog:Info(bad)
                        return false
                    end
                    local ok, err = LWFStore:AddChar(p, val.name)
                    if not ok then
                        if err == "exists" then LWFDialog:Info(LWFLib:NormalizeName(val.name) .. " уже есть в списке. Объедините друзей через «Это твинк...».") end
                        return false
                    end
                    p.expanded = true
                    LWFPresence:CheckNow({ LWFLib:NormalizeName(val.name) })
                end,
            })
        end },
        { text = "Это твинк...", icon = "people", onClick = function()
            local options = {}
            for _, o in ipairs(LWFStore:People(p.owner or me())) do
                if o ~= p and o.owner == p.owner then options[#options + 1] = { value = o.id, text = LWFStore:Title(o) } end
            end
            if #options == 0 then
                LWFDialog:Info("Больше в списке никого нет.")
                return
            end
            table.sort(options, function(a, b) return LWFLib:Lower(a.text) < LWFLib:Lower(b.text) end)
            LWFDialog:Open({
                title = v.title .. " - твинк кого?",
                fields = { { key = "to", type = "select", label = "Основной друг", options = options, value = options[1].value } },
                okText = "Объединить",
                onOk = function(val)
                    local dst = LWFStore:Data().people[val.to]
                    if dst then LWFStore:Merge(p, dst) end
                end,
            })
        end },
    }
    if #p.chars > 1 then
        items[#items + 1] = { separator = true }
        for i, c in ipairs(p.chars) do
            if i > 1 then
                items[#items + 1] = { text = "Основной: " .. c, onClick = function() LWFStore:SetMain(p, c) end }
            end
        end
        for _, c in ipairs(p.chars) do
            items[#items + 1] = { text = "Отделить: " .. c, onClick = function() LWFStore:Split(p, c) end }
        end
    end
    return items
end

local function removePerson(p)
    local server = LWFServer:ServerChars(p)
    LWFServer:RemovePerson(p)
    LWFStore:Remove(p, server)
end

local function copyToMine(p, global)
    local scope = global and "global" or "char"
    local np, err = LWFStore:Add(p.chars[1], { scope = scope, note = p.note, group = p.group })
    if err == "exists" then
        LWFDialog:Info(p.chars[1] .. " уже есть в вашем списке.")
        return
    end
    if not np then
        if err == "self" then LWFDialog:Info(p.chars[1] .. " - это вы.") end
        return
    end
    for i = 2, #p.chars do LWFStore:AddChar(np, p.chars[i]) end
    if p.title then LWFStore:SetTitle(np, p.title) end
end

local function addForeign(items, char, online)
    LWFUnitMenu:AddForeign(items, char, online)
end

local function personMenu(v)
    local p, char = v.p, v.char
    local items = {
        { text = v.title, title = true },
        { text = "Шёпот", icon = "chat", right = char ~= v.title and char or nil, onClick = function() whisper(char) end },
        { text = "Пригласить в группу", icon = "invite", onClick = function() invite(char) end },
        { text = "Кто", icon = "who", onClick = function() LWFWindow:Who(char) end },
    }
    addForeign(items, char, v.online)
    items[#items + 1] = { separator = true }
    if p.pseudo or not isMine() then
        items[#items + 1] = { text = "Добавить себе", icon = "add", onClick = function() copyToMine(p, false) end }
        if p.pseudo then
            items[#items + 1] = { text = "Добавить всем моим персонажам", icon = "globe", onClick = function() copyToMine(p, true) end }
        elseif p.owner then
            items[#items + 1] = { text = "На всех моих персонажах", icon = "globe", onClick = function()
                local ok, c = LWFStore:SetGlobal(p, true)
                if not ok then LWFDialog:Info(c .. " уже есть в списке другого персонажа.") end
            end }
        end
        return items
    end
    items[#items + 1] = { text = "Заметка...", icon = "note", onClick = function()
        LWFDialog:Open({
            title = "Заметка: " .. v.title,
            fields = { { key = "note", value = p.note or "", placeholder = "Пара слов о друге", maxLetters = 48 } },
            okText = "Сохранить",
            onOk = function(val) LWFServer:SetNote(p, val.note) end,
        })
    end }
    items[#items + 1] = { text = "Имя...", icon = "people", onClick = function()
        LWFDialog:Open({
            title = "Как подписать друга",
            fields = { { key = "title", value = v.title, placeholder = p.chars[1] } },
            okText = "Сохранить",
            onOk = function(val) LWFStore:SetTitle(p, val.title) end,
        })
    end }
    items[#items + 1] = { text = "Группа", icon = "folder", sub = groupSub(p) }
    items[#items + 1] = { text = "На всех моих персонажах", icon = "globe", check = p.owner == nil, onClick = function()
        local ok, c = LWFStore:SetGlobal(p, p.owner ~= nil)
        if not ok then LWFDialog:Info(c .. " уже есть в другом списке.") end
    end }
    items[#items + 1] = { text = "Твинки", icon = "people", sub = altSub(v) }
    if v.server then
        items[#items + 1] = { text = "Убрать с сервера", icon = "server", onClick = function() LWFServer:RemovePerson(p) end }
    else
        items[#items + 1] = { text = "Сделать серверным", icon = "server", onClick = function()
            local ok, err = LWFServer:Add(char)
            if not ok and err == "full" then LWFDialog:Info("Серверный список друзей полон: 50 из 50.") end
        end }
    end
    items[#items + 1] = { separator = true }
    items[#items + 1] = { text = "Удалить", icon = "del", danger = true, onClick = function() removePerson(p) end }
    return items
end

local function altMenu(v, c)
    local items = {
        { text = c, title = true },
        { text = "Шёпот", icon = "chat", onClick = function() whisper(c) end },
        { text = "Пригласить в группу", icon = "invite", onClick = function() invite(c) end },
        { text = "Кто", icon = "who", onClick = function() LWFWindow:Who(c) end },
    }
    addForeign(items, c, charStatus(c) == "online")
    if isMine() and not v.p.pseudo then
        items[#items + 1] = { separator = true }
        if v.p.chars[1] ~= c then
            items[#items + 1] = { text = "Сделать основным", icon = "check", onClick = function() LWFStore:SetMain(v.p, c) end }
        end
        items[#items + 1] = { text = "Отделить", icon = "people", onClick = function() LWFStore:Split(v.p, c) end }
    end
    return items
end

local function groupMenu(it)
    if not isMine() then return nil end
    local items = {}
    if it.id ~= NONE then
        items[#items + 1] = { text = it.name, title = true }
        items[#items + 1] = { text = "Переименовать...", icon = "note", onClick = function()
            LWFDialog:Open({
                title = "Группа",
                fields = { { key = "name", value = it.name, maxLetters = LWFStore.GROUP_NAME_MAX } },
                okText = "Сохранить",
                onOk = function(v) LWFStore:RenameGroup(it.id, v.name) end,
            })
        end }
        items[#items + 1] = { text = "Выше", onClick = function() LWFStore:MoveGroup(it.id, -1) end }
        items[#items + 1] = { text = "Ниже", onClick = function() LWFStore:MoveGroup(it.id, 1) end }
        items[#items + 1] = { text = "Удалить группу", icon = "del", danger = true, onClick = function()
            local n = 0
            for _, p in pairs(LWFStore:Data().people) do
                if p.group == it.id then n = n + 1 end
            end
            LWFDialog:Open({
                title = "Удалить группу «" .. (LWFLib:Cut(it.name, 16) ~= it.name and (LWFLib:Cut(it.name, 16) .. "…") or it.name) .. "»?",
                text = n > 0 and (n .. " " .. LWFLib:Plural(n, "друг перейдёт", "друга перейдут", "друзей перейдут") .. " в «Без группы». Сами друзья не удаляются.") or "В группе никого нет.",
                okText = "Удалить",
                danger = true,
                onOk = function() LWFStore:DeleteGroup(it.id) end,
            })
        end }
        items[#items + 1] = { separator = true }
    end
    items[#items + 1] = { text = "Новая группа...", icon = "add", onClick = function() newGroupDialog() end }
    return items
end

local function groupRow(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(LWFSkin:Size("group"))
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.chev = LWFSkin:Icon(b, "down", LWFSkin:Size("chevron"), { 1, 1, 1, .75 })
    b.chev:SetPoint("LEFT", 8, -3)
    b.name = LWFSkin:Text(b, "group")
    b.name:SetPoint("LEFT", 23, -3)
    b.count = LWFSkin:Text(b, "count")
    b.count:SetPoint("LEFT", b.name, "RIGHT", 5, 0)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self) private.startDrag("group", self) end)
    b:SetScript("OnDragStop", function() private.finishDrag() end)
    b:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            local menu = groupMenu(self.item)
            if menu then LWFMenu:Open(menu) end
        elseif private.search == "" then
            LWFStore:ToggleGroup(self.item.id ~= NONE and self.item.id or nil)
        end
    end)
    return b
end

local function personRow(parent)
    local b = CreateFrame("Button", nil, parent)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.hl = LWFSkin:Fill(b, "BACKGROUND", LWFSkin:Get().radius.row, "hover")
    b.bar = CreateFrame("Frame", nil, b)
    b.bar:SetWidth(3)
    b.bar:SetPoint("LEFT", 0, 0)
    LWFSkin:Fill(b.bar, "ARTWORK", LWFSkin:Get().radius.bar, "accent")
    b.dot = LWFSkin:Dot(b, LWFSkin:Size("dot"))
    b.dot:SetPoint("CENTER", b, "LEFT", 12, 0)
    b.name = LWFSkin:Text(b, "name")
    b.who = LWFSkin:Text(b, "who")
    b.who:SetPoint("BOTTOMLEFT", b.name, "BOTTOMRIGHT", 4, 1)
    b.level = LWFSkin:Text(b, "level")
    b.alts = CreateFrame("Button", nil, b)
    b.alts.pill = LWFSkin:Pill(b.alts, "+0", "accentSoft", "accent")
    b.alts.pill:SetPoint("LEFT")
    b.alts:SetScript("OnClick", function() LWFStore:ToggleExpanded(b.v.p) end)
    b.tag = LWFSkin:Pill(b, "", "tagBg", "tagFg")
    b.line = LWFSkin:Text(b, "sub")
    b.line:SetPoint("TOPLEFT", 26, -24)
    b.line:SetPoint("RIGHT", -40, 0)
    b.line:SetHeight(16)
    b.flags = { LWFSkin:Icon(b, "server", LWFSkin:Size("iconSmall"), "iconSub"), LWFSkin:Icon(b, "globe", LWFSkin:Size("iconSmall"), "iconSub") }
    b:SetScript("OnEnter", function(self) self.hl.Show() end)
    b:SetScript("OnLeave", function(self) if private.selected ~= self.v.p.id then self.hl.Hide() end end)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self) private.startDrag("person", self) end)
    b:SetScript("OnDragStop", function() private.finishDrag() end)
    b:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            LWFMenu:Open(personMenu(self.v))
            return
        end
        private.selected = self.v.p.id
        LWFWindow:Refresh()
    end)
    b:SetScript("OnDoubleClick", function(self) whisper(self.v.char) end)
    return b
end

local function altRow(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(LWFSkin:Size("alt"))
    b:RegisterForClicks("RightButtonUp")
    b.v1 = LWFSkin:Line(b, "tree", "ARTWORK")
    b.v1:SetWidth(1)
    b.h1 = LWFSkin:Line(b, "tree", "ARTWORK")
    b.h1:SetWidth(8)
    b.h1:SetPoint("LEFT", 16, 0)
    b.dot = LWFSkin:Dot(b, LWFSkin:Size("altDot"))
    b.dot:SetPoint("CENTER", b, "LEFT", 37, 0)
    b.name = LWFSkin:Text(b, "altName")
    b.name:SetPoint("LEFT", 50, 0)
    b.level = LWFSkin:Text(b, "level")
    b.level:SetPoint("BOTTOMLEFT", b.name, "BOTTOMRIGHT", 4, 1)
    b.zone = LWFSkin:Text(b, "sub")
    b.zone:SetPoint("BOTTOMLEFT", b.level, "BOTTOMRIGHT", 10, -1)
    b.zone:SetPoint("RIGHT", -8, 0)
    b:SetScript("OnClick", function(self) LWFMenu:Open(altMenu(self.v, self.char)) end)
    b:SetScript("OnDoubleClick", function(self) whisper(self.char) end)
    return b
end

local function classColor(name)
    return LWFLib:ClassColor(LWFStore:Char(name).class)
end

local function paintPerson(b, v)
    local p = v.p
    local one = v.dim
    b:SetHeight(one and LWFSkin:Size("rowOne") or LWFSkin:Size("row"))
    local sel = private.selected == p.id
    b.hl.SetShown(sel)
    b.bar:SetHeight((one and LWFSkin:Size("rowOne") or LWFSkin:Size("row")) - 20)
    b.bar:SetShown(sel)
    b.dot:SetOnline(v.online)
    b.name:ClearAllPoints()
    if one then b.name:SetPoint("LEFT", 26, 0) else b.name:SetPoint("TOPLEFT", 26, -6) end
    b.name:SetText(v.title)
    if v.dim then
        LWFSkin:SetTextColor(b.name, "textDim")
    else
        local r, g, bl = classColor(v.char)
        b.name:SetTextColor(r, g, bl, 1)
    end
    local anchor = b.name
    if v.char ~= v.title then
        b.who:SetText(v.char)
        local r, g, bl = classColor(v.char)
        b.who:SetTextColor(r, g, bl, .6)
        b.who:Show()
        anchor = b.who
    else
        b.who:Hide()
    end
    local info = LWFStore:Char(v.char)
    b.level:ClearAllPoints()
    b.level:SetPoint("BOTTOMLEFT", anchor, "BOTTOMRIGHT", 4, anchor == b.name and 1 or 0)
    b.level:SetText(info.level and tostring(info.level) or "")
    anchor = b.level
    if #p.chars > 1 then
        local n = #p.chars - 1
        b.alts.pill.text:SetText("+" .. n .. " " .. LWFLib:Plural(n, "твинк", "твинка", "твинков"))
        b.alts.pill:SetWidth(math.floor(b.alts.pill.text:GetStringWidth() + 12.5))
        b.alts:SetSize(b.alts.pill:GetWidth(), b.alts.pill:GetHeight())
        b.alts:ClearAllPoints()
        b.alts:SetPoint("LEFT", anchor, "RIGHT", 6, 0)
        b.alts:Show()
        anchor = b.alts
    else
        b.alts:Hide()
    end
    if v.longAway then
        b.tag.text:SetText("давно не заходил")
        b.tag:SetWidth(math.floor(b.tag.text:GetStringWidth() + 12.5))
        b.tag:ClearAllPoints()
        b.tag:SetPoint("LEFT", anchor, "RIGHT", 6, 0)
        b.tag:Show()
    else
        b.tag:Hide()
    end
    if one then
        b.line:Hide()
    else
        local status
        if v.online then
            status = info.zone or "в сети"
        elseif LWFStore:Char(v.char).status == nil and isMine() and not v.server then
            status = "проверка..."
        else
            status = v.lastSeen and ("не в сети · " .. LWFLib:Ago(v.lastSeen)) or (v.server and "не в сети" or NEVER_SEEN)
        end
        local note = p.note and ("|cff8a8a8f · " .. p.note .. "|r") or ""
        b.line:SetText(status .. note)
        b.line:Show()
    end
    local x = -8
    local server, global = b.flags[1], b.flags[2]
    server:ClearAllPoints()
    global:ClearAllPoints()
    server:SetShown(v.server)
    if v.server then
        server:SetPoint("RIGHT", x, 0)
        x = x - 16
    end
    global:SetShown(p.owner == nil and not p.pseudo)
    if p.owner == nil and not p.pseudo then global:SetPoint("RIGHT", x, 0) end
end

local function paintAlt(b, it)
    local c = it.char
    local info = LWFStore:Char(c)
    local online = charStatus(c) == "online"
    b.dot:SetOnline(online)
    b.name:SetText(c)
    local r, g, bl = classColor(c)
    b.name:SetTextColor(r, g, bl, 1)
    b.level:SetText(info.level and tostring(info.level) or "")
    local server = isMine() and LWFServer:IsServer(c) or not isMine() and it.v.server
    b.zone:SetText(online and (info.zone or "в сети") or (info.lastSeen and LWFLib:Ago(info.lastSeen) or (server and "не в сети" or NEVER_SEEN)))
    b.v1:ClearAllPoints()
    b.v1:SetPoint("TOPLEFT", 16, 0)
    b.v1:SetHeight(it.last and LWFSkin:Size("alt") / 2 or LWFSkin:Size("alt"))
end

local function acquire(kind, parent, maker)
    private.used[kind] = (private.used[kind] or 0) + 1
    local pool = private.pools[kind]
    local b = pool[private.used[kind]]
    if not b then
        b = maker(parent)
        pool[private.used[kind]] = b
    end
    b:Show()
    return b
end

local function updateScrollBar()
    local f = private.frame
    local viewH = f.scroll:GetHeight()
    local total = f.child:GetHeight()
    if total <= viewH + 1 then
        f.thumb:Hide()
        return
    end
    local h = math.max(24, viewH * viewH / total)
    local pos = private.scroll / (total - viewH)
    f.thumb:SetHeight(h)
    f.thumb:ClearAllPoints()
    f.thumb:SetPoint("TOPRIGHT", f.scroll, "TOPRIGHT", -2, -pos * (viewH - h))
    f.thumb:Show()
end

local function setScroll(value)
    local f = private.frame
    local maxScroll = math.max(0, f.child:GetHeight() - f.scroll:GetHeight())
    private.scroll = math.max(0, math.min(maxScroll, value))
    f.scroll:SetVerticalScroll(private.scroll)
    updateScrollBar()
end

local function updateStatus()
    local f = private.frame
    if not f then return end
    local s = LWFPresence:MyStatus()
    f.status.dot:SetStatus(s, "windowBg")
    f.status.text:SetText(STATUS_TEXT[s])
    f.status:SetWidth(math.floor(22 + f.status.text:GetStringWidth() + 5 + LWFSkin:Size("chevron") + 9 + .5))
end

local function statusMenu()
    local cur = LWFPresence:MyStatus()
    local items = { { text = "Ваш статус", title = true } }
    for _, s in ipairs(STATUS_ORDER) do
        local locked = s == "invisible" and not LWFPresence:CanBeInvisible()
        items[#items + 1] = {
            text = STATUS_TEXT[s],
            status = s,
            check = s == cur,
            disabled = locked,
            right = locked and "с 10 уровня" or nil,
            onClick = function() LWFPresence:SetMyStatus(s) end,
        }
    end
    return items
end

local FILTER_TAG = { server = "Серверные", own = "Свои" }

local function setFilter(value)
    local f = private.frame
    private.filter = value
    private.scroll = 0
    f.filterBtn:SetShown(not value)
    f.filterTag:SetShown(value ~= nil)
    if value then
        f.filterTag.text:SetText(FILTER_TAG[value])
        f.filterTag:SetWidth(math.floor(8 + f.filterTag.text:GetStringWidth() + 4 + 14 + 2 + .5))
        f.searchBox:SetRightPad(f.filterTag:GetWidth() + 2)
    else
        f.searchBox:SetRightPad(22)
    end
    LWFWindow:Refresh()
end

local function filterMenu()
    local c = private.counts or {}
    local cur = private.filter
    local function item(text, value, icon, n)
        return { text = text, icon = icon, check = cur == value, right = tostring(n or 0), onClick = function() setFilter(value) end }
    end
    return {
        { text = "Показывать", title = true },
        item("Всех", nil, "people", c.all),
        item("Только серверных", "server", "server", c.server),
        item("Только своих", "own", "globe", c.own),
    }
end

local function groupOf(p)
    return p.group and LWFStore:Data().groups[p.group] and p.group or NONE
end

local function dropUI()
    local f = private.frame
    if f.drop then return end
    local body = f.scroll:GetParent()
    local d = CreateFrame("Frame", nil, body)
    d:SetFrameLevel(body:GetFrameLevel())
    LWFSkin:Box(d, "dropTarget")
    LWFSkin:Fill(d, "OVERLAY", 7, "accentTint", 1)
    d:Hide()
    f.drop = d
    local ins = CreateFrame("Frame", nil, f.child)
    ins:SetFrameLevel(f.child:GetFrameLevel() + 10)
    ins:SetHeight(8)
    local line = CreateFrame("Frame", nil, ins)
    line:SetHeight(2)
    line:SetPoint("LEFT", 4, 0)
    line:SetPoint("RIGHT", 0, 0)
    LWFSkin:Fill(line, "OVERLAY", 0, "accent")
    local knob = CreateFrame("Frame", nil, ins)
    knob:SetSize(8, 8)
    knob:SetPoint("LEFT", 0, 0)
    LWFSkin:Fill(knob, "OVERLAY", 4, "accent")
    ins:Hide()
    f.ins = ins
    local g = CreateFrame("Frame", nil, UIParent)
    g:SetFrameStrata("TOOLTIP")
    g:SetHeight(30)
    g:SetScale(f:GetScale())
    LWFSkin:Box(g, "menu")
    g.dot = LWFSkin:Dot(g, LWFSkin:Size("dot"))
    g.dot:SetPoint("CENTER", g, "LEFT", 14, 0)
    g.chev = LWFSkin:Icon(g, "down", LWFSkin:Size("chevron"), { 1, 1, 1, .75 })
    g.chev:SetPoint("CENTER", g, "LEFT", 14, 0)
    g.name = LWFSkin:Text(g, "name")
    g.name:SetPoint("LEFT", 26, 0)
    g.hint = LWFSkin:Text(g, "hint")
    g.hint:SetPoint("LEFT", g.name, "RIGHT", 6, 0)
    g:SetScript("OnUpdate", function(self, elapsed) private.dragUpdate(self, elapsed) end)
    g:Hide()
    f.ghost = g
    for _, side in ipairs({ "TOP", "BOTTOM" }) do
        local t = f.scroll:CreateTexture(nil, "OVERLAY")
        t:SetTexture("Interface\\Buttons\\WHITE8X8")
        t:SetHeight(40)
        t:SetPoint(side .. "LEFT", f.scroll, side .. "LEFT", 0, 0)
        t:SetPoint(side .. "RIGHT", f.scroll, side .. "RIGHT", 0, 0)
        t:Hide()
        f["edge" .. side] = t
    end
end

local function ghostSize(g)
    g:SetWidth(math.floor(26 + g.name:GetStringWidth() + (g.hint:GetText() ~= "" and (6 + g.hint:GetStringWidth()) or 0) + 14 + .5))
end

function private.startDrag(kind, b)
    local f = private.frame
    if not f or not isMine() then return end
    if kind == "person" and b.v.p.pseudo then return end
    if kind == "group" and (b.item.id == NONE or private.search ~= "") then return end
    dropUI()
    LWFMenu:Close()
    private.drag = { kind = kind, p = kind == "person" and b.v.p or nil, id = kind == "group" and b.item.id or nil }
    local g = f.ghost
    g:SetScale(f:GetScale())
    if kind == "person" then
        g.dot:SetOnline(b.v.online)
        g.dot:SetShown(true)
        g.chev:Hide()
        g.name:SetText(b.v.title)
        local r, gg, bl = classColor(b.v.char)
        g.name:SetTextColor(r, gg, bl, 1)
    else
        g.dot:SetShown(false)
        g.chev:Show()
        g.name:SetText(b.item.name)
        LWFSkin:SetTextColor(g.name, "textGroup")
    end
    g.hint:SetText("")
    ghostSize(g)
    g:Show()
    LWFWindow:Refresh()
end

local function clearDrop()
    local f = private.frame
    if private.lit then
        LWFSkin:SetTextColor(private.lit.name, "textGroup")
        private.lit = nil
    end
    if f and f.drop then
        f.drop:Hide()
        f.ins:Hide()
    end
end

function private.updateDrop()
    local d, f = private.drag, private.frame
    if not d or not f or not f.drop then return end
    clearDrop()
    d.target, d.before = nil, nil
    local hint = ""
    local target
    if MouseIsOver(f.scroll) then
        local _, cy = GetCursorPosition()
        cy = cy / f.child:GetEffectiveScale()
        for _, s in ipairs(private.spanOrder or {}) do
            local top, bottom = s.head:GetTop(), s.last:GetBottom()
            if top and bottom and cy <= top and cy >= bottom then
                target = s
                d.mid = (top + bottom) / 2 < cy
                break
            end
        end
    end
    if target and d.kind == "person" then
        if target.id ~= groupOf(d.p) then
            d.target = target.id
            local st, sb = f.scroll:GetTop(), f.scroll:GetBottom()
            local topRef = target.head:GetTop() + 2 > st and f.scroll or target.head
            local bottomRef = target.last:GetBottom() - 2 < sb and f.scroll or target.last
            f.drop:ClearAllPoints()
            f.drop:SetPoint("LEFT", f.scroll, "LEFT", 3, 0)
            f.drop:SetPoint("RIGHT", f.scroll, "RIGHT", -3, 0)
            f.drop:SetPoint("TOP", topRef, "TOP", 0, topRef == f.scroll and 0 or 2)
            f.drop:SetPoint("BOTTOM", bottomRef, "BOTTOM", 0, bottomRef == f.scroll and 0 or -2)
            f.drop:Show()
            LWFSkin:SetTextColor(target.head.name, "accent")
            private.lit = target.head
            hint = "» " .. target.head.item.name
        end
    elseif target and d.kind == "group" and target.id ~= d.id then
        local order = private.spanOrder
        local before
        if target.id == NONE or not d.mid then
            for i, s in ipairs(order) do
                if s == target then
                    before = order[i + 1] and order[i + 1].id
                    break
                end
            end
            if target.id == NONE then before = NONE end
        else
            before = target.id
        end
        local cur
        for i, s in ipairs(order) do
            if s.id == d.id then
                cur = order[i + 1] and order[i + 1].id
                break
            end
        end
        if before ~= cur and before ~= d.id then
            d.target = true
            d.before = before
            local anchor = before and private.spans[before]
            f.ins:ClearAllPoints()
            if anchor then
                f.ins:SetPoint("LEFT", anchor.head, "TOPLEFT", 2, 0)
                f.ins:SetPoint("RIGHT", anchor.head, "TOPRIGHT", -2, 0)
            else
                local last = order[#order]
                f.ins:SetPoint("LEFT", last.last, "BOTTOMLEFT", 2, 0)
                f.ins:SetPoint("RIGHT", last.last, "BOTTOMRIGHT", -2, 0)
            end
            f.ins:Show()
        end
    end
    if f.ghost.hint:GetText() ~= hint then
        f.ghost.hint:SetText(hint)
        ghostSize(f.ghost)
    end
end

function private.dragUpdate(g, elapsed)
    local d, f = private.drag, private.frame
    if not d or not f then
        g:Hide()
        return
    end
    if not IsMouseButtonDown("LeftButton") then
        private.finishDrag()
        return
    end
    local x, y = GetCursorPosition()
    local gs = g:GetEffectiveScale()
    g:ClearAllPoints()
    g:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / gs + 14, y / gs - 6)
    local s = f.scroll
    local ss = s:GetEffectiveScale()
    local sx, sy = x / ss, y / ss
    local dir = 0
    local left, right, top, bottom = s:GetLeft(), s:GetRight(), s:GetTop(), s:GetBottom()
    if left and sx >= left and sx <= right then
        if sy <= bottom + 28 and sy >= bottom - 24 then
            dir = 1
        elseif sy >= top - 28 and sy <= top + 24 then
            dir = -1
        end
    end
    local maxScroll = math.max(0, f.child:GetHeight() - s:GetHeight())
    if (dir == 1 and private.scroll >= maxScroll) or (dir == -1 and private.scroll <= 0) then dir = 0 end
    if dir ~= 0 then setScroll(private.scroll + dir * 360 * elapsed) end
    local c = LWFSkin:Color("accent")
    for side, on in pairs({ TOP = dir == -1, BOTTOM = dir == 1 }) do
        local t = f["edge" .. side]
        if on then
            if side == "BOTTOM" then
                t:SetGradientAlpha("VERTICAL", c[1], c[2], c[3], .22, c[1], c[2], c[3], 0)
            else
                t:SetGradientAlpha("VERTICAL", c[1], c[2], c[3], 0, c[1], c[2], c[3], .22)
            end
        end
        t:SetShown(on)
    end
    private.updateDrop()
end

function private.finishDrag(cancel)
    local d, f = private.drag, private.frame
    if not d then return end
    private.drag = nil
    if f then
        f.ghost:Hide()
        f.edgeTOP:Hide()
        f.edgeBOTTOM:Hide()
    end
    clearDrop()
    if not cancel and d.target then
        if d.kind == "person" then
            LWFStore:SetGroup(d.p, d.target ~= NONE and d.target or nil)
        else
            LWFStore:PlaceGroup(d.id, d.before ~= NONE and d.before or nil)
        end
    end
    LWFWindow:Refresh()
end

local function tabVisible(id)
    if id == "who" then return LWFConfig:GetProfileConfig("who.tab") and true or false end
    return id ~= "raid" or LWFPages:InGroup()
end

local function tabLabel(id)
    if id == "raid" then return GetNumRaidMembers() > 0 and "Рейд" or "Группа" end
    for _, t in ipairs(TABS) do
        if t.id == id then return t.text end
    end
    return id
end

local function isRail()
    return LWFConfig:GetProfileConfig("general.tabs") == "rail"
end

function private.navButton(parent, t, rail)
    local b = CreateFrame("Button", nil, parent)
    b.tab = t.id
    local r = rail and 6 or 4
    b.on = LWFSkin:Fill(b, "BACKGROUND", r, "hover")
    b.hl = LWFSkin:Fill(b, "BORDER", r, "btnHover")
    b.hl.Hide()
    b.mark = CreateFrame("Frame", nil, b)
    LWFSkin:Fill(b.mark, "ARTWORK", LWFSkin:Get().radius.bar, "accent")
    if rail then
        b:SetSize(32, 32)
        b.mark:SetSize(3, 14)
        b.mark:SetPoint("LEFT", -6, 0)
        b.icon = LWFSkin:Icon(b, t.icon, 16, "icon")
        b.icon:SetPoint("CENTER")
        b.count = LWFSkin:Text(b, "count")
        b.count:SetPoint("BOTTOMRIGHT", 1, 0)
    else
        b:SetHeight(NAV - 8)
        b.mark:SetHeight(2)
        b.mark:SetPoint("BOTTOMLEFT", 10, 0)
        b.mark:SetPoint("BOTTOMRIGHT", -10, 0)
        b.text = LWFSkin:Text(b, "body")
        b.text:SetPoint("CENTER")
        b.count = LWFSkin:Text(b, "count")
        b.count:SetPoint("LEFT", b.text, "RIGHT", 5, 0)
    end
    b:SetScript("OnEnter", function(self)
        if private.tab ~= self.tab then self.hl.Show() end
        if rail then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(tabLabel(self.tab), 1, 1, 1)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        self.hl.Hide()
        if rail then GameTooltip:Hide() end
    end)
    b:SetScript("OnClick", function(self)
        self.hl.Hide()
        LWFWindow:SelectTab(self.tab)
    end)
    return b
end

local function updateNav()
    local f = private.frame
    local rail = isRail()
    local list = {}
    for _, b in ipairs(rail and f.railButtons or f.barButtons) do
        if tabVisible(b.tab) then list[#list + 1] = b else b:Hide() end
    end
    local w = math.floor((LWFSkin:Size("windowWidth") - 28) / #list)
    for i, b in ipairs(list) do
        local on = private.tab == b.tab
        b.on.SetShown(on)
        b.mark:SetShown(on)
        local n = (b.tab == "raid" or b.tab == "ignore") and LWFPages:Count(b.tab) or 0
        b.count:SetText(n > 0 and tostring(n) or "")
        b:ClearAllPoints()
        if rail then
            b:SetPoint("TOP", f.rail, "TOP", 0, -10 - (i - 1) * 38)
            local c = LWFSkin:Color(on and "accent" or "icon")
            b.icon:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        else
            b:SetWidth(w)
            b:SetPoint("LEFT", f.nav, "LEFT", 2 + (i - 1) * w, 0)
            b.text:SetText(tabLabel(b.tab))
            LWFSkin:SetTextColor(b.text, on and "text" or "textSub")
            local total = b.text:GetStringWidth() + (n > 0 and 5 + b.count:GetStringWidth() or 0)
            b.text:ClearAllPoints()
            b.text:SetPoint("LEFT", b, "CENTER", -math.floor(total / 2), 0)
        end
        b:Show()
    end
end

local function layout()
    local f = private.frame
    local rail = isRail()
    local nav = (rail or private.settings) and 0 or NAV
    local rw = rail and RAIL or 0
    f:SetWidth(LWFSkin:Size("windowWidth") + rw)
    f.content:ClearAllPoints()
    f.content:SetPoint("TOPLEFT", rw, 0)
    f.content:SetPoint("BOTTOMRIGHT")
    f.rail:SetShown(rail)
    f.nav:SetShown(not rail and not private.settings)
    f.dd:SetPoint("TOPLEFT", 13, -46 - nav)
    f.body:SetPoint("TOPLEFT", 1, -LWFSkin:Size("tools") - nav)
    for _, p in pairs(f.tabPages) do p:SetPoint("TOPLEFT", 1, -LWFSkin:Size("header") - nav) end
end

local function applyTab()
    local f = private.frame
    local tab, set = private.tab, private.settings
    local friends = not set and tab == "friends"
    f.add:SetShown(not set and (friends or tab == "ignore"))
    f.trash:SetShown(friends)
    f.std:SetShown(friends)
    f.gear:SetShown(not set)
    f.dd:SetShown(friends)
    f.searchBox:SetShown(friends)
    f.body:SetShown(friends)
    for id, p in pairs(f.tabPages) do p:SetShown(not set and tab == id) end
    f.add:ClearAllPoints()
    f.add:SetPoint("RIGHT", friends and f.trash or f.gear, "LEFT", -(37 - LWFSkin:Size("iconButtonW")), 0)
    layout()
end

function LWFWindow:Refresh()
    local f = private.frame
    if not f or not f:IsShown() or private.settings then return end
    private.pending = false
    if not tabVisible(private.tab) then
        private.tab = "friends"
        applyTab()
    end
    updateNav()
    if private.tab ~= "friends" then
        local left, right = (private.tab == "who" and LWFWhoPage or LWFPages):Refresh(private.tab)
        f.status:Hide()
        f.check:Hide()
        f.footLeft:ClearAllPoints()
        f.footLeft:SetPoint("BOTTOMLEFT", 15, 11)
        f.footLeft:SetText(left or "")
        f.footRight:SetText(right or "")
        f.footRight:Show()
        return
    end
    private.used = {}
    for _, pool in pairs(private.pools) do
        for _, b in ipairs(pool) do b:Hide() end
    end
    local items, online, total = build()
    local child = f.child
    local y = -6
    local drag = private.drag
    private.spans, private.spanOrder = {}, {}
    local span
    for _, it in ipairs(items) do
        local b
        if it.type == "group" then
            b = acquire("group", child, groupRow)
            b.item = it
            b.name:SetText(it.name)
            LWFSkin:SetTextColor(b.name, "textGroup")
            b.count:SetText(it.id == NONE and it.total or (it.online .. "/" .. it.total))
            LWFSkin:SetIcon(b.chev, it.collapsed and "right" or "down")
            b:SetAlpha(drag and drag.kind == "group" and drag.id == it.id and .35 or 1)
            span = { id = it.id, head = b, last = b }
            private.spans[it.id] = span
            private.spanOrder[#private.spanOrder + 1] = span
        elseif it.type == "person" then
            b = acquire("person", child, personRow)
            b.v = it.v
            paintPerson(b, it.v)
            b:SetAlpha(drag and drag.kind == "person" and drag.p == it.v.p and .35 or 1)
            if span then span.last = b end
        else
            b = acquire("alt", child, altRow)
            b.v = it.v
            b.char = it.char
            paintAlt(b, it)
            if span then span.last = b end
        end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", child, "TOPLEFT", 6, y)
        b:SetPoint("RIGHT", child, "RIGHT", -6, 0)
        y = y - b:GetHeight()
    end
    child:SetHeight(-y + 8)
    local narrowed = private.search ~= "" or private.filter ~= nil
    f.empty:SetShown(#items == 0 or (total == 0 and not narrowed))
    f.empty:SetText(narrowed and "Никого не нашлось" or "Список пуст. Добавьте друга кнопкой +")
    if total == 0 and not narrowed then
        for _, pool in pairs(private.pools) do for _, b in ipairs(pool) do b:Hide() end end
    end
    f.status:Show()
    updateStatus()
    f.footLeft:ClearAllPoints()
    f.footLeft:SetPoint("LEFT", f.status, "RIGHT", 10, 0)
    f.footLeft:SetText("В сети |cffffffff" .. online .. "|r из " .. total)
    if isMine() then
        local n, max = LWFServer:Count()
        f.footRight:SetText("Серверных " .. n .. "/" .. max)
        f.check:Hide()
        f.footRight:Show()
    else
        f.footRight:Hide()
        f.check:Show()
    end
    f.viewerText:SetText(private.viewer)
    local trash = #LWFStore:Trash()
    f.badge:SetShown(trash > 0)
    f.badgeText:SetText(trash)
    setScroll(private.scroll)
    if drag then private.updateDrop() end
end

local function scheduleRefresh()
    if private.pending or not (private.frame and private.frame:IsShown()) then return end
    private.pending = true
    C_Timer:After(0.15, function() LWFWindow:Refresh() end)
end

local function savePosition(f)
    local point, _, relPoint, x, y = f:GetPoint(1)
    LWFConfig:UpdateProfileConfig("window.point", point)
    LWFConfig:UpdateProfileConfig("window.relPoint", relPoint)
    LWFConfig:UpdateProfileConfig("window.x", math.floor(x + .5))
    LWFConfig:UpdateProfileConfig("window.y", math.floor(y + .5))
end

local function viewerMenu()
    local items = { { text = "Чей список", title = true } }
    for _, owner in ipairs(LWFStore:Owners()) do
        items[#items + 1] = {
            text = owner,
            right = owner == me() and "вы" or nil,
            check = owner == private.viewer,
            onClick = function()
                private.viewer = owner
                private.scroll = 0
                LWFWindow:Refresh()
            end,
        }
    end
    return items
end

local function create()
    local f = CreateFrame("Frame", "LWFWindowFrame", UIParent)
    f:SetSize(LWFSkin:Size("windowWidth"), LWFSkin:Size("windowHeight"))
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        savePosition(self)
    end)
    local pos = LWFConfig:GetProfileConfig("window")
    f:SetPoint(pos.point or "CENTER", UIParent, pos.relPoint or pos.point or "CENTER", pos.x or 0, pos.y or 0)
    f:Hide()
    tinsert(UISpecialFrames, f:GetName())
    LWFSkin:Box(f, "window")

    f:SetScale(LWFConfig:GetProfileConfig("window.scale") or 1)
    local c = CreateFrame("Frame", nil, f)
    c:SetPoint("TOPLEFT")
    c:SetPoint("BOTTOMRIGHT")
    f.content = c
    local title = LWFSkin:Text(c, "title")
    LWFSkin:SetTitle(title)
    title:SetPoint("LEFT", c, "TOPLEFT", 15, -25)
    f.title = title

    local bw = LWFSkin:Size("iconButtonW")
    local close = LWFSkin:IconButton(c, "close", nil, function() f:Hide() end, "Закрыть")
    close:SetPoint("TOPRIGHT", -9, -11)
    local gear = LWFSkin:IconButton(c, "gear", nil, function() LWFWindow:ShowSettings(true) end, "Настройки")
    gear:SetPoint("RIGHT", close, "LEFT", -(37 - bw), 0)
    local back = LWFSkin:IconButton(c, "back", nil, function() LWFWindow:ShowSettings(false) end, "Назад к списку")
    back:SetPoint("TOPLEFT", 9, -11)
    back:Hide()
    f.back = back
    local std = LWFSkin:IconButton(c, "win", nil, function() LWFFriendsHook:OpenStandard() end, "Стандартное окно друзей")
    std:SetPoint("RIGHT", gear, "LEFT", -(37 - bw), 0)
    local trash = LWFSkin:IconButton(c, "del", nil, function() LWFTrash:Toggle(f) end, "Недавно удалённые")
    trash:SetPoint("RIGHT", std, "LEFT", -(37 - bw), 0)
    local add = LWFSkin:IconButton(c, "add", nil, function()
        if private.tab == "ignore" then LWFPages:OpenIgnoreAdd() else LWFWindow:OpenAdd() end
    end, "Добавить")
    add:SetPoint("RIGHT", trash, "LEFT", -(37 - bw), 0)
    local badge = CreateFrame("Frame", nil, trash)
    badge:SetSize(14, 14)
    badge:SetPoint("TOPRIGHT", -1, -2)
    LWFSkin:Fill(badge, "ARTWORK", LWFSkin:Get().radius.badge, "accent")
    f.badgeText = LWFSkin:Text(badge, "badge", "0")
    f.badgeText:SetPoint("CENTER", 0, 0)
    f.badge = badge

    local dd = CreateFrame("Button", nil, c)
    dd:SetSize(LWFSkin:Size("dropdownWidth"), LWFSkin:Size("control"))
    dd:SetPoint("TOPLEFT", 13, -46)
    LWFSkin:Box(dd, "dropdown")
    LWFSkin:Icon(dd, "people", LWFSkin:Size("icon"), "text"):SetPoint("LEFT", 10, 0)
    f.viewerText = LWFSkin:Text(dd, "body")
    f.viewerText:SetPoint("LEFT", 29, 0)
    f.viewerText:SetPoint("RIGHT", -22, 0)
    LWFSkin:Icon(dd, "down", LWFSkin:Size("chevron"), { 1, 1, 1, .7 }):SetPoint("RIGHT", -10, 0)
    dd:SetScript("OnClick", function() LWFMenu:Open(viewerMenu()) end)

    local sb = LWFSkin:Input(c, {
        icon = "search",
        placeholder = "Имя, твинк, заметка",
        maxLetters = 40,
        onChange = function(text)
            private.search = text
            private.scroll = 0
            scheduleRefresh()
        end,
        onEscape = function(edit)
            edit:SetText("")
            edit:ClearFocus()
        end,
    })
    sb:SetPoint("TOPLEFT", dd, "TOPRIGHT", 8, 0)
    sb:SetPoint("RIGHT", -13, 0)
    f.search = sb.edit
    f.searchBox = sb
    local fb = CreateFrame("Button", nil, sb)
    fb:SetSize(22, 20)
    fb:SetPoint("RIGHT", -5, 0)
    local fhl = LWFSkin:Fill(fb, "BACKGROUND", 4, "btnHover")
    fhl.Hide()
    LWFSkin:Icon(fb, "filter", LWFSkin:Size("iconSmall"), "iconFaint"):SetPoint("CENTER")
    fb:SetScript("OnEnter", function(self)
        fhl.Show()
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Фильтр: серверные или свои", 1, 1, 1)
        GameTooltip:Show()
    end)
    fb:SetScript("OnLeave", function()
        fhl.Hide()
        GameTooltip:Hide()
    end)
    fb:SetScript("OnClick", function(self) LWFMenu:Open(filterMenu(), self) end)
    f.filterBtn = fb
    local tag = CreateFrame("Button", nil, sb)
    tag:SetHeight(18)
    tag:SetPoint("RIGHT", -5, 0)
    LWFSkin:Fill(tag, "BACKGROUND", 9, "accentSoft")
    tag.text = LWFSkin:Text(tag, "tag")
    LWFSkin:SetTextColor(tag.text, "accent")
    tag.text:SetPoint("LEFT", 8, 0)
    local tx = CreateFrame("Button", nil, tag)
    tx:SetSize(14, 14)
    tx:SetPoint("RIGHT", -2, 0)
    LWFSkin:Icon(tx, "close", 7, "accent"):SetPoint("CENTER")
    tx:SetScript("OnClick", function() setFilter(nil) end)
    tag:SetScript("OnClick", function(self) LWFMenu:Open(filterMenu(), self) end)
    tag:Hide()
    f.filterTag = tag
    sb:SetRightPad(22)

    local body = CreateFrame("Frame", nil, c)
    body:SetPoint("TOPLEFT", 1, -LWFSkin:Size("tools"))
    body:SetPoint("BOTTOMRIGHT", -1, LWFSkin:Size("footer"))
    local bg = body:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    local bc = LWFSkin:Color("bodyBg")
    bg:SetVertexColor(bc[1], bc[2], bc[3], bc[4])
    bg:SetAllPoints()
    local top = LWFSkin:Line(body, "divider", "BORDER")
    top:SetPoint("TOPLEFT")
    top:SetPoint("TOPRIGHT")

    local scroll = CreateFrame("ScrollFrame", nil, body)
    scroll:SetAllPoints()
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(LWFSkin:Size("windowWidth") - 2, 10)
    scroll:SetScrollChild(child)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta) setScroll(private.scroll - delta * 45) end)
    f.scroll, f.child = scroll, child

    local thumb = CreateFrame("Frame", nil, body)
    thumb:SetWidth(4)
    thumb:SetFrameLevel(scroll:GetFrameLevel() + 5)
    LWFSkin:Fill(thumb, "OVERLAY", 2, { 1, 1, 1, .22 })
    thumb:Hide()
    f.thumb = thumb

    f.empty = LWFSkin:Text(body, "faint", "")
    f.empty:SetPoint("TOP", 0, -40)
    f.empty:SetJustifyH("CENTER")

    local foot = LWFSkin:Line(c, "divider")
    foot:SetPoint("BOTTOMLEFT", 1, LWFSkin:Size("footer"))
    foot:SetPoint("BOTTOMRIGHT", -1, LWFSkin:Size("footer"))
    local status = CreateFrame("Button", nil, c)
    status:SetHeight(24)
    status:SetPoint("BOTTOMLEFT", 8, 5)
    status.hl = LWFSkin:Fill(status, "BACKGROUND", 12, "btnHover")
    status.hl.Hide()
    status.dot = LWFSkin:Dot(status, 9)
    status.dot:SetPoint("CENTER", status, "LEFT", 12, 0)
    status.text = LWFSkin:Text(status, "footer")
    LWFSkin:SetTextColor(status.text, "icon")
    status.text:SetPoint("LEFT", 22, 0)
    LWFSkin:Icon(status, "down", LWFSkin:Size("chevron"), "iconFaint"):SetPoint("LEFT", status.text, "RIGHT", 5, 0)
    status:SetScript("OnEnter", status.hl.Show)
    status:SetScript("OnLeave", status.hl.Hide)
    status:SetScript("OnClick", function(self) LWFMenu:Open(statusMenu(), nil, self) end)
    f.status = status
    f.footLeft = LWFSkin:Text(c, "footer")
    f.footRight = LWFSkin:Text(c, "footer")
    f.footRight:SetPoint("BOTTOMRIGHT", -15, 11)
    local check = CreateFrame("Button", nil, c)
    check:SetSize(120, 20)
    check:SetPoint("BOTTOMRIGHT", -12, 8)
    local checkText = LWFSkin:Text(check, "footer", "Проверить сейчас")
    LWFSkin:SetTextColor(checkText, "accent")
    checkText:SetPoint("RIGHT")
    check:SetScript("OnClick", function()
        local names = {}
        for _, p in ipairs(LWFStore:People(private.viewer)) do
            for _, ch in ipairs(p.chars) do names[#names + 1] = ch end
        end
        LWFPresence:CheckNow(names)
    end)
    f.check = check

    local page = CreateFrame("Frame", nil, c)
    page:SetPoint("TOPLEFT", 1, -LWFSkin:Size("header"))
    page:SetPoint("BOTTOMRIGHT", -1, LWFSkin:Size("footer"))
    page:SetWidth(LWFSkin:Size("windowWidth") - 2)
    local pbg = page:CreateTexture(nil, "BACKGROUND")
    pbg:SetTexture("Interface\\Buttons\\WHITE8X8")
    local pc = LWFSkin:Color("bodyBg")
    pbg:SetVertexColor(pc[1], pc[2], pc[3], pc[4])
    pbg:SetAllPoints()
    local ptop = LWFSkin:Line(page, "divider", "BORDER")
    ptop:SetPoint("TOPLEFT")
    ptop:SetPoint("TOPRIGHT")
    page:Hide()
    LWFSettings:Attach(page)
    f.page = page
    f.add, f.trash, f.std, f.gear, f.dd, f.body = add, trash, std, gear, dd, body

    local nav = CreateFrame("Frame", nil, c)
    nav:SetPoint("TOPLEFT", 12, -LWFSkin:Size("header") + 2)
    nav:SetPoint("RIGHT", -12, 0)
    nav:SetHeight(NAV - 4)
    LWFSkin:Fill(nav, "BACKGROUND", 6, "inputBg")
    f.nav = nav
    local rail = CreateFrame("Frame", nil, f)
    rail:SetPoint("TOPLEFT")
    rail:SetPoint("BOTTOMLEFT")
    rail:SetWidth(RAIL)
    local rline = LWFSkin:Line(rail, "divider")
    rline:SetWidth(1)
    rline:SetPoint("TOPRIGHT")
    rline:SetPoint("BOTTOMRIGHT")
    f.rail = rail
    f.barButtons, f.railButtons = {}, {}
    for _, t in ipairs(TABS) do
        f.barButtons[#f.barButtons + 1] = private.navButton(nav, t, false)
        f.railButtons[#f.railButtons + 1] = private.navButton(rail, t, true)
    end

    f.tabPages = {}
    for _, kind in ipairs({ "raid", "ignore" }) do
        local tp = CreateFrame("Frame", nil, c)
        tp:SetPoint("BOTTOMRIGHT", -1, LWFSkin:Size("footer"))
        tp:Hide()
        LWFPages:Attach(kind, tp)
        f.tabPages[kind] = tp
    end
    local wp = CreateFrame("Frame", nil, c)
    wp:SetPoint("BOTTOMRIGHT", -1, LWFSkin:Size("footer"))
    wp:Hide()
    LWFWhoPage:Attach(wp)
    f.tabPages.who = wp

    f:SetScript("OnShow", function()
        private.viewer = private.viewer or me()
        LWFWindow:Refresh()
    end)
    f:SetScript("OnHide", function()
        private.finishDrag(true)
        f.search:ClearFocus()
        LWFMenu:Close()
        LWFTrash:Hide()
        if private.settings then LWFWindow:ShowSettings(false) end
    end)
    private.frame = f
    applyTab()
    return f
end

function LWFWindow:Initialize()
    private.viewer = me()
    for _, msg in ipairs({ "DataChanged", "PresenceChanged", "ServerListChanged" }) do
        LWFMessageBus.shared:RegisterRepeating(msg, scheduleRefresh)
    end
    LWFMessageBus.shared:RegisterRepeating("MyStatusChanged", updateStatus)
    LWFMessageBus.shared:RegisterRepeating("ConfigChanged", function(path)
        if private.frame and (path == nil or path == "window.scale") then
            private.frame:SetScale(LWFConfig:GetProfileConfig("window.scale") or 1)
        end
        if private.frame and (path == nil or path == "general.tabs") then
            layout()
            updateNav()
        end
        if private.frame and (path == nil or path == "who.tab") and not tabVisible(private.tab) then
            private.tab = "friends"
            applyTab()
        end
    end)
    LWFMessageBus.shared:RegisterRepeating("GroupChanged", scheduleRefresh)
end

---@param on boolean
function LWFWindow:ShowSettings(on)
    local f = private.frame or create()
    private.settings = on and true or nil
    applyTab()
    f.back:SetShown(on)
    f.title:ClearAllPoints()
    f.title:SetPoint("LEFT", f.content, "TOPLEFT", on and 46 or 15, -25)
    LWFSkin:SetTitle(f.title, on and "   |cff9a9a9eНастройки|r" or nil)
    LWFTrash:Hide()
    LWFMenu:Close()
    if on then
        f.search:ClearFocus()
        f.page:Show()
        LWFSettings:Show()
        f.status:Hide()
        f.footLeft:ClearAllPoints()
        f.footLeft:SetPoint("BOTTOMLEFT", 15, 11)
        f.footLeft:SetText("LuwiFriends " .. LWFLib:GetAddonVersionString())
        f.footRight:SetText("Сохраняется сразу")
        f.footRight:Show()
        f.check:Hide()
    else
        f.page:Hide()
        if f:IsShown() then self:Refresh() end
    end
end

---@param tab string
function LWFWindow:SelectTab(tab)
    local f = private.frame or create()
    if private.settings then self:ShowSettings(false) end
    private.tab = tabVisible(tab) and tab or "friends"
    LWFMenu:Close()
    LWFTrash:Hide()
    f.search:ClearFocus()
    applyTab()
    self:Refresh()
end

---@return boolean
function LWFWindow:WhoReplaces()
    return LWFConfig:GetProfileConfig("who.tab") and LWFConfig:GetProfileConfig("who.replace") and true or false
end

---@param query string|nil
---@param list table|nil
function LWFWindow:ShowWho(query, list)
    self:Show()
    self:SelectTab("who")
    if list then
        LWFWhoPage:SetResult(query, list)
    elseif query and query ~= "" then
        LWFWhoPage:Search(query)
    end
end

---@param name string
function LWFWindow:Who(name)
    if self:WhoReplaces() then self:ShowWho(name) else LWFWho:ShowInChat(name) end
end

---@param name string
function LWFWindow:ShowFriend(name)
    self:SelectTab("friends")
    private.frame.search:SetText(name)
end

function LWFWindow:OpenSettings()
    self:Show()
    self:ShowSettings(true)
end

function LWFWindow:Show()
    local f = private.frame or create()
    f:Show()
end

function LWFWindow:Hide()
    if private.frame then private.frame:Hide() end
end

function LWFWindow:Toggle()
    if private.frame and private.frame:IsShown() then self:Hide() else self:Show() end
end

---@return table|nil
function LWFWindow:Frame()
    return private.frame
end

return LWFWindow
