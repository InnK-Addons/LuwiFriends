---@type LWFSkin
local LWFSkin = LWFLoader:ImportModule("LWFSkin")
---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")

local M = LWFLib.MediaPath

local BG = { .125, .125, .141 }
local MENU = { .157, .157, .18 }
local T = .88

local function over(base, a)
    return { base[1] + (1 - base[1]) * a, base[2] + (1 - base[2]) * a, base[3] + (1 - base[3]) * a, 1 }
end

local function dark(base, a)
    return { base[1] * (1 - a), base[2] * (1 - a), base[3] * (1 - a), 1 }
end


local function firstLetter(s)
    return (s or "?"):match("^[%z\1-\127\194-\244][\128-\191]*") or "?"
end

local function classRGB(token)
    return LWFLib:ClassColor(token)
end

local function statusText(d)
    if d.online then
        return "|cff6ccb5fв сети|r" .. (d.zone and d.zone ~= "" and (" · " .. d.zone) or "")
    end
    return "|cff9a9a9eвышел из игры|r"
end

local function actionButton(S, parent, key, fn)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(28, 26)
    local bg = S:Fill(b, "ARTWORK", 4, { 1, 1, 1, .06 })
    S:Icon(b, key, 12, { 1, 1, 1, .85 }):SetPoint("CENTER")
    b:SetScript("OnEnter", function() bg.SetColor({ 1, 1, 1, .12 }) end)
    b:SetScript("OnLeave", function() bg.SetColor({ 1, 1, 1, .06 }) end)
    b:SetScript("OnClick", fn)
    return b
end

local TOAST_SHADOW = { steps = { .05, .08, .11 }, radius = 16, step = 3, spread = 9, offset = -6 }

local TOASTS = {}

local function buildCard(S, f)
    f:SetSize(300, 58)
    f:EnableMouse(true)
    S:Box(f, "toast")
    local u = {}
    local circle = S:Get().textures.circle
    local av = CreateFrame("Frame", nil, f)
    av:SetSize(34, 34)
    av:SetPoint("LEFT", 12, 1)
    u.ring = av:CreateTexture(nil, "ARTWORK")
    u.ring:SetTexture(circle)
    u.ring:SetAllPoints()
    u.inner = av:CreateTexture(nil, "OVERLAY")
    u.inner:SetTexture(circle)
    u.inner:SetSize(31, 31)
    u.inner:SetPoint("CENTER")
    u.letter = S:Text(av, "title")
    u.letter:SetDrawLayer("OVERLAY", 7)
    u.letter:SetPoint("CENTER", 0, 0)
    local dotFrame = CreateFrame("Frame", nil, av)
    dotFrame:SetSize(14, 14)
    dotFrame:SetPoint("CENTER", av, "BOTTOMRIGHT", -4, 4)
    local dotRing = dotFrame:CreateTexture(nil, "ARTWORK")
    dotRing:SetTexture(circle)
    dotRing:SetAllPoints()
    dotRing:SetVertexColor(BG[1], BG[2], BG[3], 1)
    u.dot = dotFrame:CreateTexture(nil, "OVERLAY")
    u.dot:SetTexture(circle)
    u.dot:SetSize(10, 10)
    u.dot:SetPoint("CENTER")
    u.name = S:Text(f, "name")
    u.name:SetPoint("TOPLEFT", av, "TOPRIGHT", 12, -1)
    u.alt = S:Text(f, "who")
    u.alt:SetPoint("BOTTOMLEFT", u.name, "BOTTOMRIGHT", 4, 1)
    u.status = S:Text(f, "sub")
    u.status:SetJustifyH("LEFT")
    u.status:SetHeight(16)
    u.inv = actionButton(S, f, "invite", function() f.act.invite() end)
    u.inv:SetPoint("RIGHT", -12, 0)
    u.wh = actionButton(S, f, "chat", function() f.act.whisper() end)
    u.wh:SetPoint("RIGHT", u.inv, "LEFT", -4, 0)
    u.x = S:IconButton(f, "close", 9, function() f.act.close() end)
    u.x:SetSize(20, 20)
    u.x:SetPoint("TOPRIGHT", -6, -6)
    f:HookScript("OnEnter", function() u.x:SetAlpha(1) end)
    f:HookScript("OnLeave", function() if not MouseIsOver(f) then u.x:SetAlpha(0) end end)
    u.bar = f:CreateTexture(nil, "OVERLAY")
    u.bar:SetTexture("Interface\\Buttons\\WHITE8X8")
    local ac = S:Color("accent")
    u.bar:SetVertexColor(ac[1], ac[2], ac[3], .8)
    u.bar:SetHeight(2)
    u.bar:SetPoint("BOTTOMLEFT", 5, 1)
    return u
end

function TOASTS.card(S, f, d, act)
    f.act = act
    local u = f.lwfCard or buildCard(S, f)
    f.lwfCard = u
    local cr, cg, cb = classRGB(d.class)
    u.ring:SetVertexColor(cr, cg, cb, .7)
    u.inner:SetVertexColor(BG[1] + (cr - BG[1]) * .16, BG[2] + (cg - BG[2]) * .16, BG[3] + (cb - BG[3]) * .16, 1)
    u.letter:SetText(firstLetter(d.title))
    u.letter:SetTextColor(cr, cg, cb, 1)
    local dc = S:Color(d.online and "online" or "offline")
    u.dot:SetVertexColor(dc[1], dc[2], dc[3], d.online and 1 or .6)
    u.name:SetText(d.title)
    u.name:SetTextColor(cr, cg, cb, 1)
    local hasAlt = d.char and d.char ~= d.title
    u.alt:SetText(hasAlt and d.char or "")
    u.alt:SetShown(hasAlt)
    u.status:SetText(statusText(d))
    u.status:ClearAllPoints()
    u.status:SetPoint("TOPLEFT", u.name, "BOTTOMLEFT", 0, -2)
    u.inv:SetShown(d.online)
    u.wh:SetShown(d.online)
    u.x:SetShown(not d.online)
    u.x:SetAlpha(0)
    if d.online then
        u.status:SetPoint("RIGHT", u.wh, "LEFT", -8, 0)
    else
        u.status:SetPoint("RIGHT", -30, 0)
    end
    local full = 300 - 10
    u.bar:SetWidth(full)
    return { duration = 6, life = function(p) u.bar:SetWidth(math.max(1, full * p)) end }
end

local function buildPill(S, f)
    S:Box(f, "toastPill")
    local df = CreateFrame("Frame", nil, f)
    df:SetAllPoints()
    local u = {}
    u.dot = S:Dot(df, 8)
    u.dot:SetPoint("CENTER", df, "LEFT", 15, 0)
    u.name = S:Text(df, "name")
    u.name:SetPoint("LEFT", 28, 0)
    u.tail = S:Text(df, "sub")
    u.tail:SetPoint("LEFT", u.name, "RIGHT", 8, 0)
    return u
end

function TOASTS.pill(S, f, d)
    local u = f.lwfPill or buildPill(S, f)
    f.lwfPill = u
    u.dot:SetOnline(d.online)
    local cr, cg, cb = classRGB(d.class)
    u.name:SetText(d.title)
    u.name:SetTextColor(cr, cg, cb, 1)
    u.tail:SetText(d.online and ("в сети" .. (d.char and d.char ~= d.title and (" · " .. d.char) or "")) or "вышел")
    f:SetSize(math.floor(28 + u.name:GetStringWidth() + 8 + u.tail:GetStringWidth() + 16 + .5), 32)
    return { duration = 4 }
end

local function buildStrip(S, f)
    S:Fill(f, "BACKGROUND", 12, { 0, 0, 0, .08 }, -5, -4)
    S:Fill(f, "ARTWORK", 6, { BG[1], BG[2], BG[3], .93 })
    local u = {}
    u.bar = CreateFrame("Frame", nil, f)
    u.bar:SetPoint("LEFT", 0, 0)
    u.barFill = S:Fill(u.bar, "OVERLAY", 1.5, "online")
    u.name = S:Text(f, "name")
    u.verb = S:Text(f, "sub")
    u.verb:SetPoint("BOTTOMLEFT", u.name, "BOTTOMRIGHT", 5, 0)
    u.where = S:Text(f, "sub")
    u.where:SetPoint("TOPLEFT", u.name, "BOTTOMLEFT", 0, -2)
    return u
end

function TOASTS.strip(S, f, d)
    local u = f.lwfStrip or buildStrip(S, f)
    f.lwfStrip = u
    local two = d.online and true or false
    local h = two and 46 or 32
    f:SetSize(260, h)
    u.bar:SetSize(3, h - 16)
    u.barFill.SetColor(d.online and "online" or { 1, 1, 1, .3 })
    local cr, cg, cb = classRGB(d.class)
    u.name:SetText(d.title)
    u.name:SetTextColor(cr, cg, cb, 1)
    u.name:ClearAllPoints()
    u.name:SetPoint("TOPLEFT", 14, two and -8 or -9)
    u.verb:SetText(d.online and "входит в игру" or "выходит из игры")
    if two then
        local where = {}
        if d.char and d.char ~= d.title then where[#where + 1] = d.char end
        if d.zone and d.zone ~= "" then where[#where + 1] = d.zone end
        u.where:SetText(table.concat(where, " · "))
    end
    u.where:SetShown(two)
    return { duration = 5 }
end
local WINDOW_SHADOW = { steps = { .05, .07, .09, .11, .13 }, radius = 24, step = 3, spread = 14, offset = -12 }
local MENU_SHADOW = { steps = { .07, .1, .13, .16 }, radius = 20, step = 3, spread = 12, offset = -10 }

LWFSkin:Register("fluent", {
    name = "Fluent",
    fonts = {
        regular = M .. "Fonts\\Expressway.ttf",
        semibold = M .. "Fonts\\Expressway.ttf",
    },
    textures = {
        circle = M .. "Textures\\circle.tga",
        icons = M .. "Textures\\icons.tga",
        rainbow = M .. "Textures\\rainbow.tga",
    },
    iconSheetSize = 256,
    iconInset = 4,
    icons = {
        search = { 0, .125, 0, .125 }, add = { .125, .25, 0, .125 }, del = { .25, .375, 0, .125 },
        down = { .375, .5, 0, .125 }, right = { .5, .625, 0, .125 }, globe = { .625, .75, 0, .125 },
        server = { .75, .875, 0, .125 }, close = { .875, 1, 0, .125 }, chat = { 0, .125, .125, .25 },
        invite = { .125, .25, .125, .25 }, who = { .25, .375, .125, .25 }, note = { .375, .5, .125, .25 },
        folder = { .5, .625, .125, .25 }, people = { .625, .75, .125, .25 }, restore = { .75, .875, .125, .25 },
        warn = { .875, 1, .125, .25 }, win = { 0, .125, .25, .375 }, check = { .125, .25, .25, .375 },
        refresh = { .25, .375, .25, .375 }, gear = { .375, .5, .25, .375 }, back = { .5, .625, .25, .375 },
        filter = { .625, .75, .25, .375 }, ignore = { .75, .875, .25, .375 }, raid = { .875, 1, .25, .375 },
        star = { 0, .125, .375, .5 }, starO = { .125, .25, .375, .5 }, heart = { .25, .375, .375, .5 },
    },
    colors = {
        windowBg = { BG[1], BG[2], BG[3], .97 },
        windowBorder = over(BG, .1),
        bodyBg = { 1, 1, 1, .035 },
        dropFill = over(BG, .035),
        divider = { 1, 1, 1, .07 },
        hover = { 1, 1, 1, .07 },
        btnHover = { 1, 1, 1, .08 },
        menuBg = { MENU[1], MENU[2], MENU[3], .99 },
        menuBorder = over(MENU, .12),
        inputBg = dark(BG, .25),
        inputBorder = over(BG, .12),
        dropBg = over(BG, .06),
        btnBg = over(BG, .08),
        dangerBorder = { .45, .27, .25, 1 },
        legacyBorder = { .4, .22, .21, 1 },
        text = { T, T, T, 1 },
        textSub = { T, T, T, .6 },
        textFaint = { T, T, T, .5 },
        textLabel = { T, T, T, .65 },
        textGroup = { T, T, T, .75 },
        textCount = { T, T, T, .41 },
        textFooter = { T, T, T, .55 },
        textNote = { .541, .541, .561, 1 },
        textDim = { .604, .604, .635, 1 },
        icon = { T, T, T, .8 },
        iconSub = { T, T, T, .45 },
        iconFaint = { T, T, T, .6 },
        online = { .424, .796, .373, 1 },
        offline = { 1, 1, 1, .22 },
        away = { .949, .757, .306, 1 },
        dnd = { .91, .341, .29, 1 },
        dndMark = { .165, .102, .094, 1 },
        invisible = { 1, 1, 1, .45 },
        danger = { 1, .604, .561, 1 },
        dangerTitle = { 1, .545, .494, 1 },
        warnBg = { 1, .47, .35, .15 },
        warnFg = { 1, .604, .42, 1 },
        ignoredBg = { 1, .35, .31, .16 },
        ignoredFg = { 1, .561, .518, 1 },
        lead = { 1, .827, .42, 1 },
        tagBg = { 1, 1, 1, .08 },
        tagFg = { T, T, T, .7 },
        onAccent = { .067, .067, .067, 1 },
        tree = { 1, 1, 1, .15 },
        inputHoverBg = over(dark(BG, .25), .03),
        inputFocusBg = dark(BG, .4),
        inputLine = { 1, 1, 1, .35 },
        cardFill = over(over(BG, .035), .05),
        cardBorder = over(over(over(BG, .035), .05), .07),
        cardDivider = { 1, 1, 1, .06 },
        switchBorder = over(over(over(BG, .035), .05), .6),
        knobOff = { 1, 1, 1, .85 },
        segBg = over(over(over(BG, .035), .05), .06),
        sliderTrack = over(over(over(BG, .035), .05), .25),
        thumbBg = { .271, .271, .286, 1 },
        thumbRing = { .33, .33, .345, 1 },
        swatchRing = { 1, 1, 1, 1 },
        swatchGap = { 0, 0, 0, .7 },
        section = { T, T, T, 1 },
        desc = { T, T, T, .55 },
    },
    radius = { window = 8, menu = 8, input = 4, row = 6, pill = 3, button = 4, badge = 7, bar = 1.5 },
    boxes = {
        window = { radius = 8, fill = "windowBg", border = "windowBorder", shadow = WINDOW_SHADOW },
        legacy = { radius = 8, fill = "windowBg", border = "legacyBorder", shadow = WINDOW_SHADOW },
        menu = { radius = 8, fill = "menuBg", border = "menuBorder", shadow = MENU_SHADOW },
        input = { radius = 4, fill = "inputBg", border = "inputBorder", accentLine = true },
        field = { radius = 4, fill = "inputBg", border = "inputBorder" },
        dropdown = { radius = 4, fill = "dropBg", border = "inputBorder" },
        card = { radius = 8, fill = "cardFill", border = "cardBorder" },
        dropTarget = { radius = 8, fill = "dropFill", border = "accent" },
        toast = { radius = 8, fill = "windowBg", border = "windowBorder", shadow = TOAST_SHADOW },
        toastPill = { radius = 16, fill = "windowBg", border = "windowBorder", shadow = TOAST_SHADOW },
        button = { radius = 4, fill = "btnBg", border = "inputBorder" },
        buttonPrimary = { radius = 4, fill = "accent", border = "accent" },
        buttonDanger = { radius = 4, fill = "btnBg", border = "dangerBorder" },
    },
    text = {
        title = { font = "semibold", size = 14, color = "text" },
        body = { font = "regular", size = 12, color = "text" },
        sub = { font = "regular", size = 10, color = "textSub" },
        faint = { font = "regular", size = 12, color = "textFaint" },
        label = { font = "regular", size = 11, color = "textLabel" },
        name = { font = "semibold", size = 12, color = "text" },
        altName = { font = "semibold", size = 11, color = "text" },
        who = { font = "regular", size = 10, color = "textSub" },
        level = { font = "regular", size = 10, color = "textSub" },
        group = { font = "semibold", size = 12, color = "textGroup" },
        count = { font = "regular", size = 10, color = "textCount" },
        tag = { font = "regular", size = 9, color = "tagFg" },
        menu = { font = "regular", size = 11, color = "text" },
        menuRight = { font = "semibold", size = 10, color = "textSub" },
        menuTitle = { font = "semibold", size = 11, color = "accent" },
        footer = { font = "regular", size = 10, color = "textFooter" },
        button = { font = "regular", size = 11, color = "text" },
        buttonPrimary = { font = "semibold", size = 11, color = "onAccent" },
        buttonDanger = { font = "regular", size = 11, color = "danger" },
        badge = { font = "semibold", size = 9, color = "onAccent" },
        hint = { font = "regular", size = 10, color = "textFaint" },
        dangerTitle = { font = "semibold", size = 14, color = "dangerTitle" },
        heading = { font = "semibold", size = 12, color = "text" },
        paragraph = { font = "regular", size = 11, color = "text" },
        subtitle = { font = "regular", size = 10, color = "desc" },
        section = { font = "semibold", size = 13, color = "section" },
        rowTitle = { font = "regular", size = 12, color = "text" },
        rowDesc = { font = "regular", size = 9, color = "desc" },
        value = { font = "regular", size = 11, color = "textLabel" },
        segment = { font = "regular", size = 11, color = "text" },
        segmentOn = { font = "semibold", size = 11, color = "onAccent" },
    },
    sizes = {
        windowWidth = 380,
        windowHeight = 620,
        header = 44,
        tools = 86,
        footer = 34,
        control = 30,
        dropdownWidth = 119,
        group = 30,
        row = 45,
        rowOne = 29,
        alt = 22,
        menuWidth = 220,
        menuItem = 29,
        icon = 13,
        iconSmall = 12,
        chevron = 9,
        iconButtonW = 30,
        iconButtonH = 28,
        button = 30,
        pill = 15,
        dot = 8,
        altDot = 6,
        panelWidth = 300,
        switchW = 40,
        switchH = 20,
        knob = 12,
        segment = 30,
        slider = 110,
        thumb = 20,
        swatch = 22,
        dropdownMin = 110,
        rowMin = 46,
        cardPad = 14,
        pagePad = 12,
    },
    dotGlow = { { 10, .08 }, { 6, .12 }, { 3, .18 } },
    toasts = TOASTS,
    toastStyles = { { id = "card", name = "Карточка" }, { id = "pill", name = "Таблетка" }, { id = "strip", name = "Полоска" } },
})

local ok, lsm = pcall(LibStub, "LibSharedMedia-3.0")
if ok and lsm then lsm:Register("font", "Expressway", M .. "Fonts\\Expressway.ttf") end
