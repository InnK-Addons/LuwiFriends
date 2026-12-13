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
    },
    iconSheetSize = 256,
    icons = {
        search = { 0, .125, 0, .125 }, add = { .125, .25, 0, .125 }, del = { .25, .375, 0, .125 },
        down = { .375, .5, 0, .125 }, right = { .5, .625, 0, .125 }, globe = { .625, .75, 0, .125 },
        server = { .75, .875, 0, .125 }, close = { .875, 1, 0, .125 }, chat = { 0, .125, .125, .25 },
        invite = { .125, .25, .125, .25 }, who = { .25, .375, .125, .25 }, note = { .375, .5, .125, .25 },
        folder = { .5, .625, .125, .25 }, people = { .625, .75, .125, .25 }, restore = { .75, .875, .125, .25 },
        warn = { .875, 1, .125, .25 }, win = { 0, .125, .25, .375 }, check = { .125, .25, .25, .375 },
        refresh = { .25, .375, .25, .375 },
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
    },
    radius = { window = 8, menu = 8, input = 4, row = 6, pill = 3, button = 4, badge = 7, bar = 1.5 },
    boxes = {
        window = { radius = 8, fill = "windowBg", border = "windowBorder", shadow = WINDOW_SHADOW },
        legacy = { radius = 8, fill = "windowBg", border = "legacyBorder", shadow = WINDOW_SHADOW },
        menu = { radius = 8, fill = "menuBg", border = "menuBorder", shadow = MENU_SHADOW },
        input = { radius = 4, fill = "inputBg", border = "inputBorder", accentLine = true },
        field = { radius = 4, fill = "inputBg", border = "inputBorder" },
        dropdown = { radius = 4, fill = "dropBg", border = "inputBorder" },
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
    },
    dotGlow = { { 10, .08 }, { 6, .12 }, { 3, .18 } },
})
