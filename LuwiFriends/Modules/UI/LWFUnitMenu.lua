---@class LWFUnitMenu
local LWFUnitMenu = LWFLoader:CreateModule("LWFUnitMenu")

---@type LWFWindow
local LWFWindow = LWFLoader:ImportModule("LWFWindow")

local BUTTON = "LWF_ADD_FRIEND"
local MENUS = { "PLAYER", "FRIEND", "FRIEND_OFFLINE", "PARTY", "RAID_PLAYER", "RAID" }
local ANCHORS = { "OTHER_SUBSECTION_TITLE", "CANCEL" }

local function insert(which)
    local list = UnitPopupMenus and UnitPopupMenus[which]
    if type(list) ~= "table" then return end
    for _, v in ipairs(list) do
        if v == BUTTON then return end
    end
    for i, v in ipairs(list) do
        if v == "WHISPER" then
            table.insert(list, i + 1, BUTTON)
            return
        end
    end
    local at = #list + 1
    for _, anchor in ipairs(ANCHORS) do
        for i, v in ipairs(list) do
            if v == anchor then
                at = i
                break
            end
        end
        if at <= #list then break end
    end
    table.insert(list, at, BUTTON)
end

local function onClick(self)
    if self.value ~= BUTTON then return end
    local dropdown = UIDROPDOWNMENU_INIT_MENU
    local name = dropdown and dropdown.name
    if type(name) ~= "string" or name == "" then return end
    LWFWindow:OpenAdd(name)
end

function LWFUnitMenu:Initialize()
    if type(UnitPopupMenus) ~= "table" or type(UnitPopupButtons) ~= "table" or type(UnitPopup_OnClick) ~= "function" then return end
    UnitPopupButtons[BUTTON] = { text = "Добавить в LuwiFriends", dist = 0 }
    for _, which in ipairs(MENUS) do insert(which) end
    hooksecurefunc("UnitPopup_OnClick", onClick)
end

return LWFUnitMenu
