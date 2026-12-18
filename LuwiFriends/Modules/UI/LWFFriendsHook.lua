---@class LWFFriendsHook
local LWFFriendsHook = LWFLoader:CreateModule("LWFFriendsHook")
local private = LWFFriendsHook.private

---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFWindow
local LWFWindow = LWFLoader:ImportModule("LWFWindow")
---@type LWFEventHandler
local LWFEventHandler = LWFLoader:ImportModule("LWFEventHandler")
---@type LWFMessageBus
local LWFMessageBus = LWFLoader:ImportModule("LWFMessageBus")
---@type LWFWhoPage
local LWFWhoPage = LWFLoader:ImportModule("LWFWhoPage")

local BINDINGS = { "TOGGLESOCIAL", "TOGGLEFRIENDSTAB" }

private.suppress = false
private.pending = false
private.button = nil

local function enabled()
    return LWFConfig:GetProfileConfig("general.replaceFriendsFrame") and true or false
end

local function friendsTabShown()
    if PanelTemplates_GetSelectedTab(FriendsFrame) ~= 1 then return false end
    local header = FriendsTabHeader
    if not header or header.friendsTabID == nil then return true end
    return header.selectedTab == nil or header.selectedTab == header.friendsTabID
end

local function onShow()
    if private.suppress or InCombatLockdown() or not enabled() then return end
    if not friendsTabShown() then return end
    HideUIPanel(FriendsFrame)
    LWFWindow:Toggle()
end

local function onWhoShow()
    if private.suppress or InCombatLockdown() or not LWFWindow:WhoReplaces() then return end
    HideUIPanel(FriendsFrame)
    LWFWindow:ShowWho()
end

local function hookSlash()
    local orig = SlashCmdList["WHO"]
    if not orig then return end
    local function who(msg, ...)
        if not LWFWindow:WhoReplaces() then return orig(msg, ...) end
        msg = strtrim(msg or "")
        if msg == "" then
            LWFWindow:ShowWho()
            return
        end
        LWFWhoPage:Search(msg, true, function(list)
            if list then LWFWindow:ShowWho(msg, list) end
        end)
    end
    SlashCmdList["WHO"] = who
    if hash_SlashCmdList then
        for k, v in pairs(hash_SlashCmdList) do
            if v == orig then hash_SlashCmdList[k] = who end
        end
    end
end

local function applyBindings()
    if InCombatLockdown() then
        private.pending = true
        return
    end
    private.pending = false
    local button = private.button
    if not button then
        button = CreateFrame("Button", "LWFToggleButton", UIParent)
        button:SetScript("OnClick", function() LWFWindow:Toggle() end)
        private.button = button
    end
    ClearOverrideBindings(button)
    if not enabled() then return end
    for _, action in ipairs(BINDINGS) do
        for _, key in ipairs({ GetBindingKey(action) }) do
            SetOverrideBindingClick(button, false, key, "LWFToggleButton")
        end
    end
end

function LWFFriendsHook:Initialize()
    if not FriendsFrame then return end
    FriendsFrame:HookScript("OnShow", onShow)
    if WhoFrame then WhoFrame:HookScript("OnShow", onWhoShow) end
    hookSlash()
    LWFEventHandler:Subscribe("PLAYER_LOGIN", applyBindings)
    LWFEventHandler:Subscribe("UPDATE_BINDINGS", applyBindings)
    LWFEventHandler:Subscribe("PLAYER_REGEN_ENABLED", function()
        if private.pending then applyBindings() end
    end)
    LWFMessageBus.shared:RegisterRepeating("ConfigChanged", function(path)
        if path == nil or path == "general.replaceFriendsFrame" then applyBindings() end
    end)
    if IsLoggedIn() then applyBindings() end
end

function LWFFriendsHook:OpenStandard()
    if InCombatLockdown() or FriendsFrame:IsShown() then return end
    private.suppress = true
    ShowUIPanel(FriendsFrame)
    private.suppress = false
end

return LWFFriendsHook
