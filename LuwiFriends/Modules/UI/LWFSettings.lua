---@class LWFSettings
local LWFSettings = LWFLoader:CreateModule("LWFSettings")
local private = LWFSettings.private

---@type LWFSkin
local LWFSkin = LWFLoader:ImportModule("LWFSkin")
---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")
---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFStore
local LWFStore = LWFLoader:ImportModule("LWFStore")
---@type LWFMinimapButton
local LWFMinimapButton = LWFLoader:ImportModule("LWFMinimapButton")
---@type LWFDialog
local LWFDialog = LWFLoader:ImportModule("LWFDialog")
---@type LWFMessageBus
local LWFMessageBus = LWFLoader:ImportModule("LWFMessageBus")
---@type LWFNotify
local LWFNotify = LWFLoader:ImportModule("LWFNotify")

local ACCENTS = { "FFC3A6FF", "FFFFFFFF", "FF8AB4FF", "FFFFB86B", "FF7EE787" }

private.page = nil
private.controls = {}

local function get(path) return LWFConfig:GetProfileConfig(path) end
local function set(path) return function(v) LWFConfig:Apply(path, v) end end
local function getter(path) return function() return get(path) end end

local function pickColor()
    local r, g, b = LWFLib:HexToRGBA(get("general.accent"))
    local function apply(restore)
        local nr, ng, nb
        if restore then
            nr, ng, nb = restore.r, restore.g, restore.b
        else
            nr, ng, nb = ColorPickerFrame:GetColorRGB()
        end
        LWFConfig:Apply("general.accent", LWFLib:RGBAToHex(nr, ng, nb, 1))
    end
    OpenColorPicker({
        r = r, g = g, b = b,
        hasOpacity = false,
        swatchFunc = function() apply() end,
        cancelFunc = function(prev) apply(prev) end,
        previousValues = { r = r, g = g, b = b },
    })
end

local function fontItems()
    local items = {}
    local ok, lsm = pcall(LibStub, "LibSharedMedia-3.0")
    if not (ok and lsm) then return items end
    local current = get("general.font")
    for _, name in ipairs(lsm:List("font")) do
        items[#items + 1] = {
            text = name,
            font = lsm:Fetch("font", name),
            check = name == current,
            onHover = function()
                local token = {}
                private.hover = token
                C_Timer:After(.5, function()
                    if private.hover == token then LWFSkin:PreviewFont(name) end
                end)
            end,
            onClick = function() LWFConfig:Apply("general.font", name) end,
        }
    end
    items.onClose = function()
        private.hover = nil
        LWFSkin:PreviewFont(nil)
    end
    return items
end

local function skinItems()
    local items = {}
    local current = get("general.skin")
    for id, name in pairs(LWFSkin:List()) do
        items[#items + 1] = {
            text = name,
            check = id == current,
            onClick = function()
                if id == current then return end
                LWFConfig:Apply("general.skin", id)
                LWFDialog:Open({
                    title = "Стиль окна",
                    text = "Новый стиль применится после перезагрузки интерфейса.",
                    okText = "Перезагрузить",
                    cancelText = "Позже",
                    onOk = function() ReloadUI() end,
                })
            end,
        }
    end
    return items
end

local function toastName()
    local cur = get("notify.toast")
    if cur == "off" then return "Выключена" end
    for _, s in ipairs(LWFSkin:Get().toastStyles or {}) do
        if s.id == cur then return s.name end
    end
    return "?"
end

local function toastItems()
    local items = {}
    local cur = get("notify.toast")
    for _, s in ipairs(LWFSkin:Get().toastStyles or {}) do
        items[#items + 1] = { text = s.name, check = s.id == cur, onClick = function()
            LWFConfig:Apply("notify.toast", s.id)
            LWFNotify:Example()
        end }
    end
    items[#items + 1] = { text = "Выключена", check = cur == "off", onClick = function() LWFConfig:Apply("notify.toast", "off") end }
    return items
end

local function profileItems()
    local items = {}
    local db = LWFConfig.db
    local current = db:GetCurrentProfile()
    for _, name in ipairs(db:GetProfiles()) do
        items[#items + 1] = { text = name, check = name == current, onClick = function() db:SetProfile(name) end }
    end
    return items
end

local SECTIONS = {
    {
        title = "Общее",
        rows = {
            { title = "Новый друг виден", desc = "Кому из ваших персонажей показывать друга, которого вы добавили. У каждого друга можно поменять в его меню", make = function(p)
                return LWFSkin:Segment(p, { { value = "char", text = "Этому персонажу", pad = 22 }, { value = "global", text = "Всем моим персонажам", pad = 22 } },
                    getter("general.newScope"), set("general.newScope"))
            end, below = true },
            { title = "Серверных друзей - всем персонажам", desc = "Серверные друзья персонажа сразу видны на всех ваших персонажах реалма", make = function(p)
                return LWFSkin:Switch(p, getter("general.serverGlobal"), set("general.serverGlobal"))
            end },
        },
    },
    {
        rows = {
            { title = "Открывать вместо окна друзей", desc = "Клавиша O и /friends открывают это окно", make = function(p)
                return LWFSkin:Switch(p, getter("general.replaceFriendsFrame"), set("general.replaceFriendsFrame"))
            end },
            { title = "Вкладка «Кто»", desc = "Поиск игроков прямо в этом окне", make = function(p)
                return LWFSkin:Switch(p, getter("who.tab"), set("who.tab"))
            end },
            { title = "Открывать вместо «Кто» игры", desc = "/who, вкладка «Кто» в окне друзей и пункт «Кто» в меню открывают эту вкладку", make = function(p)
                local s = LWFSkin:Switch(p, getter("who.replace"), set("who.replace"))
                local refresh = s.Refresh
                function s.Refresh()
                    if refresh then refresh() end
                    local on = get("who.tab") and true or false
                    s:SetAlpha(on and 1 or .45)
                    s:EnableMouse(on)
                end
                s.Refresh()
                return s
            end },
            { title = "Кнопка у миникарты", desc = "ЛКМ - список, ПКМ - настройки", make = function(p)
                return LWFSkin:Switch(p, function() return not LWFMinimapButton:IsHidden() end, function(v)
                    if v then LWFMinimapButton:Show() else LWFMinimapButton:Hide() end
                end)
            end },
        },
    },
    {
        title = "Кто в сети",
        rows = {
            { title = "Проверять, кто в сети", desc = "По кругу проверяет друзей, которых нет в серверном списке", make = function(p)
                return LWFSkin:Switch(p, getter("presence.enabled"), set("presence.enabled"))
            end },
            { title = "Круг проверки", desc = "За сколько весь список проверяется один раз", make = function(p)
                return LWFSkin:Slider(p, { min = 30, max = 300, step = 10, get = getter("presence.interval"), set = set("presence.interval"),
                    format = function(v) return v .. " с" end })
            end },
        },
    },
    {
        rows = {
            { title = "Сообщать в чат", desc = "«Входит в игру» и «выходит из игры», как у обычных друзей", make = function(p)
                return LWFSkin:Switch(p, getter("notify.chat"), set("notify.chat"))
            end },
            { title = "Звук при входе друга", make = function(p)
                return LWFSkin:Switch(p, getter("notify.sound"), set("notify.sound"))
            end },
        },
    },
    {
        title = "Чёрный список",
        rows = {
            { title = "Предупреждать в группе", desc = "Строка в чат, когда в вашу группу или рейд вошёл человек из ЧС. В группе его сообщения не прячутся", make = function(p)
                return LWFSkin:Switch(p, getter("ignore.warnGroup"), set("ignore.warnGroup"))
            end },
        },
    },
    {
        title = "Всплывашка",
        rows = {
            { title = "Вид", desc = "Карточка, таблетка или полоска у края экрана", make = function(p)
                return LWFSkin:Dropdown(p, LWFSkin:Size("dropdownMin"), toastName, toastItems)
            end },
            { title = "Вместо всплывашки Sirus", desc = "Серверные друзья тоже показываются этой всплывашкой, а стандартная выключается", make = function(p)
                return LWFSkin:Switch(p, getter("notify.replaceSirus"), set("notify.replaceSirus"))
            end },
            { title = "Место на экране", desc = "Рамку можно перетащить мышью, как в ElvUI", make = function(p)
                return LWFSkin:Button(p, "Переместить", "button", function() LWFNotify:ToggleMover() end)
            end },
            { title = "Пример", desc = "Показать, как выглядит", make = function(p)
                return LWFSkin:Button(p, "Показать", "button", function() LWFNotify:Example() end)
            end },
        },
    },
    {
        title = "Оформление",
        rows = {
            { title = "Вкладки", desc = "Полосой под заголовком или значками сбоку", make = function(p)
                return LWFSkin:Segment(p, { { value = "bar", text = "Сверху" }, { value = "rail", text = "Сбоку" } },
                    getter("general.tabs"), set("general.tabs"))
            end },
            { title = "Стиль окна", desc = "Как выглядят окна аддона", make = function(p)
                return LWFSkin:Dropdown(p, LWFSkin:Size("dropdownMin"), function() return LWFSkin:Get().name or "?" end, skinItems)
            end },
            { title = "Шрифт", desc = "Для всех окон аддона, из шрифтов, которые есть в игре", make = function(p)
                return LWFSkin:Dropdown(p, LWFSkin:Size("dropdownMin"), getter("general.font"), fontItems)
            end },
            { title = "Цвет выделения", desc = "Название, выбранная строка, кнопки", make = function(p)
                return LWFSkin:Swatches(p, ACCENTS, getter("general.accent"), set("general.accent"), pickColor)
            end, below = true },
            { title = "Масштаб окна", make = function(p)
                return LWFSkin:Slider(p, { min = .8, max = 1.3, step = .05, get = getter("window.scale"), set = set("window.scale"),
                    format = function(v) return math.floor(v * 100 + .5) .. "%" end })
            end },
        },
    },
    {
        title = "Данные",
        rows = {
            { title = "Корзина", desc = function() return "Удалённые друзья хранятся 7 дней. Сейчас в корзине: " .. #LWFStore:Trash() end, make = function(p)
                return LWFSkin:Button(p, "Очистить", "button", function()
                    wipe(LWFStore:Trash())
                    LWFMessageBus.shared:Fire("DataChanged")
                end)
            end },
            { title = "Профиль настроек", desc = "Свой у каждого персонажа", make = function(p)
                return LWFSkin:Dropdown(p, 150, function() return LWFConfig.db:GetCurrentProfile() end, profileItems)
            end },
            { title = "Сбросить настройки", desc = "Только настройки профиля, список друзей не трогается", make = function(p)
                return LWFSkin:Button(p, "Сбросить", "buttonDanger", function()
                    LWFDialog:Open({
                        title = "Сбросить настройки?",
                        text = "Настройки этого профиля вернутся к стандартным. Друзья, группы и корзина останутся.",
                        okText = "Сбросить",
                        danger = true,
                        onOk = function() LWFConfig.db:ResetProfile() end,
                    })
                end)
            end },
        },
    },
}

local function build(page)
    local api = LWFSkin:Scroll(page)
    local child = api.child
    local width = page:GetWidth()
    child:SetWidth(width)
    local pad, cp = LWFSkin:Size("pagePad"), LWFSkin:Size("cardPad")
    local cw = width - pad * 2
    local y = -4
    for si, sec in ipairs(SECTIONS) do
        if sec.title then
            local t = LWFSkin:Text(child, "section", sec.title)
            t:SetPoint("TOPLEFT", pad + 2, y - 12)
            y = y - 34
        end
        local card = CreateFrame("Frame", nil, child)
        card:SetPoint("TOPLEFT", pad, y)
        card:SetWidth(cw)
        LWFSkin:Box(card, "card")
        local cy = 0
        for i, row in ipairs(sec.rows) do
            local ctl = row.make(card)
            local ctlW = ctl:GetWidth()
            local textW = row.below and (cw - cp * 2) or (cw - cp * 2 - ctlW - 12)
            local title = LWFSkin:Text(card, "rowTitle", row.title)
            title:SetWidth(textW)
            local desc
            if row.desc then
                desc = LWFSkin:Text(card, "rowDesc", type(row.desc) == "function" and row.desc() or row.desc)
                desc:SetWidth(textW)
                desc:SetSpacing(3)
                if type(row.desc) == "function" then
                    private.controls[#private.controls + 1] = { Refresh = function() desc:SetText(row.desc()) end }
                end
            end
            local th = title:GetStringHeight() + (desc and desc:GetStringHeight() + 3 or 0)
            local h
            if row.below then
                h = th + ctl:GetHeight() + 28
                title:SetPoint("TOPLEFT", cp, cy - 11)
                ctl:SetPoint("TOPLEFT", card, "TOPLEFT", cp - 4, cy - 11 - th - 8)
            else
                h = math.max(LWFSkin:Size("rowMin"), th + 26)
                title:SetPoint("TOPLEFT", cp, cy - (h - th) / 2)
                ctl:SetPoint("RIGHT", card, "TOPRIGHT", -cp, cy - h / 2)
            end
            if desc then desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3) end
            if i > 1 then
                local d = LWFSkin:Line(card, "cardDivider")
                d:SetPoint("TOPLEFT", cp, cy)
                d:SetPoint("TOPRIGHT", -cp, cy)
            end
            private.controls[#private.controls + 1] = ctl
            cy = cy - h
        end
        card:SetHeight(-cy)
        local nextSec = SECTIONS[si + 1]
        y = y + cy - ((nextSec and not nextSec.title) and 3 or 8)
    end
    child:SetHeight(-y + 10)
    private.scroll = api
end

---@param page table
function LWFSettings:Attach(page)
    private.page = page
end

function LWFSettings:Refresh()
    for _, c in ipairs(private.controls) do
        if c.Refresh then c.Refresh() end
    end
end

function LWFSettings:Show()
    local page = private.page
    if not page then return end
    if not private.scroll then build(page) end
    self:Refresh()
    page:Show()
    private.scroll.Set(0)
end

function LWFSettings:Initialize()
    LWFMessageBus.shared:RegisterRepeating("ConfigChanged", function(path)
        if path == nil or path == "general.accent" then LWFSkin:RefreshAccent() end
        if path == nil or path == "general.font" then LWFSkin:RefreshFonts() end
        if private.page and private.page:IsShown() then LWFSettings:Refresh() end
    end)
    LWFMessageBus.shared:RegisterRepeating("DataChanged", function()
        if private.page and private.page:IsShown() then LWFSettings:Refresh() end
    end)
end

return LWFSettings
