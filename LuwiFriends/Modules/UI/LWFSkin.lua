---@class LWFSkin
local LWFSkin = LWFLoader:CreateModule("LWFSkin")
local private = LWFSkin.private

---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")

local WHITE = "Interface\\Buttons\\WHITE8X8"
local MISSING = { 1, 0, 1, 1 }

private.skins = {}
private.order = {}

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

---@param role string
---@return table
function LWFSkin:Color(role)
    if role == "accent" or role == "accentSoft" then
        local r, g, b = LWFLib:HexToRGBA(LWFConfig.db and LWFConfig:GetProfileConfig("general.accent") or "FFC3A6FF")
        return { r, g, b, role == "accentSoft" and .22 or 1 }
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
        for _, p in ipairs(parts) do p:SetVertexColor(cc[1], cc[2], cc[3], cc[4] or 1) end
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
    f:SetFont(skin.fonts[spec.font or "regular"], spec.size, spec.flags or "")
    local c = self:Color(spec.color or "text")
    f:SetTextColor(c[1], c[2], c[3], c[4] or 1)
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
    local ht = 0.5 / (skin.iconSheetSize or 256)
    t:SetTexCoord(q[1] + ht, q[2] - ht, q[3] + ht, q[4] - ht)
    t:SetSize(size, size)
    local c = type(role) == "table" and role or self:Color(role or "icon")
    t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
    return t
end

---@param tex table
---@param key string
function LWFSkin:SetIcon(tex, key)
    local skin = self:Get()
    local q = skin.icons[key] or skin.icons.warn
    local ht = 0.5 / (skin.iconSheetSize or 256)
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
        local c = LWFSkin:Color(online and "online" or "offline")
        dot.tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        for _, g in ipairs(dot.glow) do
            g.tex:SetVertexColor(c[1], c[2], c[3], g.alpha)
            g.tex:SetShown(online and true or false)
        end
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

return LWFSkin
