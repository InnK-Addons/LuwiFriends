local addonName = ...

---@class LWFLib
local LWFLib = LWFLoader:CreateModule("LWFLib")

local cachedVersion
local classByName

LWFLib.AddonName = addonName
LWFLib.Title = "|cffc3a6ffLuwi|rFriends"
LWFLib.MediaPath = "Interface\\AddOns\\" .. addonName .. "\\Media\\"

---@return string
function LWFLib:GetAddonVersionString()
    if not cachedVersion then
        cachedVersion = GetAddOnMetadata(addonName, "Version") or "?"
    end
    return "v" .. cachedVersion
end

---@param tbl table
---@return number
function LWFLib:Count(tbl)
    local count = 0
    for _ in pairs(tbl) do
        count = count + 1
    end
    return count
end

---@param hex string|nil
---@return number r, number g, number b, number a
function LWFLib:HexToRGBA(hex)
    if type(hex) ~= "string" or #hex < 6 then return 1, 1, 1, 1 end
    local offset, a = 0, 255
    if #hex >= 8 then
        offset = 2
        a = tonumber(hex:sub(1, 2), 16) or 255
    end
    local r = tonumber(hex:sub(offset + 1, offset + 2), 16) or 255
    local g = tonumber(hex:sub(offset + 3, offset + 4), 16) or 255
    local b = tonumber(hex:sub(offset + 5, offset + 6), 16) or 255
    return r / 255, g / 255, b / 255, a / 255
end

---@param r number
---@param g number
---@param b number
---@param a number|nil
---@return string
function LWFLib:RGBAToHex(r, g, b, a)
    local function byte(value)
        return string.format("%02x", math.min(255, math.max(0, math.floor((value or 0) * 255 + 0.5))))
    end
    return byte(a == nil and 1 or a) .. byte(r) .. byte(g) .. byte(b)
end

local function lowerCyrillic(c)
    local b2 = c:byte(2)
    if b2 == 129 then return "\209\145" end
    if b2 >= 144 and b2 <= 159 then return "\208" .. string.char(b2 + 32) end
    if b2 >= 160 and b2 <= 175 then return "\209" .. string.char(b2 - 32) end
    return c
end

---@param s string
---@return string
function LWFLib:Lower(s)
    return (s:lower():gsub("\208[\128-\175]", lowerCyrillic))
end

---@param name string
---@return string
function LWFLib:NormalizeName(name)
    name = name and name:match("^%s*(.-)%s*$") or ""
    name = name:gsub("%-.*$", "")
    if name == "" then return name end
    local first = name:match("^[\192-\223][\128-\191]") or name:sub(1, 1)
    local rest = name:sub(#first + 1)
    local upperFirst = first:upper()
    if #first == 2 then
        local b1, b2 = first:byte(1, 2)
        if b1 == 208 and b2 >= 176 and b2 <= 191 then
            upperFirst = "\208" .. string.char(b2 - 32)
        elseif b1 == 209 and b2 >= 128 and b2 <= 143 then
            upperFirst = "\208" .. string.char(b2 + 32)
        elseif b1 == 209 and b2 == 145 then
            upperFirst = "\208\129"
        end
    end
    return upperFirst .. self:Lower(rest)
end

---@param s string
---@param n number
---@return string
function LWFLib:Cut(s, n)
    local count, last = 0, 0
    for pos, ch in s:gmatch("()([%z\1-\127\192-\255][\128-\191]*)") do
        count = count + 1
        if count > n then return s:sub(1, last) end
        last = pos + #ch - 1
    end
    return s
end

---@param name string
---@return string|nil
function LWFLib:NameError(name)
    local letters, latin, cyrillic = {}, false, false
    for ch in name:gmatch("[%z\1-\127\192-\255][\128-\191]*") do
        if ch:match("^[A-Za-z]$") then
            latin = true
        elseif ch:match("^\208[\144-\191]$") or ch:match("^\209[\128-\143]$") or ch == "\208\129" or ch == "\209\145" then
            cyrillic = true
        else
            return "Имя может содержать только буквы"
        end
        letters[#letters + 1] = self:Lower(ch)
    end
    if #letters < 2 then return "Имя должно содержать не менее 2 символов" end
    if #letters > 12 then return "Имя должно содержать не более 12 символов" end
    if latin and cyrillic then return "Имя должно быть целиком на одном языке" end
    for i = 3, #letters do
        if letters[i] == letters[i - 1] and letters[i] == letters[i - 2] then
            return "Вы не можете использовать один и тот же символ в имени три раза подряд"
        end
    end
    return nil
end

---@param localized string|nil
---@return string|nil
function LWFLib:ClassToken(localized)
    if not localized or localized == "" then return nil end
    if RAID_CLASS_COLORS and RAID_CLASS_COLORS[localized] then return localized end
    if not classByName then
        classByName = {}
        for token, n in pairs(LOCALIZED_CLASS_NAMES_MALE or {}) do classByName[n] = token end
        for token, n in pairs(LOCALIZED_CLASS_NAMES_FEMALE or {}) do classByName[n] = token end
    end
    return classByName[localized]
end

---@param token string|nil
---@return number r, number g, number b
function LWFLib:ClassColor(token)
    local c = token and (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS)[token]
    if c then return c.r, c.g, c.b end
    return .8, .8, .82
end

---@param n number
---@param one string
---@param few string
---@param many string
---@return string
function LWFLib:Plural(n, one, few, many)
    local m10, m100 = n % 10, n % 100
    if m10 == 1 and m100 ~= 11 then return one end
    if m10 >= 2 and m10 <= 4 and (m100 < 12 or m100 > 14) then return few end
    return many
end

---@param stamp number|nil
---@return string
function LWFLib:Ago(stamp)
    if not stamp then return "давно" end
    local d = time() - stamp
    if d < 3600 then return "только что" end
    if d < 86400 then
        local h = math.floor(d / 3600)
        return h .. " " .. self:Plural(h, "час", "часа", "часов") .. " назад"
    end
    local days = math.floor(d / 86400)
    if days == 1 then return "вчера" end
    return days .. " " .. self:Plural(days, "день", "дня", "дней") .. " назад"
end

---@return string
function LWFLib:Realm()
    return GetRealmName() or "?"
end

---@return string
function LWFLib:Me()
    return UnitName("player") or "?"
end

return LWFLib
