---@class LWFSkin
local LWFSkin = LWFLoader:CreateModule("LWFSkin")
local private = LWFSkin.private

---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")
---@type LWFMenu
local LWFMenu = LWFLoader:ImportModule("LWFMenu")

local WHITE = "Interface\\Buttons\\WHITE8X8"
local MISSING = { 1, 0, 1, 1 }

private.skins = {}
private.order = {}
private.tracked = setmetatable({}, { __mode = "k" })
private.texts = setmetatable({}, { __mode = "k" })

local function isAccent(role)
    return type(role) == "string" and (role == "accent" or role == "accentSoft" or role == "accentTint")
end

---@param obj table
---@param fn function|nil
function LWFSkin:Track(obj, fn)
    private.tracked[obj] = fn
end

function LWFSkin:RefreshAccent()
    for obj, fn in pairs(private.tracked) do
        local ok, err = pcall(fn, obj)
        if not ok then geterrorhandler()(err) end
    end
end

local function trackVertex(tex, role)
    if isAccent(role) then
        LWFSkin:Track(tex, function(t)
            local c = LWFSkin:Color(role)
            t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        end)
    else
        LWFSkin:Track(tex, nil)
    end
end

---@param id string
---@param skin table
function LWFSkin:Register(id, skin)
    skin.id = id
    if not private.skins[id] then private.order[#private.order + 1] = id end
    private.skins[id] = skin
end

---@return table<string, string>
function LWFSkin:List()
    local list = {}
    for _, id in ipairs(private.order) do list[id] = private.skins[id].name or id end
    return list
end

---@return table
function LWFSkin:Get()
    local id = LWFConfig.db and LWFConfig:GetProfileConfig("general.skin")
    return private.skins[id] or private.skins.fluent or private.skins[private.order[1]]
end

---@param kind string|nil
---@return string
function LWFSkin:Font(kind)
    local name = private.preview or (LWFConfig.db and LWFConfig:GetProfileConfig("general.font"))
    local ok, lsm = pcall(LibStub, "LibSharedMedia-3.0")
    local path = ok and lsm and name and lsm:Fetch("font", name, true)
    return path or self:Get().fonts[kind or "regular"]
end

---@param name string|nil
function LWFSkin:PreviewFont(name)
    if private.preview == name then return end
    private.preview = name
    self:RefreshFonts()
end

---@param fs table
---@param kind string|nil
function LWFSkin:TrackFont(fs, kind)
    private.texts[fs] = kind
end

function LWFSkin:RefreshFonts()
    for fs, kind in pairs(private.texts) do
        local _, size, flags = fs:GetFont()
        if size then fs:SetFont(self:Font(kind), size, flags) end
    end
end

---@param role string
---@return table
function LWFSkin:Color(role)
    if isAccent(role) then
        local r, g, b = LWFLib:HexToRGBA(LWFConfig.db and LWFConfig:GetProfileConfig("general.accent") or "FFC3A6FF")
        return { r, g, b, role == "accentSoft" and .22 or (role == "accentTint" and .08 or 1) }
    end
    return self:Get().colors[role] or MISSING
end

---@return string
function LWFSkin:AccentHex()
    local r, g, b = unpack(self:Color("accent"))
    return LWFLib:RGBAToHex(r, g, b, 1)
end

---@param key string
---@return number
function LWFSkin:Size(key)
    return self:Get().sizes[key] or 0
end

---@param parent table
---@param layer string
---@param r number
---@param color table|string
---@param inset number|nil
---@param dy number|nil
---@return table
function LWFSkin:Fill(parent, layer, r, color, inset, dy)
    local skin = self:Get()
    local c = type(color) == "string" and self:Color(color) or color
    inset = inset or 0
    dy = dy or 0
    local parts = {}
    local function tex(file)
        local t = parent:CreateTexture(nil, layer)
        t:SetTexture(file)
        t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        trackVertex(t, color)
        parts[#parts + 1] = t
        return t
    end
    if r <= 0 then
        local t = tex(WHITE)
        t:SetPoint("TOPLEFT", inset, -inset + dy)
        t:SetPoint("BOTTOMRIGHT", -inset, inset + dy)
    else
        local circle = skin.textures.circle
        local tl = tex(circle) tl:SetSize(r, r) tl:SetPoint("TOPLEFT", inset, -inset + dy) tl:SetTexCoord(0, .5, 0, .5)
        local tr = tex(circle) tr:SetSize(r, r) tr:SetPoint("TOPRIGHT", -inset, -inset + dy) tr:SetTexCoord(.5, 1, 0, .5)
        local bl = tex(circle) bl:SetSize(r, r) bl:SetPoint("BOTTOMLEFT", inset, inset + dy) bl:SetTexCoord(0, .5, .5, 1)
        local br = tex(circle) br:SetSize(r, r) br:SetPoint("BOTTOMRIGHT", -inset, inset + dy) br:SetTexCoord(.5, 1, .5, 1)
        local m = tex(WHITE) m:SetPoint("TOPLEFT", tl, "TOPRIGHT") m:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
        local l = tex(WHITE) l:SetPoint("TOPLEFT", tl, "BOTTOMLEFT") l:SetPoint("BOTTOMRIGHT", bl, "TOPRIGHT")
        local rt = tex(WHITE) rt:SetPoint("TOPLEFT", tr, "BOTTOMLEFT") rt:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
    end
    local handle = {}
    function handle.Show() for _, p in ipairs(parts) do p:Show() end end
    function handle.Hide() for _, p in ipairs(parts) do p:Hide() end end
    function handle.SetShown(shown) if shown then handle.Show() else handle.Hide() end end
    function handle.SetColor(nc)
        local cc = type(nc) == "string" and LWFSkin:Color(nc) or nc
        for _, p in ipairs(parts) do
            p:SetVertexColor(cc[1], cc[2], cc[3], cc[4] or 1)
            trackVertex(p, nc)
        end
    end
    return handle
end

---@param frame table
---@param kind string
---@return table
function LWFSkin:Box(frame, kind)
    local skin = self:Get()
    if skin.Box then return skin.Box(self, frame, kind) end
    local spec = skin.boxes[kind] or skin.boxes.window
    local shadow = spec.shadow
    if shadow then
        for i, a in ipairs(shadow.steps) do
            self:Fill(frame, "BACKGROUND", shadow.radius - i * 2, { 0, 0, 0, a }, i * shadow.step - shadow.spread, shadow.offset)
        end
    end
    local radius = spec.radius
    local handle = {}
    if spec.border then
        handle.border = self:Fill(frame, "BORDER", radius, spec.border)
        handle.fill = self:Fill(frame, "ARTWORK", math.max(0, radius - 1), spec.fill, 1)
    else
        handle.fill = self:Fill(frame, "ARTWORK", radius, spec.fill)
    end
    if spec.accentLine then
        local line = frame:CreateTexture(nil, "OVERLAY")
        line:SetTexture(WHITE)
        local c = self:Color("accent")
        line:SetVertexColor(c[1], c[2], c[3], 1)
        trackVertex(line, "accent")
        line:SetHeight(1)
        line:SetPoint("BOTTOMLEFT", radius - 1, 0)
        line:SetPoint("BOTTOMRIGHT", -(radius - 1), 0)
        handle.accentLine = line
    end
    return handle
end

---@param parent table
---@param role string
---@param text string|nil
---@param layer string|nil
---@return table
function LWFSkin:Text(parent, role, text, layer)
    local skin = self:Get()
    local spec = skin.text[role] or skin.text.body
    local f = parent:CreateFontString(nil, layer or "OVERLAY")
    f:SetFont(self:Font(spec.font), spec.size, spec.flags or "")
    private.texts[f] = spec.font or "regular"
    self:SetTextColor(f, spec.color or "text")
    f:SetShadowOffset(0, 0)
    f:SetJustifyH("LEFT")
    if text then f:SetText(text) end
    return f
end

---@param fs table
---@param role string
function LWFSkin:SetTextColor(fs, role)
    local c = self:Color(role)
    fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
    if isAccent(role) then
        self:Track(fs, function(o)
            local cc = LWFSkin:Color(role)
            o:SetTextColor(cc[1], cc[2], cc[3], cc[4] or 1)
        end)
    else
        self:Track(fs, nil)
    end
end

---@param fs table
---@param suffix string|nil
function LWFSkin:SetTitle(fs, suffix)
    local function apply(o)
        o:SetText("|c" .. LWFSkin:AccentHex() .. "Luwi|rFriends" .. (suffix or ""))
    end
    apply(fs)
    self:Track(fs, apply)
end

---@param parent table
---@param key string
---@param size number
---@param role string|table|nil
---@return table
function LWFSkin:Icon(parent, key, size, role)
    local skin = self:Get()
    local t = parent:CreateTexture(nil, "OVERLAY")
    t:SetTexture(skin.textures.icons)
    local q = skin.icons[key] or skin.icons.warn
    local ht = (skin.iconInset or .5) / (skin.iconSheetSize or 256)
    t:SetTexCoord(q[1] + ht, q[2] - ht, q[3] + ht, q[4] - ht)
    t:SetSize(size, size)
    local c = type(role) == "table" and role or self:Color(role or "icon")
    t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
    trackVertex(t, role)
    return t
end

---@param tex table
---@param key string
function LWFSkin:SetIcon(tex, key)
    local skin = self:Get()
    local q = skin.icons[key] or skin.icons.warn
    local ht = (skin.iconInset or .5) / (skin.iconSheetSize or 256)
    tex:SetTexCoord(q[1] + ht, q[2] - ht, q[3] + ht, q[4] - ht)
end

---@param parent table
---@param size number
---@return table
function LWFSkin:Dot(parent, size)
    local skin = self:Get()
    local dot = { glow = {} }
    for _, g in ipairs(skin.dotGlow or {}) do
        local t = parent:CreateTexture(nil, "ARTWORK")
        t:SetTexture(skin.textures.circle)
        t:SetSize(size + g[1], size + g[1])
        dot.glow[#dot.glow + 1] = { tex = t, alpha = g[2] }
    end
    dot.tex = parent:CreateTexture(nil, "OVERLAY")
    dot.tex:SetTexture(skin.textures.circle)
    dot.tex:SetSize(size, size)
    function dot.SetPoint(_, ...)
        dot.tex:SetPoint(...)
        for _, g in ipairs(dot.glow) do g.tex:SetPoint("CENTER", dot.tex, "CENTER") end
    end
    function dot.SetOnline(_, online)
        dot.glowOn = online and true or false
        local c = LWFSkin:Color(online and "online" or "offline")
        dot.tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        for _, g in ipairs(dot.glow) do
            g.tex:SetVertexColor(c[1], c[2], c[3], g.alpha)
            g.tex:SetShown(online and true or false)
        end
    end
    function dot.SetStatus(_, status, surface)
        if not dot.marks then
            dot.marks = CreateFrame("Frame", nil, parent)
            dot.marks:SetSize(size, size)
            dot.marks:SetPoint("CENTER", dot.tex, "CENTER")
            dot.inner = dot.marks:CreateTexture(nil, "OVERLAY")
            dot.inner:SetTexture(skin.textures.circle)
            dot.inner:SetSize(size - 4, size - 4)
            dot.inner:SetPoint("CENTER")
            dot.bar = dot.marks:CreateTexture(nil, "OVERLAY")
            dot.bar:SetTexture(WHITE)
            dot.bar:SetSize(math.max(2, size - 4), 2)
            dot.bar:SetPoint("CENTER")
        end
        local invisible = status == "invisible"
        dot.glowOn = not invisible
        local c = LWFSkin:Color(status)
        dot.tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        for _, g in ipairs(dot.glow) do
            g.tex:SetVertexColor(c[1], c[2], c[3], g.alpha)
            g.tex:SetShown(not invisible)
        end
        local s = LWFSkin:Color(surface or "windowBg")
        dot.inner:SetVertexColor(s[1], s[2], s[3], 1)
        dot.inner:SetShown(invisible)
        local m = LWFSkin:Color("dndMark")
        dot.bar:SetVertexColor(m[1], m[2], m[3], 1)
        dot.bar:SetShown(status == "dnd")
    end
    function dot.SetShown(_, shown)
        dot.tex:SetShown(shown)
        for _, g in ipairs(dot.glow) do g.tex:SetShown(shown and dot.glowOn) end
        if dot.marks then dot.marks:SetShown(shown) end
    end
    return dot
end

---@param parent table
---@param role string
---@param layer string|nil
---@return table
function LWFSkin:Line(parent, role, layer)
    local t = parent:CreateTexture(nil, layer or "OVERLAY")
    t:SetTexture(WHITE)
    local c = self:Color(role)
    t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
    t:SetHeight(1)
    return t
end

---@param parent table
---@param text string
---@param kind string|nil
---@param onClick function|nil
---@return table
function LWFSkin:Button(parent, text, kind, onClick)
    kind = kind or "button"
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(self:Size("button"))
    self:Box(b, kind)
    local hl = self:Fill(b, "OVERLAY", self:Get().boxes[kind].radius, "btnHover")
    hl.Hide()
    b:SetScript("OnEnter", hl.Show)
    b:SetScript("OnLeave", hl.Hide)
    local label = self:Text(b, kind == "buttonPrimary" and "buttonPrimary" or (kind == "buttonDanger" and "buttonDanger" or "button"), text)
    label:SetPoint("CENTER", 0, 0)
    b.label = label
    b:SetWidth(math.floor(label:GetStringWidth() + 30.5))
    if onClick then b:SetScript("OnClick", onClick) end
    return b
end

---@param parent table
---@param key string
---@param size number|nil
---@param onClick function|nil
---@param tooltip string|nil
---@return table
function LWFSkin:IconButton(parent, key, size, onClick, tooltip)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(self:Size("iconButtonW"), self:Size("iconButtonH"))
    local hl = self:Fill(b, "BACKGROUND", self:Get().radius.button, "btnHover")
    hl.Hide()
    b.icon = self:Icon(b, key, size or self:Size("icon"), "icon")
    b.icon:SetPoint("CENTER")
    b:SetScript("OnEnter", function(btn)
        hl.Show()
        if tooltip then
            GameTooltip:SetOwner(btn, "ANCHOR_BOTTOM")
            GameTooltip:SetText(tooltip, 1, 1, 1)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function()
        hl.Hide()
        if tooltip then GameTooltip:Hide() end
    end)
    if onClick then b:SetScript("OnClick", onClick) end
    return b
end

---@param parent table
---@param text string
---@param bgRole string
---@param fgRole string
---@return table
function LWFSkin:Pill(parent, text, bgRole, fgRole)
    local p = CreateFrame("Frame", nil, parent)
    local t = self:Text(p, "tag", text)
    self:SetTextColor(t, fgRole)
    t:SetPoint("CENTER", 0, 0)
    p:SetSize(math.floor(t:GetStringWidth() + 12.5), self:Size("pill"))
    p.bg = self:Fill(p, "ARTWORK", self:Get().radius.pill, bgRole)
    p.text = t
    return p
end

local function animate(frame, duration, step, done)
    local t0 = GetTime()
    frame:SetScript("OnUpdate", function(self)
        local p = math.min(1, (GetTime() - t0) / duration)
        step(1 - (1 - p) * (1 - p))
        if p >= 1 then
            self:SetScript("OnUpdate", nil)
            if done then done() end
        end
    end)
end

---@param parent table
---@param opts table
---@return table
function LWFSkin:Input(parent, opts)
    opts = opts or {}
    local r = self:Get().boxes.input.radius
    local box = CreateFrame("Button", nil, parent)
    box:SetHeight(self:Size("control"))
    self:Fill(box, "BORDER", r, "inputBorder")
    local fill = self:Fill(box, "ARTWORK", r - 1, "inputBg", 1)
    local rest = self:Line(box, "inputLine")
    rest:SetPoint("BOTTOMLEFT", r - 1, 0)
    rest:SetPoint("BOTTOMRIGHT", -(r - 1), 0)
    local focusLine = box:CreateTexture(nil, "OVERLAY")
    focusLine:SetTexture(WHITE)
    trackVertex(focusLine, "accent")
    local ac = self:Color("accent")
    focusLine:SetVertexColor(ac[1], ac[2], ac[3], 1)
    focusLine:SetHeight(2)
    focusLine:SetPoint("BOTTOM", 0, 0)
    focusLine:SetWidth(1)
    focusLine:Hide()
    local left = 10
    if opts.icon then
        box.icon = self:Icon(box, opts.icon, self:Size("icon"), { 1, 1, 1, .5 })
        box.icon:SetPoint("LEFT", 10, 0)
        left = 29
    end
    local e = CreateFrame("EditBox", nil, box)
    e:SetAutoFocus(false)
    local skin = self:Get()
    e:SetFont(self:Font("regular"), skin.text.body.size, "")
    private.texts[e] = "regular"
    local tc = self:Color("text")
    e:SetTextColor(tc[1], tc[2], tc[3], 1)
    e:SetMaxLetters(opts.maxLetters or 120)
    local ph = self:Text(box, "faint", opts.placeholder or "")
    local clear = CreateFrame("Button", nil, box)
    clear:SetSize(20, 20)
    function box.SetRightPad(_, pad)
        e:ClearAllPoints()
        e:SetPoint("TOPLEFT", left, 0)
        e:SetPoint("BOTTOMRIGHT", -26 - pad, 0)
        ph:ClearAllPoints()
        ph:SetPoint("LEFT", left, 0)
        ph:SetPoint("RIGHT", e, "RIGHT", 0, 0)
        clear:ClearAllPoints()
        clear:SetPoint("RIGHT", -5 - pad, 0)
    end
    box:SetRightPad(opts.rightPad or 0)
    local chl = self:Fill(clear, "BACKGROUND", 4, "btnHover")
    chl.Hide()
    self:Icon(clear, "close", 9, { 1, 1, 1, .7 }):SetPoint("CENTER")
    clear:SetScript("OnEnter", chl.Show)
    clear:SetScript("OnLeave", chl.Hide)
    clear:SetScript("OnClick", function()
        e:SetText("")
        e:SetFocus()
    end)
    clear:Hide()
    local focused, hovered = false, false
    local function paint()
        fill.SetColor(focused and "inputFocusBg" or (hovered and "inputHoverBg" or "inputBg"))
    end
    box:SetScript("OnEnter", function() hovered = true paint() end)
    box:SetScript("OnLeave", function() hovered = false paint() end)
    box:SetScript("OnClick", function() e:SetFocus() end)
    e:SetScript("OnEditFocusGained", function()
        focused = true
        paint()
        local full = box:GetWidth() - 2 * (r - 1)
        focusLine:SetWidth(1)
        focusLine:Show()
        rest:Hide()
        animate(box, .18, function(p) focusLine:SetWidth(math.max(1, full * p)) end)
    end)
    e:SetScript("OnEditFocusLost", function()
        focused = false
        paint()
        local full = focusLine:GetWidth()
        animate(box, .12, function(p) focusLine:SetWidth(math.max(1, full * (1 - p))) end, function()
            focusLine:Hide()
            rest:Show()
        end)
    end)
    e:SetScript("OnTextChanged", function(self)
        local text = self:GetText() or ""
        ph:SetShown(text == "")
        clear:SetShown(text ~= "")
        if opts.onChange then opts.onChange(text) end
    end)
    e:SetScript("OnEscapePressed", function(self)
        if opts.onEscape then opts.onEscape(self) else self:ClearFocus() end
    end)
    e:SetScript("OnEnterPressed", function(self)
        if opts.onEnter then opts.onEnter(self) else self:ClearFocus() end
    end)
    if opts.value then e:SetText(opts.value) end
    box.edit = e
    return box
end

---@param parent table
---@param get fun(): boolean
---@param set fun(v: boolean)
---@return table
function LWFSkin:Switch(parent, get, set)
    local w, h, k = self:Size("switchW"), self:Size("switchH"), self:Size("knob")
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    local border = self:Fill(b, "BORDER", h / 2, "switchBorder")
    local inner = self:Fill(b, "ARTWORK", h / 2 - 1, "cardFill", 1)
    local knob = b:CreateTexture(nil, "OVERLAY")
    knob:SetTexture(self:Get().textures.circle)
    knob:SetSize(k, k)
    local pos, size = 4, k
    local function place()
        knob:ClearAllPoints()
        knob:SetSize(size, size)
        knob:SetPoint("CENTER", b, "LEFT", pos + k / 2, 0)
    end
    local function paint(on, anim)
        border.SetColor(on and "accent" or "switchBorder")
        inner.SetColor(on and "accent" or "cardFill")
        local c = LWFSkin:Color(on and "onAccent" or "knobOff")
        knob:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        local target = on and (w - 4 - k) or 4
        if anim then
            local from = pos
            animate(b, .15, function(p)
                pos = from + (target - from) * p
                place()
            end)
        else
            pos = target
            place()
        end
    end
    b:SetScript("OnEnter", function() size = k + 2 place() end)
    b:SetScript("OnLeave", function() size = k place() end)
    b:SetScript("OnClick", function()
        local v = not get()
        set(v)
        paint(v, true)
    end)
    function b.Refresh() paint(get() and true or false) end
    b.Refresh()
    return b
end

---@param parent table
---@param options table[]
---@param get fun(): any
---@param set fun(v: any)
---@return table
function LWFSkin:Segment(parent, options, get, set)
    local h = self:Size("segment")
    local box = CreateFrame("Frame", nil, parent)
    box:SetHeight(h)
    self:Fill(box, "BACKGROUND", 8, "segBg")
    local buttons, x = {}, 2
    for i, o in ipairs(options) do
        local b = CreateFrame("Button", nil, box)
        b.value = o.value
        b.on = self:Fill(b, "ARTWORK", 6, "accent")
        b.hl = self:Fill(b, "BORDER", 6, "btnHover")
        b.hl.Hide()
        b.text = self:Text(b, "segment", o.text)
        b.text:SetPoint("CENTER", 0, 0)
        b:SetSize(math.floor(b.text:GetStringWidth() + (o.pad or 22) + .5), h - 4)
        b:SetPoint("LEFT", box, "LEFT", x, 0)
        x = x + b:GetWidth() + 2
        b:SetScript("OnEnter", function(self) if get() ~= self.value then self.hl.Show() end end)
        b:SetScript("OnLeave", function(self) self.hl.Hide() end)
        b:SetScript("OnClick", function(self)
            set(self.value)
            self.hl.Hide()
            box.Refresh()
        end)
        buttons[i] = b
    end
    box:SetWidth(x)
    function box.Refresh()
        local v = get()
        local skin = LWFSkin:Get()
        for _, b in ipairs(buttons) do
            local on = b.value == v
            b.on.SetShown(on)
            local spec = skin.text[on and "segmentOn" or "segment"]
            b.text:SetFont(LWFSkin:Font(spec.font), spec.size, "")
            LWFSkin:SetTextColor(b.text, spec.color)
        end
    end
    box.Refresh()
    return box
end

---@param parent table
---@param spec table
---@return table
function LWFSkin:Slider(parent, spec)
    local width, th = spec.width or self:Size("slider"), self:Size("thumb")
    local box = CreateFrame("Frame", nil, parent)
    box:SetHeight(th)
    local label = self:Text(box, "value")
    label:SetJustifyH("RIGHT")
    local area = CreateFrame("Button", nil, box)
    area:SetSize(width, th)
    area:SetPoint("RIGHT", 0, 0)
    label:SetPoint("RIGHT", area, "LEFT", -10, 0)
    local track = CreateFrame("Frame", nil, area)
    track:SetHeight(4)
    track:SetPoint("LEFT", 0, 0)
    track:SetPoint("RIGHT", 0, 0)
    self:Fill(track, "BACKGROUND", 2, "sliderTrack")
    local fillF = CreateFrame("Frame", nil, area)
    fillF:SetHeight(4)
    fillF:SetPoint("LEFT", 0, 0)
    self:Fill(fillF, "ARTWORK", 2, "accent")
    local thumb = CreateFrame("Button", nil, area)
    thumb:SetSize(th, th)
    thumb:SetFrameLevel(area:GetFrameLevel() + 3)
    local circle = self:Get().textures.circle
    local ring = thumb:CreateTexture(nil, "BACKGROUND")
    ring:SetTexture(circle)
    ring:SetAllPoints()
    local rc = self:Color("thumbRing")
    ring:SetVertexColor(rc[1], rc[2], rc[3], 1)
    local bg = thumb:CreateTexture(nil, "BORDER")
    bg:SetTexture(circle)
    bg:SetSize(th - 2, th - 2)
    bg:SetPoint("CENTER")
    local tb = self:Color("thumbBg")
    bg:SetVertexColor(tb[1], tb[2], tb[3], 1)
    local dot = thumb:CreateTexture(nil, "ARTWORK")
    dot:SetTexture(circle)
    dot:SetSize(10, 10)
    dot:SetPoint("CENTER")
    local ac = self:Color("accent")
    dot:SetVertexColor(ac[1], ac[2], ac[3], 1)
    trackVertex(dot, "accent")
    local value = spec.get()
    local function frac(v) return (v - spec.min) / (spec.max - spec.min) end
    local function paint()
        local p = math.max(0, math.min(1, frac(value)))
        fillF:SetWidth(math.max(1, width * p))
        thumb:ClearAllPoints()
        thumb:SetPoint("CENTER", area, "LEFT", width * p, 0)
        label:SetText(spec.format and spec.format(value) or tostring(value))
    end
    local function fromCursor()
        local scale = area:GetEffectiveScale()
        local x = GetCursorPosition() / scale - area:GetLeft()
        local v = spec.min + (spec.max - spec.min) * math.max(0, math.min(1, x / width))
        v = math.floor(v / spec.step + .5) * spec.step
        return math.max(spec.min, math.min(spec.max, v))
    end
    local dragging = false
    local function startDrag()
        dragging = true
        area:SetScript("OnUpdate", function()
            local v = fromCursor()
            if v ~= value then
                value = v
                paint()
            end
        end)
    end
    local function stopDrag()
        if not dragging then return end
        dragging = false
        area:SetScript("OnUpdate", nil)
        spec.set(value)
    end
    thumb:SetScript("OnMouseDown", startDrag)
    thumb:SetScript("OnMouseUp", stopDrag)
    area:SetScript("OnMouseDown", function()
        value = fromCursor()
        paint()
        startDrag()
    end)
    area:SetScript("OnMouseUp", stopDrag)
    thumb:SetScript("OnEnter", function() dot:SetSize(12, 12) end)
    thumb:SetScript("OnLeave", function() if not dragging then dot:SetSize(10, 10) end end)
    box:SetWidth(width + 54)
    function box.Refresh()
        value = spec.get()
        paint()
    end
    paint()
    return box
end

---@param parent table
---@param width number
---@param getText fun(): string
---@param getItems fun(): table[]
---@return table
function LWFSkin:Dropdown(parent, width, getText, getItems)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, self:Size("control"))
    self:Box(b, "dropdown")
    local hl = self:Fill(b, "OVERLAY", 4, { 1, 1, 1, .04 })
    hl.Hide()
    local label = self:Text(b, "body")
    label:SetPoint("LEFT", 10, 0)
    label:SetPoint("RIGHT", -24, 0)
    self:Icon(b, "down", self:Size("chevron"), "iconFaint"):SetPoint("RIGHT", -10, 0)
    b:SetScript("OnEnter", hl.Show)
    b:SetScript("OnLeave", hl.Hide)
    b:SetScript("OnClick", function(self)
        LWFMenu:Open(getItems(), self)
    end)
    function b.Refresh() label:SetText(getText()) end
    b.Refresh()
    return b
end

---@param parent table
---@param colors string[]
---@param get fun(): string
---@param set fun(hex: string)
---@param onCustom function
---@return table
function LWFSkin:Swatches(parent, colors, get, set, onCustom)
    local s = self:Size("swatch")
    local box = CreateFrame("Frame", nil, parent)
    box:SetHeight(s + 8)
    local circle = self:Get().textures.circle
    local items = {}
    local x = 4
    local function add(hex)
        local b = CreateFrame("Button", nil, box)
        b:SetSize(s + 8, s + 8)
        b:SetPoint("LEFT", x - 4, 0)
        b.ring = b:CreateTexture(nil, "BACKGROUND")
        b.ring:SetTexture(circle)
        b.ring:SetSize(s + 8, s + 8)
        b.ring:SetPoint("CENTER")
        b.gap = b:CreateTexture(nil, "BORDER")
        b.gap:SetTexture(circle)
        b.gap:SetSize(s + 4, s + 4)
        b.gap:SetPoint("CENTER")
        local gc = LWFSkin:Color("swatchGap")
        b.gap:SetVertexColor(gc[1], gc[2], gc[3], gc[4])
        b.dot = b:CreateTexture(nil, "ARTWORK")
        b.dot:SetSize(s, s)
        b.dot:SetPoint("CENTER")
        if hex then
            b.dot:SetTexture(circle)
            local r, g, bb = LWFLib:HexToRGBA(hex)
            b.dot:SetVertexColor(r, g, bb, 1)
            b.hex = hex
            b:SetScript("OnClick", function()
                set(hex)
                box.Refresh()
            end)
        else
            b.dot:SetTexture(LWFSkin:Get().textures.rainbow)
            b:SetScript("OnClick", onCustom)
        end
        x = x + s + 10
        items[#items + 1] = b
    end
    for _, hex in ipairs(colors) do add(hex) end
    add(nil)
    box:SetWidth(x - 6)
    function box.Refresh()
        local cur = (get() or ""):sub(-6):lower()
        for _, b in ipairs(items) do
            local on = b.hex and b.hex:sub(-6):lower() == cur
            b.ring:SetShown(on and true or false)
            b.gap:SetShown(on and true or false)
        end
    end
    box.Refresh()
    return box
end

---@param parent table
---@return table
function LWFSkin:Scroll(parent)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    scroll:SetAllPoints()
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(10, 10)
    scroll:SetScrollChild(child)
    scroll:EnableMouseWheel(true)
    local thumb = CreateFrame("Frame", nil, parent)
    thumb:SetWidth(4)
    thumb:SetFrameLevel(scroll:GetFrameLevel() + 5)
    self:Fill(thumb, "OVERLAY", 2, { 1, 1, 1, .22 })
    thumb:Hide()
    local api = { scroll = scroll, child = child, value = 0 }
    function api.Update()
        local viewH, total = scroll:GetHeight(), child:GetHeight()
        if total <= viewH + 1 then
            thumb:Hide()
            return
        end
        local h = math.max(24, viewH * viewH / total)
        local pos = api.value / (total - viewH)
        thumb:SetHeight(h)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", -2, -pos * (viewH - h))
        thumb:Show()
    end
    function api.Set(v)
        local maxScroll = math.max(0, child:GetHeight() - scroll:GetHeight())
        api.value = math.max(0, math.min(maxScroll, v))
        scroll:SetVerticalScroll(api.value)
        api.Update()
    end
    scroll:SetScript("OnMouseWheel", function(_, delta) api.Set(api.value - delta * 45) end)
    scroll:SetScript("OnSizeChanged", function(_, w) child:SetWidth(w) end)
    return api
end

return LWFSkin