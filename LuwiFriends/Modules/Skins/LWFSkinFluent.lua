---@type LWFSkin
local LWFSkin = LWFLoader:ImportModule("LWFSkin")
---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")

local M = LWFLib.MediaPath

local BG = { .125, .125, .141 }
local MENU = { .157, .157, .18 }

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

local function nameWithAlt(S, parent, d, role)
    local cr, cg, cb = classRGB(d.class)
    local n = S:Text(parent, role or "name", d.title)
    n:SetTextColor(cr, cg, cb, 1)
    local alt
    if d.char and d.char ~= d.title then
        alt = S:Text(parent, "who", d.char)
        alt:SetPoint("BOTTOMLEFT", n, "BOTTOMRIGHT", 4, 1)
    end
    return n, alt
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

function TOASTS.card(S, f, d, act)
    f:SetSize(300, 58)
    S:Box(f, "toast")
    local cr, cg, cb = classRGB(d.class)
    local circle = S:Get().textures.circle
    local av = CreateFrame("Frame", nil, f)
    av:SetSize(34, 34)
    av:SetPoint("LEFT", 12, 1)
    local ring = av:CreateTexture(nil, "ARTWORK")
    ring:SetTexture(circle)
    ring:SetAllPoints()
    ring:SetVertexColor(cr, cg, cb, .7)
    local inner = av:CreateTexture(nil, "OVERLAY")
    inner:SetTexture(circle)
    inner:SetSize(31, 31)
    inner:SetPoint("CENTER")
    inner:SetVertexColor(BG[1] + (cr - BG[1]) * .16, BG[2] + (cg - BG[2]) * .16, BG[3] + (cb - BG[3]) * .16, 1)
    local letter = S:Text(av, "title", firstLetter(d.title))
    letter:SetDrawLayer("OVERLAY", 7)
    letter:SetTextColor(cr, cg, cb, 1)
    letter:SetPoint("CENTER", 0, 0)
    local dotFrame = CreateFrame("Frame", nil, av)
    dotFrame:SetSize(14, 14)
    dotFrame:SetPoint("CENTER", av, "BOTTOMRIGHT", -4, 4)
    local dotRing = dotFrame:CreateTexture(nil, "ARTWORK")
    dotRing:SetTexture(circle)
    dotRing:SetAllPoints()
    dotRing:SetVertexColor(BG[1], BG[2], BG[3], 1)
    local dot = dotFrame:CreateTexture(nil, "OVERLAY")
    dot:SetTexture(circle)
    dot:SetSize(10, 10)
    dot:SetPoint("CENTER")
    local dc = S:Color(d.online and "online" or "offline")
    dot:SetVertexColor(dc[1], dc[2], dc[3], d.online and 1 or .6)
    local n = nameWithAlt(S, f, d)
    n:SetPoint("TOPLEFT", av, "TOPRIGHT", 12, -1)
    local s = S:Text(f, "sub", statusText(d))
    s:SetPoint("TOPLEFT", n, "BOTTOMLEFT", 0, -2)
    if d.online then
        local inv = actionButton(S, f, "invite", act.invite)
        inv:SetPoint("RIGHT", -12, 0)
        local wh = actionButton(S, f, "chat", act.whisper)
        wh:SetPoint("RIGHT", inv, "LEFT", -4, 0)
        s:SetPoint("RIGHT", wh, "LEFT", -8, 0)
    else
        s:SetPoint("RIGHT", -30, 0)
        local x = S:IconButton(f, "close", 9, act.close)
        x:SetSize(20, 20)
        x:SetPoint("TOPRIGHT", -6, -6)
        x:SetAlpha(0)
        f:HookScript("OnEnter", function() x:SetAlpha(1) end)
        f:HookScript("OnLeave", function() if not MouseIsOver(f) then x:SetAlpha(0) end end)
        f:EnableMouse(true)
    end
    s:SetJustifyH("LEFT")
    s:SetHeight(16)
    local bar = f:CreateTexture(nil, "OVERLAY")
    bar:SetTexture("Interface\\Buttons\\WHITE8X8")
    local ac = S:Color("accent")
    bar:SetVertexColor(ac[1], ac[2], ac[3], .8)
    bar:SetHeight(2)
    bar:SetPoint("BOTTOMLEFT", 5, 1)
    local full = 300 - 10
    return { duration = 6, life = function(p) bar:SetWidth(math.max(1, full * p)) end }
end

function TOASTS.pill(S, f, d)
    S:Box(f, "toastPill")
    local df = CreateFrame("Frame", nil, f)
    df:SetAllPoints()
    local dot = S:Dot(df, 8)
    dot:SetPoint("CENTER", df, "LEFT", 15, 0)
    dot:SetOnline(d.online)
    local cr, cg, cb = classRGB(d.class)
    local n = S:Text(df, "name", d.title)
    n:SetTextColor(cr, cg, cb, 1)
    n:SetPoint("LEFT", 28, 0)
    local tail = d.online and ("в сети" .. (d.char and d.char ~= d.title and (" · " .. d.char) or "")) or "вышел"
    local s = S:Text(df, "sub", tail)
    s:SetPoint("LEFT", n, "RIGHT", 8, 0)
    f:SetSize(math.floor(28 + n:GetStringWidth() + 8 + s:GetStringWidth() + 16 + .5), 32)
    return { duration = 4 }
end

function TOASTS.strip(S, f, d)
    local two = d.online and true or false
    f:SetSize(260, two and 46 or 32)
    S:Fill(f, "BACKGROUND", 12, { 0, 0, 0, .08 }, -5, -4)
    S:Fill(f, "ARTWORK", 6, { BG[1], BG[2], BG[3], .93 })
    local bar = CreateFrame("Frame", nil, f)
    bar:SetSize(3, (two and 46 or 32) - 16)
    bar:SetPoint("LEFT", 0, 0)
    S:Fill(bar, "OVERLAY", 1.5, d.online and "online" or { 1, 1, 1, .3 })
    local cr, cg, cb = classRGB(d.class)
    local n = S:Text(f, "name", d.title)
    n:SetTextColor(cr, cg, cb, 1)
    n:SetPoint("TOPLEFT", 14, two and -8 or -9)
    local verb = S:Text(f, "sub", d.online and "входит в игру" or "выходит из игры")
    verb:SetPoint("BOTTOMLEFT", n, "BOTTOMRIGHT", 5, 0)
    if two then
        local where = {}
        if d.char and d.char ~= d.title then where[#where + 1] = d.char end
        if d.zone and d.zone ~= "" then where[#where + 1] = d.zone end
        local s = S:Text(f, "sub", table.concat(where, " · "))
        s:SetPoint("TOPLEFT", n, "BOTTOMLEFT", 0, -2)
    end
    return { duration = 5 }
end
local WINDOW_SHADOW = { steps = { .05, .07, .09, .11, .13 }, radius = 24, step = 3, spread = 14, offset = -12 }
local MENU_SHADOW = { steps = { .07, .1, .13, .16 }, radius = 20, step = 3, spread = 12, offset = -10 }

LWFSkin:Register("fluent", {
    name = "Fluent",
    fonts = {
        regular = M .. "Fonts\\segoeui.ttf",
        semibold = M .. "Fonts\\seguisb.ttf",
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
    },
    colors = {
        windowBg = { BG[1], BG[2], BG[3], .97 },
        windowBorder = over(BG, .1),
        bodyBg = { 1, 1, 1, .035 },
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
        text = { 1, 1, 1, 1 },
        textSub = { 1, 1, 1, .6 },
        textFaint = { 1, 1, 1, .5 },
        textLabel = { 1, 1, 1, .65 },
        textGroup = { 1, 1, 1, .75 },
        textCount = { 1, 1, 1, .41 },
        textFooter = { 1, 1, 1, .55 },
        textNote = { .541, .541, .561, 1 },
        textDim = { .604, .604, .635, 1 },
        icon = { 1, 1, 1, .8 },
        iconSub = { 1, 1, 1, .45 },
        iconFaint = { 1, 1, 1, .6 },
        online = { .424, .796, .373, 1 },
        offline = { 1, 1, 1, .22 },
        danger = { 1, .604, .561, 1 },
        dangerTitle = { 1, .545, .494, 1 },
        warnBg = { 1, .47, .35, .15 },
        warnFg = { 1, .604, .42, 1 },
        tagBg = { 1, 1, 1, .08 },
        tagFg = { 1, 1, 1, .7 },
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
        section = { 1, 1, 1, .75 },
        desc = { 1, 1, 1, .55 },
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
        toast = { radius = 8, fill = "windowBg", border = "windowBorder", shadow = TOAST_SHADOW },
        toastPill = { radius = 16, fill = "windowBg", border = "windowBorder", shadow = TOAST_SHADOW },
        button = { radius = 4, fill = "btnBg", border = "inputBorder" },
        buttonPrimary = { radius = 4, fill = "accent", border = "accent" },
        buttonDanger = { radius = 4, fill = "btnBg", border = "dangerBorder" },
    },
    text = {
        title = { font = "semibold", size = 14, color = "text" },
        body = { font = "regular", size = 13, color = "text" },
        sub = { font = "regular", size = 12, color = "textSub" },
        faint = { font = "regular", size = 13, color = "textFaint" },
        label = { font = "regular", size = 12, color = "textLabel" },
        name = { font = "semibold", size = 13, color = "text" },
        altName = { font = "semibold", size = 12, color = "text" },
        who = { font = "regular", size = 11, color = "textSub" },
        level = { font = "regular", size = 11, color = "textSub" },
        group = { font = "semibold", size = 12, color = "textGroup" },
        count = { font = "regular", size = 12, color = "textCount" },
        tag = { font = "regular", size = 10, color = "tagFg" },
        menu = { font = "regular", size = 13, color = "text" },
        menuRight = { font = "semibold", size = 11, color = "textSub" },
        menuTitle = { font = "semibold", size = 12, color = "accent" },
        footer = { font = "regular", size = 12, color = "textFooter" },
        button = { font = "regular", size = 13, color = "text" },
        buttonPrimary = { font = "semibold", size = 13, color = "onAccent" },
        buttonDanger = { font = "regular", size = 13, color = "danger" },
        badge = { font = "semibold", size = 10, color = "onAccent" },
        hint = { font = "regular", size = 11, color = "textFaint" },
        dangerTitle = { font = "semibold", size = 14, color = "dangerTitle" },
        paragraph = { font = "regular", size = 13, color = "text" },
        subtitle = { font = "regular", size = 14, color = "desc" },
        section = { font = "semibold", size = 13, color = "section" },
        rowTitle = { font = "regular", size = 13, color = "text" },
        rowDesc = { font = "regular", size = 12, color = "desc" },
        value = { font = "regular", size = 12, color = "textLabel" },
        segment = { font = "regular", size = 13, color = "text" },
        segmentOn = { font = "semibold", size = 13, color = "onAccent" },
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
