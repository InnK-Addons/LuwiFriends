local addonName = ...

---@class LWFLib
local LWFLib = LWFLoader:CreateModule("LWFLib")

local cachedVersion

LWFLib.AddonName = addonName
LWFLib.Title = "|cfff50e5fLuwi|r|cffffffffFriends|r"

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

return LWFLib
