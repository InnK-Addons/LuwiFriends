---@class LWFUnitMenu
local LWFUnitMenu = LWFLoader:CreateModule("LWFUnitMenu")

---@type LWFWindow
local LWFWindow = LWFLoader:ImportModule("LWFWindow")

local BUTTON = "LWF_ADD_FRIEND"
local MENUS = { "PLAYER", "FRIEND", "FRIEND_OFFLINE", "PARTY", "RAID_PLAYER", "RAID" }
local ANCHORS = { "OTHER_SUBSECTION_TITLE", "CANCEL" }

local BLIZZARD = {
    ACHIEVEMENTS = true, BATTLEGROUND_SILENCE = true, BATTLEGROUND_UNSILENCE = true, BLOCK_COMMUNICATION = true,
    BN_INVITE = true, BN_REMOVE_FRIEND = true, BN_REPORT = true, BN_REPORT_ABUSE = true, BN_REPORT_NAME = true,
    BN_REPORT_SPAM = true, BN_REPORT_THREAT = true, BN_SET_NOTE = true, BN_TARGET = true, BN_VIEW_FRIENDS = true,
    CANCEL = true, CHALLENGE_MODE_CONTINUE = true, CHALLENGE_MODE_FORFEIT = true, CHALLENGE_MODE_PAUSE = true,
    CHALLENGE_MODE_SUBSECTION_TITLE = true, CHAT_BAN = true, CHAT_DEMOTE = true, CHAT_KICK = true,
    CHAT_OWNER = true, CHAT_PROMOTE = true, CHAT_SILENCE = true, CHAT_UNSILENCE = true, CLEAR_FOCUS = true,
    CLOSE = true, CREATE_CONVERSATION_WITH = true, DUEL = true, DUNGEON_DIFFICULTY = true,
    DUNGEON_DIFFICULTY1 = true, DUNGEON_DIFFICULTY2 = true, DUNGEON_DIFFICULTY3 = true, FOLLOW = true,
    FREE_FOR_ALL = true, GM_INFO = true, GM_INFO_ACCOUNT = true, GM_INFO_CONFIG = true, GM_INFO_IP = true,
    GM_INFO_MUTEHISTORY = true, GM_INFO_PLAYER = true, GM_INTERACT = true, GM_INTERACT_APPEAR = true,
    GM_INTERACT_DUMP = true, GM_INTERACT_MUTE = true, GM_INTERACT_PLAYER_BAN = true, GM_INTERACT_SUMMON = true,
    GM_SEPARATOR = true, GM_TITLE = true, GROUP_LOOT = true, GUILD_LEAVE = true, GUILD_PROMOTE = true,
    HEADHUNTING_DISABLE = true, HEADHUNTING_ENABLE = true, HEADHUNTING_SET_REWARD = true,
    HEADHUNTING_SETTINGS = true, HEADHUNTING_TITLE = true, IGNORE = true, INSPECT = true,
    INSTANCE_SUBSECTION_TITLE = true, INTERACT_SUBSECTION_TITLE = true, INVITE = true, ITEM_QUALITY2_DESC = true,
    ITEM_QUALITY3_DESC = true, ITEM_QUALITY4_DESC = true, LEAVE = true, LOOT_METHOD = true, LOOT_PROMOTE = true,
    LOOT_SPECIALIZATION_SPEC1 = true, LOOT_SPECIALIZATION_SPEC2 = true, LOOT_SPECIALIZATION_SPEC3 = true,
    LOOT_SPECIALIZATION_SPEC4 = true, LOOT_SPECIALIZATION_SPEC5 = true, LOOT_SPECIALIZATION_SPEC6 = true,
    LOOT_SUBSECTION_TITLE = true, LOOT_THRESHOLD = true, MASTER_LOOTER = true, MUTE = true,
    NEED_BEFORE_GREED = true, OPT_OUT_LOOT_DISABLE = true, OPT_OUT_LOOT_ENABLE = true, OPT_OUT_LOOT_TITLE = true,
    OTHER_SUBSECTION_TITLE = true, PARTY_SILENCE = true, PARTY_UNSILENCE = true, PET_ABANDON = true,
    PET_DISMISS = true, PET_PAPERDOLL = true, PET_RENAME = true, POP_OUT_CHAT = true, PROMOTE = true,
    PROMOTE_GUIDE = true, PVP_DISABLE = true, PVP_ENABLE = true, PVP_FLAG = true, PVP_REPORT_AFK = true,
    RAF_GRANT_LEVEL = true, RAF_SUMMON = true, RAID_DEMOTE = true, RAID_DIFFICULTY = true, RAID_DIFFICULTY1 = true,
    RAID_DIFFICULTY2 = true, RAID_DIFFICULTY3 = true, RAID_DIFFICULTY4 = true, RAID_LEADER = true,
    RAID_MAINASSIST = true, RAID_MAINTANK = true, RAID_PROMOTE = true, RAID_REMOVE = true, RAID_SILENCE = true,
    RAID_TARGET_1 = true, RAID_TARGET_2 = true, RAID_TARGET_3 = true, RAID_TARGET_4 = true, RAID_TARGET_5 = true,
    RAID_TARGET_6 = true, RAID_TARGET_7 = true, RAID_TARGET_8 = true, RAID_TARGET_ICON = true,
    RAID_TARGET_NONE = true, RAID_UNSILENCE = true, REFUSE_XP_RATE = true, REMOVE_FRIEND = true, REPORT_SPAM = true,
    RESET_INSTANCES = true, ROUND_ROBIN = true, SELECT_LOOT_SPECIALIZATION = true, SET_FOCUS = true,
    SET_NOTE = true, SUBSECTION_SEPARATOR = true, TARGET = true, TEAM_KICK = true, TEAM_LEAVE = true,
    TEAM_PROMOTE = true, TRADE = true, UNINVITE = true,
    UNMUTE = true, VEHICLE_LEAVE = true, VOTE_TO_KICK = true, WAR_MODE = true, WHISPER = true,
}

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

local function textOf(info)
    local t = info and info.text
    if type(t) == "function" then
        local ok, v = pcall(t)
        t = ok and v or nil
    end
    return type(t) == "string" and t ~= "" and t or nil
end

---@param online boolean
---@return table[]
function LWFUnitMenu:ForeignSections(online)
    local list = UnitPopupMenus and UnitPopupMenus[online and "FRIEND" or "FRIEND_OFFLINE"]
    if type(list) ~= "table" or type(UnitPopupButtons) ~= "table" then return {} end
    local sections, current, loose = {}, nil, nil
    for _, value in ipairs(list) do
        local info = UnitPopupButtons[value]
        if info and info.isSubsectionTitle then
            current = nil
            if not BLIZZARD[value] then
                current = { title = textOf(info) or value, items = {} }
                sections[#sections + 1] = current
            end
        elseif info and not BLIZZARD[value] and value ~= BUTTON and not info.isTitle and not info.isUninteractable then
            local text = textOf(info)
            if text then
                local target = current
                if not target then
                    loose = loose or { title = "Ещё", items = {} }
                    target = loose
                end
                target.items[#target.items + 1] = { text = text, value = value }
            end
        end
    end
    if loose then sections[#sections + 1] = loose end
    for i = #sections, 1, -1 do
        if #sections[i].items == 0 then table.remove(sections, i) end
    end
    return sections
end

---@param value string
---@param name string
---@param online boolean
function LWFUnitMenu:Invoke(value, name, online)
    local prev = UIDROPDOWNMENU_INIT_MENU
    local fake = { name = name, which = online and "FRIEND" or "FRIEND_OFFLINE" }
    UIDROPDOWNMENU_INIT_MENU = fake
    local ok, err = pcall(UnitPopup_OnClick, { value = value })
    UIDROPDOWNMENU_INIT_MENU = prev
    if not ok then geterrorhandler()(err) end
end

---@param items table[]
---@param char string
---@param online boolean
function LWFUnitMenu:AddForeign(items, char, online)
    for _, sec in ipairs(self:ForeignSections(online)) do
        local sub = {}
        for _, it in ipairs(sec.items) do
            sub[#sub + 1] = { text = it.text, onClick = function() LWFUnitMenu:Invoke(it.value, char, online) end }
        end
        items[#items + 1] = { text = sec.title, icon = "folder", sub = sub }
    end
end

function LWFUnitMenu:Initialize()
    if type(UnitPopupMenus) ~= "table" or type(UnitPopupButtons) ~= "table" or type(UnitPopup_OnClick) ~= "function" then return end
    UnitPopupButtons[BUTTON] = { text = "Добавить в LuwiFriends", dist = 0 }
    for _, which in ipairs(MENUS) do insert(which) end
    hooksecurefunc("UnitPopup_OnClick", onClick)
end

return LWFUnitMenu