---@class LWFDialog
local LWFDialog = LWFLoader:CreateModule("LWFDialog")
local private = LWFDialog.private

---@type LWFSkin
local LWFSkin = LWFLoader:ImportModule("LWFSkin")
---@type LWFMenu
local LWFMenu = LWFLoader:ImportModule("LWFMenu")

local PAD = 14

private.frame = nil
private.content = nil

local function ensureFrame()
    if private.frame then return private.frame end
    local f = CreateFrame("Frame", "LWFDialogFrame", UIParent)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetFrameLevel(2)
    f:SetPoint("CENTER", 0, 80)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    LWFSkin:Box(f, "window")
    f.title = LWFSkin:Text(f, "title")
    f.title:SetPoint("TOPLEFT", PAD, -14)
    tinsert(UISpecialFrames, f:GetName())
    private.frame = f
    return f
end

local function input(parent, field, onEnter)
    local box = CreateFrame("Frame", nil, parent)
    box:SetHeight(LWFSkin:Size("control"))
    LWFSkin:Box(box, "input")
    local e = CreateFrame("EditBox", nil, box)
    e:SetPoint("TOPLEFT", 10, 0)
    e:SetPoint("BOTTOMRIGHT", -10, 0)
    e:SetAutoFocus(false)
    local skin = LWFSkin:Get()
    e:SetFont(skin.fonts.regular, skin.text.body.size, "")
    local c = LWFSkin:Color("text")
    e:SetTextColor(c[1], c[2], c[3], 1)
    e:SetMaxLetters(field.maxLetters or 120)
    e:SetText(field.value or "")
    local ph = LWFSkin:Text(box, "faint", field.placeholder or "")
    ph:SetPoint("LEFT", 10, 0)
    local function updatePh() ph:SetShown(e:GetText() == "") end
    e:SetScript("OnTextChanged", updatePh)
    e:SetScript("OnEscapePressed", function() LWFDialog:Close() end)
    e:SetScript("OnEnterPressed", onEnter)
    updatePh()
    box.edit = e
    return box, function() return e:GetText() end
end

local function choice(parent, field)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(LWFSkin:Size("control"))
    local value = field.value
    local buttons = {}
    local n = #field.options
    local function paint()
        for _, b in ipairs(buttons) do
            local on = b.value == value
            b.bg.SetColor(on and "accent" or "btnBg")
            LWFSkin:SetTextColor(b.label, on and "onAccent" or "text")
        end
    end
    for i, opt in ipairs(field.options) do
        local b = CreateFrame("Button", nil, row)
        b.value = opt.value
        b:SetHeight(LWFSkin:Size("control"))
        b.bg = LWFSkin:Fill(b, "ARTWORK", LWFSkin:Get().radius.button, "btnBg")
        b.label = LWFSkin:Text(b, "body", opt.text)
        b.label:SetPoint("CENTER")
        b:SetScript("OnClick", function()
            value = opt.value
            paint()
        end)
        buttons[i] = b
    end
    row:SetScript("OnSizeChanged", function(self, w)
        local bw = (w - (n - 1) * 4) / n
        for i, b in ipairs(buttons) do
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", self, "TOPLEFT", (i - 1) * (bw + 4), 0)
            b:SetWidth(bw)
        end
    end)
    paint()
    return row, function() return value end
end

local function selectField(parent, field)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(LWFSkin:Size("control"))
    LWFSkin:Box(b, "dropdown")
    local label = LWFSkin:Text(b, "body")
    label:SetPoint("LEFT", 10, 0)
    label:SetPoint("RIGHT", -26, 0)
    LWFSkin:Icon(b, "down", LWFSkin:Size("chevron"), "iconFaint"):SetPoint("RIGHT", -10, 0)
    local value = field.value
    local function textOf(v)
        for _, o in ipairs(field.options) do
            if o.value == v then return o.text end
        end
        return field.options[1] and field.options[1].text or ""
    end
    label:SetText(textOf(value))
    b:SetScript("OnClick", function()
        local items = {}
        for _, o in ipairs(field.options) do
            items[#items + 1] = {
                text = o.text,
                check = o.value == value,
                onClick = function()
                    value = o.value
                    label:SetText(o.text)
                end,
            }
        end
        LWFMenu:Open(items)
    end)
    return b, function() return value end
end

---@param spec table
function LWFDialog:Open(spec)
    local f = ensureFrame()
    if private.content then private.content:Hide() end
    local width = spec.width or LWFSkin:Size("panelWidth")
    f:SetWidth(width)
    f.title:SetText(spec.title or "")
    LWFSkin:SetTextColor(f.title, spec.danger and "dangerTitle" or "text")
    local c = CreateFrame("Frame", nil, f)
    c:SetPoint("TOPLEFT", PAD, -40)
    c:SetPoint("RIGHT", -PAD, 0)
    private.content = c
    local getters, firstEdit = {}, nil
    local y = 0
    local function ok()
        local values = {}
        for key, get in pairs(getters) do values[key] = get() end
        local close = true
        if spec.onOk then
            local okCall, res = pcall(spec.onOk, values)
            if not okCall then geterrorhandler()(res) end
            close = res ~= false
        end
        if close then LWFDialog:Close() end
    end
    if spec.text then
        local t = LWFSkin:Text(c, "paragraph", spec.text)
        t:SetPoint("TOPLEFT", 0, y)
        t:SetWidth(width - PAD * 2)
        t:SetJustifyH("LEFT")
        t:SetSpacing(4)
        y = y - t:GetStringHeight() - 12
    end
    for _, field in ipairs(spec.fields or {}) do
        if field.label then
            local l = LWFSkin:Text(c, "label", field.label)
            l:SetPoint("TOPLEFT", 0, y)
            y = y - 18
        end
        local w, get
        if field.type == "choice" then
            w, get = choice(c, field)
        elseif field.type == "select" then
            w, get = selectField(c, field)
        else
            w, get = input(c, field, ok)
            firstEdit = firstEdit or w.edit
        end
        w:SetPoint("TOPLEFT", 0, y)
        w:SetPoint("RIGHT", 0, 0)
        getters[field.key] = get
        y = y - LWFSkin:Size("control") - 12
    end
    y = y - 4
    local okBtn = LWFSkin:Button(c, spec.okText or "Готово", spec.danger and "buttonDanger" or "buttonPrimary", ok)
    okBtn:SetPoint("TOPRIGHT", 0, y)
    if not spec.noCancel then
        local cancel = LWFSkin:Button(c, spec.cancelText or "Отмена", "button", function()
            LWFDialog:Close()
            if spec.onCancel then spec.onCancel() end
        end)
        cancel:SetPoint("RIGHT", okBtn, "LEFT", -8, 0)
    end
    y = y - LWFSkin:Size("button")
    c:SetHeight(-y)
    f:SetHeight(40 + -y + PAD)
    f:Show()
    if firstEdit then
        firstEdit:SetFocus()
        firstEdit:HighlightText()
    end
end

function LWFDialog:Close()
    if private.frame then
        if private.content then
            for _, child in ipairs({ private.content:GetChildren() }) do
                for _, gc in ipairs({ child:GetChildren() }) do
                    if gc.ClearFocus then gc:ClearFocus() end
                end
            end
        end
        private.frame:Hide()
    end
end

---@param text string
function LWFDialog:Info(text)
    self:Open({ title = "LuwiFriends", text = text, okText = "Понятно", noCancel = true })
end

return LWFDialog
